import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AuthStatus { authenticated, unauthenticated }

class AuthManager extends AsyncNotifier<AuthStatus> {
  @override
  Future<AuthStatus> build() async {
    await Future.delayed(const Duration(seconds: 2));
    var hasToken = bool.parse("0");
    return hasToken ? AuthStatus.authenticated : AuthStatus.unauthenticated;
  }
}

final authManagerProvider = AsyncNotifierProvider<AuthManager, AuthStatus>(
  AuthManager.new,
);
