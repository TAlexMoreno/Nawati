import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AuthStatus { authenticated, unauthenticated }

class AuthManager extends AsyncNotifier<AuthStatus> {
  @override
  Future<AuthStatus> build() async {
    return AuthStatus.authenticated;
  }
}

final authManagerProvider = AsyncNotifierProvider<AuthManager, AuthStatus>(
  AuthManager.new,
);
