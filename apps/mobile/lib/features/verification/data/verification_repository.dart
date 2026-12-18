import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/features/profile/domain/me.dart';

class VerificationInfo {
  const VerificationInfo({required this.status, this.rejectionReason});

  factory VerificationInfo.fromJson(Map<String, dynamic> j) => VerificationInfo(
    status: switch (j['status']) {
      'PENDING' => VerificationStatus.pending,
      'APPROVED' => VerificationStatus.approved,
      'REJECTED' => VerificationStatus.rejected,
      _ => VerificationStatus.notSubmitted,
    },
    rejectionReason: j['rejectionReason'] as String?,
  );

  final VerificationStatus status;
  final String? rejectionReason;
}

enum UploadKind {
  selfie('selfie'),
  idDocument('id-document');

  const UploadKind(this.api);
  final String api;
}

/// `image/jpeg` or `image/png` from a file name; null for anything else.
String? imageContentType(String fileName) {
  final name = fileName.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
  return null;
}

/// Host verification: upload a selfie and an ID photo, then submit both.
class VerificationRepository {
  VerificationRepository(this._dio, {Dio? storageDio})
    : _storageDio = storageDio ?? Dio();
  final Dio _dio;

  /// For signed S3 URLs, which must not get our auth header.
  final Dio _storageDio;

  Future<VerificationInfo> status() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/verification');
    return VerificationInfo.fromJson(res.data!);
  });

  /// Uploads [bytes] and returns the storage key to submit.
  Future<String> upload(
    UploadKind kind,
    Uint8List bytes,
    String contentType,
  ) => guardApi(() async {
    final ticket = await _dio.post<Map<String, dynamic>>(
      '/uploads',
      data: {'kind': kind.api, 'contentType': contentType},
    );
    final t = ticket.data!;
    final url = t['uploadUrl'] as String;
    final headers = Map<String, dynamic>.from(t['headers'] as Map? ?? {});
    // Local storage in development answers on the API itself (relative URL).
    final client = url.startsWith('http') ? _storageDio : _dio;
    await client.put<void>(
      url,
      data: Stream.value(bytes),
      options: Options(
        headers: {...headers, Headers.contentLengthHeader: bytes.length},
        contentType: contentType,
      ),
    );
    return t['key'] as String;
  });

  Future<VerificationInfo> submit({
    required String selfieKey,
    required String idDocumentKey,
  }) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/verification',
      data: {'selfieKey': selfieKey, 'idDocumentKey': idDocumentKey},
    );
    return VerificationInfo.fromJson(res.data!);
  });
}

final verificationRepositoryProvider = Provider<VerificationRepository>(
  (ref) => VerificationRepository(ref.watch(dioProvider)),
);
