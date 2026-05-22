import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nawati/core/di/voice_providers.dart';
import 'package:nawati/features/voice_order/ui/state/live_session_state.dart';
import 'package:path/path.dart' as path;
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
    const assetDir = 'assets/llm_models';
    const assetName = 'ggml-small-q8_0.bin';

    final directory = await getApplicationDocumentsDirectory();
    final filePath = path.join(directory.path, assetName);
    final file = File(filePath);

    if (await file.exists()) {
      return file.path;
    }

    final byteData = await rootBundle.load(path.join(assetDir, assetName));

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
        if (newTranscript.trim().isEmpty) return;
        final currentAccumulated = state.accumulatedTranscript;
        final separator = currentAccumulated.isEmpty ? '' : ' ';
        final newAccumulated =
            '$currentAccumulated$separator${newTranscript.trim()}';

        state = state.copyWith(
          transcript: newTranscript,
          accumulatedTranscript: newAccumulated,
        );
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
