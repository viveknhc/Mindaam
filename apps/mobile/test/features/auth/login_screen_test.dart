import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/features/auth/data/auth_repository.dart';
import 'package:mindaam/features/auth/presentation/login_screen.dart';
import 'package:mindaam/l10n/gen/app_localizations.dart';
import 'package:mocktail/mocktail.dart';

class _AuthRepo extends Mock implements AuthRepository {}

void main() {
  late _AuthRepo repo;
  late List<String> pushed;

  setUpAll(() => registerFallbackValue(LoginMethod.phone));

  setUp(() {
    repo = _AuthRepo();
    pushed = [];
  });

  Future<void> pump(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const LoginScreen()),
        GoRoute(
          path: '/login/otp',
          builder: (_, s) {
            pushed.add(s.uri.toString());
            return const Scaffold(body: Text('OTP'));
          },
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('rejects an invalid phone number without calling the API', (
    tester,
  ) async {
    await pump(tester);
    await tester.enterText(find.byKey(const Key('login-input')), '12345');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();

    expect(
      find.text('Enter a valid 10-digit Indian mobile number'),
      findsOneWidget,
    );
    verifyNever(() => repo.requestCode(any(), any()));
  });

  testWidgets('sends the code to +91 number and opens the OTP screen', (
    tester,
  ) async {
    when(
      () => repo.requestCode(any(), any()),
    ).thenAnswer((_) async => const Duration(minutes: 5));
    await pump(tester);

    await tester.enterText(find.byKey(const Key('login-input')), '9876543210');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    verify(
      () => repo.requestCode(LoginMethod.phone, '+919876543210'),
    ).called(1);
    expect(pushed.single, contains('to=%2B919876543210'));
  });

  testWidgets('shows the API message when the request fails', (tester) async {
    when(() => repo.requestCode(any(), any())).thenThrow(
      const ApiException(
        code: 'RATE_LIMITED',
        message: 'Too many attempts. Try again later.',
        status: 429,
      ),
    );
    await pump(tester);

    await tester.enterText(find.byKey(const Key('login-input')), '9876543210');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Too many attempts. Try again later.'), findsOneWidget);
  });
}
