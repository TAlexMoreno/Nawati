import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nawati/features/voice_order/data/workers/whisper_worker.dart';
import 'package:record/record.dart';

class LiveSessionRepository {
  final AudioRecorder _recorder = AudioRecorder();
  WhisperWorker? _whisperWorker;
  StreamSubscription<Uint8List>? _audioSubscription;

  final _textStreamController = StreamController<String>.broadcast();
  Stream<String> get textStream => _textStreamController.stream;

  Future<void> startLiveSession(String modelPath) async {
    if (!await _recorder.hasPermission()) {
      throw Exception('Audio recording permission denied');
    }

    _whisperWorker = WhisperWorker();
    _whisperWorker!.initialize(modelPath, debugMode: kDebugMode);

    final audioStream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        bitRate: 16000,
        numChannels: 1,
      ),
    );

    _audioSubscription = audioStream.listen((Uint8List chunk) async {
      final transcription = await _whisperWorker?.appendAndTranscribe(chunk);
      if (transcription != null && transcription.isNotEmpty) {
        _textStreamController.add(transcription);
      }
    });
  }

  Future<void> stopLiveSession() async {
    await _audioSubscription?.cancel();
    await _recorder.stop();
    _whisperWorker?.dispose();
    _whisperWorker = null;
  }
}
