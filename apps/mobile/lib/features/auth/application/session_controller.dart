import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/core/storage/token_storage.dart';
import 'package:mindaam/features/auth/data/auth_repository.dart';
import 'package:mindaam/features/auth/data/token_pair.dart';
import 'package:mindaam/features/profile/data/me_repository.dart';
import 'package:mindaam/features/profile/domain/me.dart';

/// Who is signed in. `null` means signed out; loading while the app starts.
///
/// The router watches this to decide between login, onboarding and home.
class SessionController extends AsyncNotifier<Me?> {
  TokenStorage get _tokens => ref.read(tokenStorageProvider);
  MeRepository get _me => ref.read(meRepositoryProvider);

  @override
  Future<Me?> build() async {
    final sub = ref
        .read(sessionExpiredProvider)
        .stream
        .listen((_) => state = const AsyncData(null));
    ref.onDispose(sub.cancel);

    if (await _tokens.read() == null) return null;
    try {
      return await _me.fetch();
    } on ApiException catch (e) {
      if (!e.isUnauthenticated) rethrow;
      await _tokens.clear();
      return null;
    }
  }

  /// Called after the OTP is verified.
  Future<void> signIn(TokenPair tokens) async {
    await _tokens.write(tokens);
    state = const AsyncLoading<Me?>();
    state = await AsyncValue.guard<Me?>(_me.fetch);
  }

  /// Replaces the cached user after an API call that returned the new one.
  void setMe(Me me) => state = AsyncData(me);

  /// Fetches the latest user without showing a loading screen.
  Future<void> refreshMe() async => setMe(await _me.fetch());

  /// Starts over from stored tokens, e.g. after a failed launch.
  void reload() => ref.invalidateSelf();

  Future<void> signOut() async {
    final tokens = await _tokens.read();
    await _tokens.clear();
    state = const AsyncData(null);
    if (tokens != null) {
      // Best effort: the local sign-out already happened.
      final auth = ref.read(authRepositoryProvider);
      unawaited(
        Future(
          () => auth.logout(tokens.refreshToken),
        ).catchError((Object _) {}),
      );
    }
  }

  Future<void> deleteAccount() async {
    await _me.deleteAccount();
    await _tokens.clear();
    state = const AsyncData(null);
  }
}

final sessionControllerProvider = AsyncNotifierProvider<SessionController, Me?>(
  SessionController.new,
);
