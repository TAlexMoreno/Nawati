import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nawati/features/auth/ui/auth_manager.dart';
import 'package:nawati/features/auth/ui/login_screen.dart';
import 'package:nawati/features/auth/ui/splash_screen.dart';
import 'package:nawati/features/home/ui/home_screen.dart';
import 'package:nawati/features/voice_order/ui/screens/live_session_screen.dart';

final _routerRefreshProvider = Provider<_RouterRefreshNotifier>((ref) {
  final notifier = _RouterRefreshNotifier(ref);
  ref.onDispose(notifier.dispose);
  return notifier;
});

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ref.watch(_routerRefreshProvider);

  return GoRouter(
    refreshListenable: refreshNotifier,
    initialLocation: "/home",
    routes: [
      GoRoute(path: "/", builder: (context, state) => const SplashScreen()),
      GoRoute(path: "/login", builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: "/home",
        builder: (context, state) => const LiveSessionScreen(),
      ),
    ],
    redirect: (context, state) {
      final authStatus = ref.read(authManagerProvider);

      if (authStatus.isLoading) {
        if (state.matchedLocation != "/") {
          return "/";
        }
        return null;
      } else if (authStatus.value == AuthStatus.unauthenticated) {
        return "/login";
      } else {
        return "/home";
      }
    },
  );
});

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(this._ref) {
    _ref.listen<AsyncValue<AuthStatus>>(authManagerProvider, (_, __) {
      notifyListeners();
    });
  }

  final Ref _ref;
}
