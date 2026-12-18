import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/core/storage/token_storage.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/auth/data/auth_repository.dart';
import 'package:mindaam/features/auth/data/token_pair.dart';
import 'package:mindaam/features/profile/data/me_repository.dart';
import 'package:mindaam/features/profile/domain/me.dart';
import 'package:mocktail/mocktail.dart';

class _MeRepo extends Mock implements MeRepository {}

class _AuthRepo extends Mock implements AuthRepository {}

const _tokens = TokenPair(accessToken: 'a', refreshToken: 'r');
const _user = Me(
  id: 'u1',
  status: 'ACTIVE',
  profileComplete: true,
  needsConsent: false,
  gender: Gender.male,
);

void main() {
  late _MeRepo meRepo;
  late _AuthRepo authRepo;
  late MemoryTokenStorage storage;

  ProviderContainer make() {
    final c = ProviderContainer(
      overrides: [
        meRepositoryProvider.overrideWithValue(meRepo),
        authRepositoryProvider.overrideWithValue(authRepo),
        tokenStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    meRepo = _MeRepo();
    authRepo = _AuthRepo();
    storage = MemoryTokenStorage();
  });

  test('no stored tokens means signed out, without calling the API', () async {
    final c = make();
    expect(await c.read(sessionControllerProvider.future), isNull);
    verifyNever(() => meRepo.fetch());
  });

  test('stored tokens restore the user', () async {
    storage.tokens = _tokens;
    when(() => meRepo.fetch()).thenAnswer((_) async => _user);
    final c = make();
    expect(await c.read(sessionControllerProvider.future), _user);
  });

  test('a 401 on launch clears tokens and signs out', () async {
    storage.tokens = _tokens;
    when(() => meRepo.fetch()).thenThrow(
      const ApiException(code: 'UNAUTHENTICATED', message: '', status: 401),
    );
    final c = make();
    expect(await c.read(sessionControllerProvider.future), isNull);
    expect(storage.tokens, isNull);
  });

  test('signIn stores tokens and loads the user', () async {
    when(() => meRepo.fetch()).thenAnswer((_) async => _user);
    final c = make();
    await c.read(sessionControllerProvider.future);

    await c.read(sessionControllerProvider.notifier).signIn(_tokens);

    expect(storage.tokens, _tokens);
    expect(c.read(sessionControllerProvider).value, _user);
  });

  test('signOut clears locally even if the server call fails', () async {
    storage.tokens = _tokens;
    when(() => meRepo.fetch()).thenAnswer((_) async => _user);
    when(() => authRepo.logout(any())).thenThrow(
      const ApiException(code: ApiException.networkError, message: ''),
    );
    final c = make();
    await c.read(sessionControllerProvider.future);

    await c.read(sessionControllerProvider.notifier).signOut();
    await Future<void>.delayed(Duration.zero); // let the background logout run

    expect(storage.tokens, isNull);
    expect(c.read(sessionControllerProvider).value, isNull);
    verify(() => authRepo.logout('r')).called(1);
  });

  test('session-expired signal signs the user out', () async {
    storage.tokens = _tokens;
    when(() => meRepo.fetch()).thenAnswer((_) async => _user);
    final c = make();
    await c.read(sessionControllerProvider.future);

    c.read(sessionExpiredProvider).fire();
    await Future<void>.delayed(Duration.zero);

    expect(c.read(sessionControllerProvider).value, isNull);
  });
}
