import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:mindaam/core/realtime/realtime.dart';
import 'package:mindaam/features/hosts/data/hosts_repository.dart';
import 'package:mindaam/features/hosts/domain/host.dart';

@immutable
class HostListState {
  const HostListState({
    required this.hosts,
    this.nextCursor,
    this.language,
    this.loadingMore = false,
  });

  final List<Host> hosts;
  final int? nextCursor;

  /// Language filter, or null for every language.
  final String? language;
  final bool loadingMore;

  bool get hasMore => nextCursor != null;

  HostListState _more(HostPage page) {
    // The list is re-sorted on the server between pages, so a host can show
    // up twice; keep the first.
    final seen = {for (final h in hosts) h.id};
    return HostListState(
      hosts: [...hosts, ...page.items.where((h) => seen.add(h.id))],
      nextCursor: page.nextCursor,
      language: language,
    );
  }

  HostListState _withHosts(List<Host> value) => HostListState(
    hosts: value,
    nextCursor: nextCursor,
    language: language,
    loadingMore: loadingMore,
  );

  HostListState _withLoadingMore(bool value) => HostListState(
    hosts: hosts,
    nextCursor: nextCursor,
    language: language,
    loadingMore: value,
  );
}

/// The "Online now" list men browse.
class HostListController extends AsyncNotifier<HostListState> {
  HostsRepository get _repo => ref.read(hostsRepositoryProvider);
  String? _language;
  Timer? _refreshSoon;

  @override
  Future<HostListState> build() {
    final sub = ref.watch(realtimeProvider)?.events.listen(_onEvent);
    ref.onDispose(() {
      unawaited(sub?.cancel());
      _refreshSoon?.cancel();
    });
    return _firstPage(_language);
  }

  /// `host:status`: update her row, drop her when she goes offline, or fetch
  /// the list again when someone new comes online.
  void _onEvent(RealtimeEvent e) {
    if (e.type != 'host:status') return;
    final current = state.value;
    if (current == null) return;
    final id = e.data['hostId'];
    final online = e.data['online'] == true;
    final busy = e.data['busy'] == true;
    final i = current.hosts.indexWhere((h) => h.id == id);
    if (i >= 0) {
      final hosts = [...current.hosts];
      if (online) {
        hosts[i] = hosts[i].copyWith(online: true, busy: busy);
      } else {
        hosts.removeAt(i);
      }
      state = AsyncData(current._withHosts(hosts));
    } else if (online) {
      // A burst of hosts coming online triggers one fetch.
      _refreshSoon?.cancel();
      _refreshSoon = Timer(const Duration(seconds: 1), () {
        unawaited(refresh().catchError((Object _) {}));
      });
    }
  }

  Future<HostListState> _firstPage(String? language) async {
    final page = await _repo.online(language: language);
    return HostListState(
      hosts: page.items,
      nextCursor: page.nextCursor,
      language: language,
    );
  }

  /// Pull to refresh. Keeps the current list if it fails, and rethrows so
  /// the screen can say why.
  Future<void> refresh() async {
    final language = _language;
    final fresh = await _firstPage(language);
    if (language == _language) state = AsyncData(fresh);
  }

  /// Shows only hosts who speak [code]; null shows everyone.
  Future<void> setLanguage(String? code) async {
    if (code == _language && state.hasValue) return;
    _language = code;
    await retry();
  }

  /// Loads the first page again, e.g. after it failed.
  Future<void> retry() async {
    final language = _language;
    state = const AsyncLoading();
    final next = await AsyncValue.guard(() => _firstPage(language));
    if (language == _language) state = next;
  }

  /// Loads the next page when the user nears the end of the list.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current._withLoadingMore(true));
    try {
      final page = await _repo.online(
        language: current.language,
        cursor: current.nextCursor,
      );
      if (current.language == _language) state = AsyncData(current._more(page));
    } on Object {
      if (current.language == _language) {
        state = AsyncData(current._withLoadingMore(false));
      }
      rethrow;
    }
  }
}

final hostListControllerProvider =
    AsyncNotifierProvider<HostListController, HostListState>(
      HostListController.new,
      // Dropped when the home screen goes away (e.g. log out), so the next
      // user never sees the previous user's list.
      isAutoDispose: true,
      // The screen shows a "Try again" button instead.
      retry: (_, _) => null,
    );

/// One host's profile page.
final FutureProviderFamily<Host, String> hostProfileProvider = FutureProvider
    .autoDispose
    .family<Host, String>(
      (ref, id) => ref.watch(hostsRepositoryProvider).profile(id),
      retry: (_, _) => null,
    );
