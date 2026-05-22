import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nawati/features/voice_order/data/repos/live_session_repository.dart';

final liveSessionRepositoryProvider = Provider<LiveSessionRepository>((ref) {
  return LiveSessionRepository();
});
