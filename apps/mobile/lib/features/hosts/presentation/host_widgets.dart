import 'package:flutter/material.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/hosts/domain/host.dart';
import 'package:mindaam/features/onboarding/presentation/profile_setup_screen.dart'
    show languageName;

/// Her first photo, or her initial when she has none or it fails to load.
class HostAvatar extends StatelessWidget {
  const HostAvatar({required this.host, this.size = 56, super.key});
  final Host host;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = Container(
      color: scheme.primaryContainer,
      alignment: Alignment.center,
      child: Text(
        host.name.isEmpty ? '?' : host.name.characters.first.toUpperCase(),
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w600,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: SizedBox.square(
        dimension: size,
        child: host.photoUrls.isEmpty
            ? initial
            : Image.network(
                host.photoUrls.first,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => initial,
              ),
      ),
    );
  }
}

/// Online, in a call, or offline, with a coloured dot.
class HostStatus extends StatelessWidget {
  const HostStatus({required this.host, super.key});
  final Host host;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, color) = !host.online
        ? (l10n.hostOffline, Theme.of(context).colorScheme.outline)
        : host.busy
        ? (l10n.hostBusy, Colors.amber.shade700)
        : (l10n.hostOnline, Colors.green.shade600);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

String hostTitle(BuildContext context, Host host) => host.age == null
    ? host.name
    : context.l10n.hostNameAge(host.name, host.age!);

String hostRatingLabel(BuildContext context, Host host) => host.rating == null
    ? context.l10n.hostNew
    : context.l10n.hostRating(
        host.rating!.toStringAsFixed(1),
        host.ratingCount,
      );

String hostLanguages(BuildContext context, Host host) =>
    host.languages.map((c) => languageName(context.l10n, c)).join(', ');

/// One row of the "Online now" list.
class HostTile extends StatelessWidget {
  const HostTile({required this.host, required this.onTap, super.key});
  final Host host;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('host-${host.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              HostAvatar(host: host),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hostTitle(context, host),
                      style: theme.textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hostLanguages(context, host),
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        HostStatus(host: host),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: Colors.amber.shade700,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              hostRatingLabel(context, host),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Icon(
                    Icons.videocam_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  Text(
                    l10n.hostCoinsPerMinute(host.videoCoinsPerMinute),
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
