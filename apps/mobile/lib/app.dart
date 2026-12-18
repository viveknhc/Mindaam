import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/realtime/live_sync.dart';
import 'package:mindaam/core/router/app_router.dart';
import 'package:mindaam/core/theme/app_theme.dart';
import 'package:mindaam/features/calls/application/call_controller.dart';
import 'package:mindaam/l10n/gen/app_localizations.dart';

class MindaamApp extends ConsumerWidget {
  const MindaamApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
      ..watch(liveSyncProvider)
      // Open the call screen when a call starts or rings; close it after.
      ..listen(callControllerProvider, (previous, next) {
        final router = ref.read(routerProvider);
        // The top screen, including pushed ones: the configuration's uri
        // only reflects the base location, not routes opened with push.
        final matches = router.routerDelegate.currentConfiguration;
        final onCall =
            matches.isNotEmpty && matches.last.matchedLocation == Routes.call;
        if (next != null && !onCall) {
          unawaited(router.push(Routes.call));
        } else if (next == null && onCall && router.canPop()) {
          router.pop();
        }
      });
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: ref.watch(routerProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
    );
  }
}
