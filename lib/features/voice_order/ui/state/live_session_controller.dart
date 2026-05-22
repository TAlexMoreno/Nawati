import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nawati/core/di/voice_providers.dart';
import 'package:nawati/features/voice_order/ui/state/live_session_state.dart';
import 'package:path_provider/path_provider.dart';

class LiveSessionController extends Notifier<LiveSessionState> {
  StreamSubscription<String>? _transcriptSub;

  @override
  LiveSessionState build() {
    ref.onDispose(() {
      _transcriptSub?.cancel();
      ref.read(liveSessionRepositoryProvider).stopLiveSession();
    });
    return LiveSessionState();
  }

  Future<String> _extractModelToStorage() async {
    const assetPath = 'assets/llm_models/ggml-tiny-q5_1.bin';

    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/model.bin';
    final file = File(filePath);

    if (await file.exists()) {
      return file.path;
    }

    final byteData = await rootBundle.load(assetPath);

    await file.writeAsBytes(
      byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      ),
    );

    return file.path;
  }

  Future<void> startSession() async {
    state = state.copyWith(isListening: true, error: null, transcript: "");
    try {
      final repo = ref.read(liveSessionRepositoryProvider);
      await repo.startLiveSession(await _extractModelToStorage());
      _transcriptSub = repo.textStream.listen((newTranscript) {
        state = state.copyWith(transcript: newTranscript);
      });
    } catch (e) {
      state = state.copyWith(isListening: false, error: e.toString());
    }
  }

  Future<void> stopSession() async {
    await ref.read(liveSessionRepositoryProvider).stopLiveSession();
    _transcriptSub?.cancel();
    state = state.copyWith(isListening: false);
  }
}

final liveSessionProvider =
    NotifierProvider<LiveSessionController, LiveSessionState>(
      LiveSessionController.new,
    );
