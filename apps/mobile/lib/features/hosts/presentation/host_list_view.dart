import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindaam/core/router/app_router.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/hosts/application/host_list_controller.dart';
import 'package:mindaam/features/hosts/presentation/host_widgets.dart';
import 'package:mindaam/features/onboarding/presentation/profile_setup_screen.dart'
    show languageName;
import 'package:mindaam/features/profile/domain/me.dart';

/// The men's home: [header] on top, then the "Online now" list with a
/// language filter. Pull down to refresh; scrolling near the end loads more.
class HostListView extends ConsumerStatefulWidget {
  const HostListView({required this.header, this.onRefresh, super.key});

  final List<Widget> header;

  /// Also run on pull to refresh, e.g. to update the coin balance.
  final Future<void> Function()? onRefresh;

  @override
  ConsumerState<HostListView> createState() => _HostListViewState();
}

class _HostListViewState extends ConsumerState<HostListView> {
  final _scroll = ScrollController();
  String? _language;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  HostListController get _controller =>
      ref.read(hostListControllerProvider.notifier);

  void _maybeLoadMore() {
    if (_scroll.position.extentAfter > 400) return;
    unawaited(
      _controller.loadMore().catchError((Object e) {
        if (mounted) showError(context, e);
      }),
    );
  }

  Future<void> _refresh() async {
    try {
      await Future.wait([
        _controller.refresh(),
        if (widget.onRefresh != null) widget.onRefresh!(),
      ]);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _pickLanguage(String? code) {
    setState(() => _language = code);
    unawaited(_controller.setLanguage(code));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final list = ref.watch(hostListControllerProvider);

    final body = switch (list) {
      AsyncData(:final value) when value.hosts.isEmpty => [
        _Message(
          key: const Key('hosts-empty'),
          icon: Icons.nights_stay_outlined,
          title: _language == null
              ? l10n.hostsEmpty
              : l10n.hostsEmptyLanguage(languageName(l10n, _language!)),
          detail: l10n.hostsEmptyHint,
        ),
      ],
      AsyncData(:final value) => [
        SliverList.separated(
          itemCount: value.hosts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final host = value.hosts[i];
            return HostTile(
              host: host,
              onTap: () => context.push(Routes.hostFor(host.id)),
            );
          },
        ),
        if (value.loadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
      AsyncError(:final error) => [
        _Message(
          key: const Key('hosts-error'),
          icon: Icons.cloud_off_outlined,
          title: l10n.hostsLoadFailed,
          detail: errorMessage(context, error),
          action: FilledButton.tonal(
            onPressed: () => unawaited(_controller.retry()),
            child: Text(l10n.commonRetry),
          ),
        ),
      ],
      _ => [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
    };

    return RefreshIndicator(
      onRefresh: _refresh,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  sliver: SliverList.list(
                    children: [
                      ...widget.header,
                      const SizedBox(height: 24),
                      Text(l10n.hostsTitle, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
                SliverToBoxAdapter(child: _languageChips(context)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  sliver: SliverMainAxisGroup(slivers: body),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _languageChips(BuildContext context) {
    final l10n = context.l10n;
    Widget chip(String? code, String label) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        key: Key('lang-${code ?? 'all'}'),
        label: Text(label),
        selected: _language == code,
        onSelected: (_) => _pickLanguage(code),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          chip(null, l10n.hostsAllLanguages),
          for (final code in supportedLanguages)
            chip(code, languageName(l10n, code)),
        ],
      ),
    );
  }
}

/// Fills the rest of the screen with a centred icon, text and action.
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.detail,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (detail != null) ...[
              const SizedBox(height: 4),
              Text(
                detail!,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
