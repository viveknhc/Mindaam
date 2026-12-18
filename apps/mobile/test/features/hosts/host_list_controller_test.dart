import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/core/realtime/realtime.dart';
import 'package:mindaam/features/hosts/application/host_list_controller.dart';
import 'package:mindaam/features/hosts/data/hosts_repository.dart';
import 'package:mindaam/features/hosts/domain/host.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/fake_realtime.dart';

Map<String, Object?> hostJson(String id, {bool busy = false}) => {
  'id': id,
  'name': 'Host $id',
  'age': 24,
  'languages': ['ml', 'en'],
  'bio': null,
  'photoUrls': <String>[],
  'rating': 4.5,
  'ratingCount': 12,
  'online': true,
  'busy': busy,
  'audioCoinsPerMinute': 30,
  'videoCoinsPerMinute': 60,
};

void main() {
  late FakeAdapter adapter;
  late ProviderContainer container;
  late FakeRealtime realtime;

  setUp(() {
    adapter = FakeAdapter((_) => (status: 200, body: null));
    realtime = FakeRealtime();
    final dio = Dio(BaseOptions(baseUrl: 'http://api'))
      ..httpClientAdapter = adapter;
    // Listening keeps the auto-dispose provider alive for the whole test.
    container = ProviderContainer(
      overrides: [
        hostsRepositoryProvider.overrideWithValue(HostsRepository(dio)),
        realtimeProvider.overrideWithValue(realtime),
      ],
    )..listen(hostListControllerProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  HostListController controller() =>
      container.read(hostListControllerProvider.notifier);
  Future<HostListState> loaded() =>
      container.read(hostListControllerProvider.future);

  test('parses a host card from the API', () {
    final h = Host.fromJson(hostJson('a', busy: true));
    expect(h.name, 'Host a');
    expect(h.rating, 4.5);
    expect(h.videoCoinsPerMinute, 60);
    expect(h.canBeCalled, isFalse);
  });

  test('loads the first page with the page size and no filter', () async {
    adapter.handler = (_) => (
      status: 200,
      body: {
        'items': [hostJson('a'), hostJson('b')],
        'nextCursor': null,
      },
    );
    final s = await loaded();

    expect(s.hosts.map((h) => h.id), ['a', 'b']);
    expect(s.hasMore, isFalse);
    final q = adapter.requests.single.queryParameters;
    expect(adapter.requests.single.path, '/hosts/online');
    expect(q['limit'], HostsRepository.pageSize);
    expect(q.containsKey('language'), isFalse);
  });

  test('loadMore appends the next page and drops duplicates', () async {
    adapter.handler = (r) => r.queryParameters['cursor'] == null
        ? (
            status: 200,
            body: {
              'items': [hostJson('a'), hostJson('b')],
              'nextCursor': 2,
            },
          )
        : (
            status: 200,
            body: {
              'items': [hostJson('b'), hostJson('c')],
              'nextCursor': null,
            },
          );
    await loaded();
    await controller().loadMore();

    final s = container.read(hostListControllerProvider).value!;
    expect(s.hosts.map((h) => h.id), ['a', 'b', 'c']);
    expect(s.hasMore, isFalse);
    expect(adapter.requests.last.queryParameters['cursor'], 2);

    // Nothing more to load: no extra request.
    await controller().loadMore();
    expect(adapter.requests, hasLength(2));
  });

  test('setLanguage reloads with the filter', () async {
    adapter.handler = (r) => (
      status: 200,
      body: {
        'items': r.queryParameters['language'] == 'ta'
            ? [hostJson('t')]
            : [hostJson('a')],
        'nextCursor': null,
      },
    );
    await loaded();
    await controller().setLanguage('ta');

    final s = container.read(hostListControllerProvider).value!;
    expect(s.language, 'ta');
    expect(s.hosts.single.id, 't');
    expect(adapter.requests.last.queryParameters['language'], 'ta');
  });

  test('a failed refresh keeps the list and reports the error', () async {
    adapter.handler = (_) => (
      status: 200,
      body: {
        'items': [hostJson('a')],
        'nextCursor': null,
      },
    );
    await loaded();
    adapter.handler = (_) => (status: 500, body: apiError('INTERNAL'));

    await expectLater(controller().refresh(), throwsA(isA<ApiException>()));
    expect(
      container.read(hostListControllerProvider).value!.hosts.single.id,
      'a',
    );
  });

  test('a failed first page is an error, and retry recovers', () async {
    adapter.handler = (_) => (status: 500, body: apiError('INTERNAL'));
    await expectLater(loaded(), throwsA(isA<ApiException>()));
    expect(container.read(hostListControllerProvider).hasError, isTrue);

    adapter.handler = (_) => (
      status: 200,
      body: {
        'items': [hostJson('a')],
        'nextCursor': null,
      },
    );
    await controller().retry();
    expect(
      container.read(hostListControllerProvider).value!.hosts,
      hasLength(1),
    );
  });

  test('host:status updates, removes and adds hosts live', () async {
    var round = 0;
    adapter.handler = (_) => (
      status: 200,
      body: {
        'items': [
          hostJson('a'),
          if (round > 0) hostJson('n'),
          hostJson('b'),
        ],
        'nextCursor': null,
      },
    );
    await loaded();
    HostListState s() => container.read(hostListControllerProvider).value!;

    realtime.push('host:status', {'hostId': 'a', 'online': true, 'busy': true});
    expect(s().hosts.first.busy, isTrue);

    realtime.push('host:status', {'hostId': 'b', 'online': false});
    expect(s().hosts.map((h) => h.id), ['a']);

    round = 1;
    realtime.push('host:status', {'hostId': 'n', 'online': true});
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(s().hosts.map((h) => h.id), ['a', 'n', 'b']);
  });
}
