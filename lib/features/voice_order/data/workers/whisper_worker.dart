import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:nawati/core/ffi/whisper_bindings.dart';

String _runWhisperIsolate(List<dynamic> args) {
  final int ctxAddress = args[0] as int;
  final List<double> audioChunk = args[1] as List<double>;

  final ctxPointer = Pointer<Void>.fromAddress(ctxAddress);

  final pcmPointer = calloc<Float>(audioChunk.length);
  final pcmView = pcmPointer.asTypedList(audioChunk.length);
  pcmView.setAll(0, audioChunk);

  final resultPointer = transcribeWhisper(
    ctxPointer,
    pcmPointer,
    audioChunk.length,
  );

  String textResult = '';
  if (resultPointer != nullptr) {
    int length = 0;
    final ptr = resultPointer.cast<Uint8>();
    while (ptr[length] != 0) {
      length++;
    }

    textResult = utf8.decode(ptr.asTypedList(length), allowMalformed: true);

    if (textResult.isNotEmpty) {
      textResult = textResult.replaceAll(RegExp(r'\[.*?\]'), '');
      textResult = textResult.replaceAll(RegExp(r'\(.*?\)'), '');
      textResult = textResult.trim();
    }
  }

  calloc.free(pcmPointer);
  return textResult;
}

class WhisperWorker {
  Pointer<Void>? _ctx;
  final List<double> _continuousQueue = []; //FiFo
  static const int sampleRate = 16000;

  bool _isProcessing = false;
  bool _isDisposed = false;
  bool _hasActiveSpeech = false;
  int _silenceCounter = 0;

  // NUEVO: Emitimos los resultados por aquí para que el Repositorio los escuche
  final StreamController<String> _textStreamCtrl = StreamController.broadcast();
  Stream<String> get textStream => _textStreamCtrl.stream;

  void initialize(String modelPath, {bool debugMode = false}) {
    final pointerPath = modelPath.toNativeUtf8();
    _ctx = initWhisper(pointerPath, debugMode);
    calloc.free(pointerPath);

    if (_ctx == null || _ctx == nullptr || _ctx!.address == 0) {
      throw Exception('Whisper C++ initialization failed.');
    }
  }

  // --- 1. EL PRODUCTOR: Solo decodifica y encola ---
  // --- 1. EL PRODUCTOR INTELIGENTE (Agrupa por frases) ---
  void feedAudio(Uint8List rawBytes) {
    if (_isDisposed) return;

    final byteData = ByteData.sublistView(rawBytes);

    for (int i = 0; i < byteData.lengthInBytes - 1; i += 2) {
      final sample = byteData.getInt16(i, Endian.little);
      final floatSample = sample / 32768.0;

      _continuousQueue.add(floatSample);

      // Si detectamos voz, reseteamos el contador de silencio
      if (floatSample.abs() > 0.05) {
        _silenceCounter = 0;
        _hasActiveSpeech = true;
      } else {
        _silenceCounter++;
      }
    }

    // REGLA A: Si nadie está hablando y hay más de 1.5 seg de estática, tiramos la basura
    if (!_hasActiveSpeech && _continuousQueue.length > sampleRate * 1.5) {
      _continuousQueue.clear();
      _silenceCounter = 0;
      return;
    }

    // REGLA B: Si el usuario estaba hablando y hace una pausa de 0.8 segundos (800ms),
    // O si lleva hablando más de 10 segundos seguidos, mandamos la frase a transcribir.
    if (_hasActiveSpeech &&
        (_silenceCounter > sampleRate * 0.8 ||
            _continuousQueue.length > sampleRate * 10)) {
      _consumeQueue();
    }
  }

  // --- 2. EL CONSUMIDOR: Saca de la cola en orden cronológico ---
  Future<void> _consumeQueue() async {
    // Evitamos bloqueos si ya está procesando
    if (_isProcessing || _isDisposed) return;

    _isProcessing = true;

    try {
      // 1. Extraemos la frase completa de la cola
      final chunkToProcess = List<double>.from(_continuousQueue);

      // 2. Limpiamos la cola y el estado para recibir la siguiente frase
      _continuousQueue.clear();
      _hasActiveSpeech = false;
      _silenceCounter = 0;

      // 3. Extraemos el puntero de forma segura para el Isolate
      final int contextAddress = _ctx!.address;

      // 4. Enviamos toda la frase con contexto al Isolate
      final result = await Isolate.run(
        () => _runWhisperIsolate([contextAddress, chunkToProcess]),
      );

      // 5. Emitimos la frase traducida a la UI
      if (result.isNotEmpty && !_isDisposed) {
        _textStreamCtrl.add(result);
      }
    } finally {
      _isProcessing = false;

      // Si mientras procesábamos, el usuario terminó OTRA frase rápida, la encolamos
      if (_hasActiveSpeech && _silenceCounter > sampleRate * 0.8) {
        _consumeQueue();
      }
    }
  }

  void dispose() {
    _isDisposed = true;
    _textStreamCtrl.close();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (_ctx != null && _ctx != nullptr) {
        freeWhisper(_ctx!);
        _ctx = null;
      }
      _continuousQueue.clear();
    });
  }
}
