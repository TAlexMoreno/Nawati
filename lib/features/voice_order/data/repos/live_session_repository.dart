import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nawati/features/voice_order/data/workers/whisper_worker.dart';
import 'package:record/record.dart';

class LiveSessionRepository {
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Uint8List>? _audioSubscription;

  final _textStreamController = StreamController<String>.broadcast();

  WhisperWorker? _worker;

  StreamSubscription<String>? _workerSubscription;
  Stream<String> get textStream => _textStreamController.stream;

  Future<void> startLiveSession(String modelPath) async {
    // 1. Inicializamos
    _worker = WhisperWorker();
    _worker!.initialize(modelPath, debugMode: false);

    // 2. Escuchamos los resultados que escupe el Consumidor del Worker
    _workerSubscription = _worker!.textStream.listen((newText) {
      _textStreamController.add(newText);
    });

    // 3. Configuramos el micrófono (Productor)
    final recordConfig = const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: 16000,
      numChannels: 1,
    );

    final audioStream = await _recorder.startStream(recordConfig);

    // 4. Alimentamos al Productor a lo bestia, sin hacer 'await'
    _audioSubscription = audioStream.listen((Uint8List chunk) {
      _worker?.feedAudio(chunk);
    });
  }

  Future<void> stopLiveSession() async {
    await _audioSubscription?.cancel();
    await _recorder.stop();
    await _workerSubscription?.cancel();
    _worker?.dispose();
    _worker = null;
  }
}
