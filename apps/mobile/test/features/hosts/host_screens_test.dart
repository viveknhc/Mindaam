import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/core/realtime/realtime.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/hosts/data/hosts_repository.dart';
import 'package:mindaam/features/hosts/domain/host.dart';
import 'package:mindaam/features/hosts/presentation/host_list_view.dart';
import 'package:mindaam/features/hosts/presentation/host_profile_screen.dart';
import 'package:mindaam/features/profile/domain/me.dart';
import 'package:mindaam/l10n/gen/app_localizations.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_realtime.dart';

class _Repo extends Mock implements HostsRepository {}

class _Session extends SessionController {
  _Session(this.me);
  final Me me;
  @override
  Future<Me?> build() async => me;
}

Host host(String id, {bool online = true, bool busy = false}) => Host(
  id: id,
  name: 'Anu $id',
  age: 24,
  languages: const ['ml'],
  rating: 4.5,
  ratingCount: 10,
  online: online,
  busy: busy,
  audioCoinsPerMinute: 30,
  videoCoinsPerMinute: 60,
);

const _network = ApiException(code: ApiException.networkError, message: '');

void main() {
  late _Repo repo;

  setUp(() => repo = _Repo());

  Future<void> pump(
    WidgetTester tester,
    String initial, {
    int coins = 100,
  }) async {
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: HostListView(header: [Text('header')]),
          ),
        ),
        GoRoute(
          path: '/hosts/:id',
          builder: (_, s) => HostProfileScreen(hostId: s.pathParameters['id']!),
        ),
      ],
    );
    final me = Me(
      id: 'me',
      status: 'ACTIVE',
      profileComplete: true,
      needsConsent: false,
      gender: Gender.male,
      coinBalance: coins,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hostsRepositoryProvider.overrideWithValue(repo),
          realtimeProvider.overrideWithValue(FakeRealtime()),
          sessionControllerProvider.overrideWith(() => _Session(me)),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
  }

  group('host list', () {
    testWidgets('shows a spinner, then the hosts', (tester) async {
      final page = Completer<HostPage>();
      when(() => repo.online()).thenAnswer((_) => page.future);
      await pump(tester, '/');
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      page.complete(HostPage(items: [host('a'), host('b', busy: true)]));
      await tester.pumpAndSettle();

      expect(find.text('Anu a, 24'), findsOneWidget);
      expect(find.text('Anu b, 24'), findsOneWidget);
      expect(find.text('In a call'), findsOneWidget);
      expect(find.text('60 coins/min'), findsNWidgets(2));
    });

    testWidgets('says so when nobody is online', (tester) async {
      when(
        () => repo.online(),
      ).thenAnswer((_) async => const HostPage(items: []));
      await pump(tester, '/');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hosts-empty')), findsOneWidget);
      expect(find.text('No hosts are online right now.'), findsOneWidget);
    });

    testWidgets('shows an error with a retry that works', (tester) async {
      when(() => repo.online()).thenThrow(_network);
      await pump(tester, '/');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hosts-error')), findsOneWidget);

      when(
        () => repo.online(),
      ).thenAnswer((_) async => HostPage(items: [host('a')]));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Anu a, 24'), findsOneWidget);
    });

    testWidgets('filters by language', (tester) async {
      when(
        () => repo.online(),
      ).thenAnswer((_) async => HostPage(items: [host('a')]));
      when(
        () => repo.online(language: 'ta'),
      ).thenAnswer((_) async => const HostPage(items: []));
      await pump(tester, '/');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('lang-ta')));
      await tester.tap(find.byKey(const Key('lang-ta')));
      await tester.pumpAndSettle();
      expect(
        find.text('No hosts who speak Tamil are online right now.'),
        findsOneWidget,
      );
    });

    testWidgets('opens a profile on tap', (tester) async {
      when(
        () => repo.online(),
      ).thenAnswer((_) async => HostPage(items: [host('a')]));
      when(() => repo.profile('a')).thenAnswer((_) async => host('a'));
      await pump(tester, '/');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('host-a')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('call-video')), findsOneWidget);
    });
  });

  group('host profile', () {
    FilledButton video(WidgetTester tester) => tester.widget(
      find.descendant(
        of: find.byKey(const Key('call-video')),
        matching: find.byType(FilledButton),
      ),
    );

    testWidgets('call buttons are off while she is busy', (tester) async {
      when(
        () => repo.profile('a'),
      ).thenAnswer((_) async => host('a', busy: true));
      await pump(tester, '/hosts/a');
      await tester.pumpAndSettle();

      expect(video(tester).onPressed, isNull);
      expect(
        find.text("You can call her when she's online and not in a call."),
        findsOneWidget,
      );
    });

    testWidgets('asks for coins when the balance is below one minute', (
      tester,
    ) async {
      when(() => repo.profile('a')).thenAnswer((_) async => host('a'));
      await pump(tester, '/hosts/a', coins: 40);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('call-video')));
      await tester.pump();
      expect(
        find.text('You need at least 60 coins for one minute of this call.'),
        findsOneWidget,
      );
    });

    testWidgets('shows an error for an unavailable profile', (tester) async {
      when(() => repo.profile('a')).thenThrow(
        const ApiException(
          code: 'NOT_FOUND',
          message: 'This profile is not available.',
        ),
      );
      await pump(tester, '/hosts/a');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('host-error')), findsOneWidget);
      expect(find.text('This profile is not available.'), findsOneWidget);
    });
  });
}
