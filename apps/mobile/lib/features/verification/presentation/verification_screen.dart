import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/profile/domain/me.dart';
import 'package:mindaam/features/verification/data/verification_repository.dart';

final FutureProvider<VerificationInfo> verificationStatusProvider =
    FutureProvider.autoDispose<VerificationInfo>(
      (ref) => ref.watch(verificationRepositoryProvider).status(),
      retry: (_, _) => null,
    );

/// Picks a photo; tests replace it to skip the system picker.
typedef PhotoPicker =
    Future<({Uint8List bytes, String contentType})?> Function(
      UploadKind kind,
    );

final photoPickerProvider = Provider<PhotoPicker>((ref) {
  final picker = ImagePicker();
  return (kind) async {
    final file = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: kind == UploadKind.selfie
          ? CameraDevice.front
          : CameraDevice.rear,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    final type = file.mimeType ?? imageContentType(file.name) ?? 'image/jpeg';
    return (bytes: await file.readAsBytes(), contentType: type);
  };
});

/// Selfie + ID upload for hosts, and the review status afterwards.
class VerificationScreen extends ConsumerWidget {
  const VerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(verificationStatusProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.verifyTitle)),
      body: switch (status) {
        AsyncData(:final value) => switch (value.status) {
          VerificationStatus.pending => _Notice(
            icon: Icons.hourglass_top_rounded,
            title: l10n.verifyPendingTitle,
            body: l10n.verifyPendingBody,
          ),
          VerificationStatus.approved => _Notice(
            icon: Icons.verified_rounded,
            title: l10n.verifyApprovedTitle,
            body: l10n.verifyApprovedBody,
          ),
          _ => _UploadForm(rejectionReason: value.rejectionReason),
        },
        AsyncError(:final error) => _Notice(
          icon: Icons.cloud_off_outlined,
          title: errorMessage(context, error),
          action: FilledButton.tonal(
            onPressed: () => ref.invalidate(verificationStatusProvider),
            child: Text(l10n.commonRetry),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PageBody(
      children: [
        const SizedBox(height: 40),
        Icon(icon, size: 56, color: theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text(
          title,
          style: theme.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        if (body != null) ...[
          const SizedBox(height: 8),
          Text(body!, textAlign: TextAlign.center),
        ],
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    );
  }
}

typedef _Photo = ({Uint8List bytes, String contentType});

class _UploadForm extends ConsumerStatefulWidget {
  const _UploadForm({this.rejectionReason});
  final String? rejectionReason;

  @override
  ConsumerState<_UploadForm> createState() => _UploadFormState();
}

class _UploadFormState extends ConsumerState<_UploadForm> {
  _Photo? _selfie;
  _Photo? _id;
  bool _sending = false;

  Future<void> _pick(UploadKind kind) async {
    final photo = await ref.read(photoPickerProvider)(kind);
    if (photo == null || !mounted) return;
    if (photo.contentType != 'image/jpeg' && photo.contentType != 'image/png') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.verifyBadType)),
      );
      return;
    }
    setState(() {
      if (kind == UploadKind.selfie) {
        _selfie = photo;
      } else {
        _id = photo;
      }
    });
  }

  Future<void> _submit() async {
    final selfie = _selfie;
    final id = _id;
    if (selfie == null || id == null) return;
    setState(() => _sending = true);
    final repo = ref.read(verificationRepositoryProvider);
    try {
      final selfieKey = await repo.upload(
        UploadKind.selfie,
        selfie.bytes,
        selfie.contentType,
      );
      final idKey = await repo.upload(
        UploadKind.idDocument,
        id.bytes,
        id.contentType,
      );
      await repo.submit(selfieKey: selfieKey, idDocumentKey: idKey);
      ref.invalidate(verificationStatusProvider);
      await ref
          .read(sessionControllerProvider.notifier)
          .refreshMe()
          .catchError((Object _) {});
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return PageBody(
      children: [
        if (widget.rejectionReason != null) ...[
          Card(
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.verifyRejectedTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(l10n.verifyRejectedReason(widget.rejectionReason!)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(l10n.verifyIntro),
        const SizedBox(height: 20),
        _PhotoSlot(
          key: const Key('verify-selfie'),
          title: l10n.verifySelfie,
          hint: l10n.verifySelfieHint,
          photo: _selfie,
          onPick: _sending ? null : () => _pick(UploadKind.selfie),
        ),
        const SizedBox(height: 12),
        _PhotoSlot(
          key: const Key('verify-id'),
          title: l10n.verifyId,
          hint: l10n.verifyIdHint,
          photo: _id,
          onPick: _sending ? null : () => _pick(UploadKind.idDocument),
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          key: const Key('verify-submit'),
          label: l10n.verifySubmit,
          busy: _sending,
          onPressed: _selfie != null && _id != null ? _submit : null,
        ),
      ],
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.title,
    required this.hint,
    required this.photo,
    required this.onPick,
    super.key,
  });

  final String title;
  final String hint;
  final _Photo? photo;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPick,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox.square(
                  dimension: 72,
                  child: photo == null
                      ? ColoredBox(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Icon(Icons.add_a_photo_outlined),
                        )
                      : Image.memory(photo!.bytes, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(hint, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              TextButton(
                onPressed: onPick,
                child: Text(photo == null ? l10n.verifyAdd : l10n.verifyRetake),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
