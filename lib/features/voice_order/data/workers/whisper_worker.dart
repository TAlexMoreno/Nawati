import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:nawati/core/ffi/whisper_bindings.dart';

String _runWhisperIsolate(List<dynamic> args) {
  final int ctxAddress = args[0] as int;
  final List<double> audioBuffer = args[1] as List<double>;

  final ctxPointer = Pointer<Void>.fromAddress(ctxAddress);

  final pcmPointer = calloc<Float>(audioBuffer.length);
  final pcmView = pcmPointer.asTypedList(audioBuffer.length);
  pcmView.setAll(0, audioBuffer);

  final resultPointer = transcribeWhisper(
    ctxPointer,
    pcmPointer,
    audioBuffer.length,
  );

  String textResult = '';
  if (resultPointer != nullptr) {
    int length = 0;
    final ptr = resultPointer.cast<Uint8>();

    while (ptr[length] != 0) {
      length++;
    }

    final bytes = ptr.asTypedList(length);
    textResult = utf8.decode(bytes, allowMalformed: true);

    if (textResult.isNotEmpty) {
      textResult = textResult.replaceAll(RegExp(r'\[.*?\]'), '');
      textResult = textResult.replaceAll(RegExp(r'\(.*?\)'), '');
      textResult = textResult.trim();
    }
    if (kDebugMode) {
      print('Whisper Isolate Transcription: $textResult');
    }
  }

  calloc.free(pcmPointer);
  return textResult;
}

class WhisperWorker {
  Pointer<Void>? _ctx;
  final List<double> _audioBuffer = [];
  static const int sampleRate = 16000;
  int _silentSampleCount = 0;

  bool isProcessing = false;
  bool _isDisposed = false;

  void initialize(String modelPath, {bool debugMode = false}) {
    final pointerPath = modelPath.toNativeUtf8();
    _ctx = initWhisper(pointerPath, debugMode);
    calloc.free(pointerPath);

    if (_ctx == null || _ctx == nullptr || _ctx!.address == 0) {
      throw Exception(
        'Whisper C++ initialization failed: Model path: $modelPath not found or invalid',
      );
    }
  }

  Future<String?> appendAndTranscribe(Uint8List rawBytes) async {
    if (_ctx == null || _ctx == nullptr || _ctx!.address == 0) {
      throw Exception('WhisperWorker not initialized');
    }

    final byteData = ByteData.sublistView(rawBytes);

    double chunkMaxAmplitude = 0.0;

    for (int i = 0; i < byteData.lengthInBytes - 1; i += 2) {
      final sample = byteData.getInt16(i, Endian.little);
      final normalizedSample = sample / 32768.0;
      if (normalizedSample.abs() > chunkMaxAmplitude) {
        chunkMaxAmplitude = normalizedSample.abs();
      }
    }

    if (chunkMaxAmplitude < 0.05) {
      _silentSampleCount += byteData.lengthInBytes ~/ 2;
      if (_silentSampleCount > sampleRate * 1.5) {
        _audioBuffer.clear();
        _silentSampleCount = 0;
      }
      return null;
    } else {
      _silentSampleCount = 0;
    }

    //Incrementamos buffer...
    for (int i = 0; i < byteData.lengthInBytes - 1; i += 2) {
      final sample = byteData.getInt16(i, Endian.little);
      _audioBuffer.add(sample / 32768.0);
    }

    if (_audioBuffer.length < sampleRate * 5 || isProcessing) {
      return null;
    }
    isProcessing = true;

    if (_audioBuffer.length > sampleRate * 15) {
      _audioBuffer.removeRange(0, _audioBuffer.length - sampleRate * 15);
    }

    final int samplesToProcess = _audioBuffer.length;

    await Future.delayed(
      const Duration(milliseconds: 1),
    ); // Dandole aire a la UI

    try {
      if (_isDisposed) return null;
      final result = await Isolate.run(
        () => _runWhisperIsolate([
          _ctx!.address,
          List<double>.from(_audioBuffer.take(samplesToProcess)),
        ]),
      );

      if (_audioBuffer.length >= samplesToProcess) {
        _audioBuffer.removeRange(0, samplesToProcess);
      } else {
        _audioBuffer.clear();
      }

      return result;
    } finally {
      isProcessing = false;
    }
  }

  void dispose() {
    _isDisposed = true;
    Future.delayed(const Duration(milliseconds: 500), () {
      if (_ctx != null) {
        freeWhisper(_ctx!);
        _ctx = null;
      }
      _audioBuffer.clear();
    });
  }
}
