import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/realtime/realtime.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';

/// Keeps the signed-in user's coins and earnings current from server pushes.
/// Watched once by the app so it runs while anyone is signed in.
final liveSyncProvider = Provider<void>((ref) {
  final realtime = ref.watch(realtimeProvider);
  if (realtime == null) return;
  final sub = realtime.events.listen((e) {
    final session = ref.read(sessionControllerProvider.notifier);
    final me = ref.read(sessionControllerProvider).value;
    if (me == null) return;
    int? number(String key) => (e.data[key] as num?)?.toInt();
    switch (e.type) {
      case 'wallet:updated' || 'call:charged' || 'call:low-balance':
        final coins = number('coinBalance');
        if (coins != null) session.setMe(me.copyWith(coinBalance: coins));
      case 'earnings:updated':
        final paise = number('earningsPaise');
        if (paise != null) session.setMe(me.copyWith(earningsPaise: paise));
      case 'account:suspended':
        unawaited(session.refreshMe().catchError((Object _) {}));
    }
  });
  ref.onDispose(sub.cancel);
});
