import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nawati/features/auth/ui/auth_manager.dart';
import 'package:nawati/features/auth/ui/login_screen.dart';
import 'package:nawati/features/auth/ui/splash_screen.dart';
import 'package:nawati/features/home/ui/home_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authStatus = ref.watch(authManagerProvider);
  return GoRouter(
    routes: [
      GoRoute(path: "/", builder: (context, state) => const SplashScreen()),
      GoRoute(path: "/login", builder: (context, state) => const LoginScreen()),
      GoRoute(path: "/home", builder: (context, state) => const HomeScreen()),
    ],
    redirect: (context, state) {
      if (authStatus.isLoading) {
        return "/";
      } else if (authStatus.value == AuthStatus.unauthenticated) {
        return "/login";
      } else {
        return "/home";
      }
    },
  );
});
