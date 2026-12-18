import 'package:dio/dio.dart';

/// One field problem from a `VALIDATION_FAILED` response.
class FieldError {
  const FieldError(this.field, this.message);
  final String field;
  final String message;
}

/// Every failed API call surfaces as this. [code] is the stable error code
/// from the API (see services/api/src/common/errors.ts), or [networkError]
/// when the server could not be reached.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.status,
    this.fieldErrors = const [],
  });

  /// Parses the API's `{ error: { code, message, details } }` body.
  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response == null) {
      return ApiException(code: networkError, message: e.message ?? '');
    }
    final data = response.data;
    final error = data is Map ? data['error'] : null;
    if (error is! Map) {
      return ApiException(
        code: unknownError,
        message: '',
        status: response.statusCode,
      );
    }
    final details = error['details'];
    return ApiException(
      code: error['code'] is String ? error['code'] as String : unknownError,
      message: error['message'] is String ? error['message'] as String : '',
      status: response.statusCode,
      fieldErrors: [
        if (details is List)
          for (final d in details)
            if (d is Map && d['field'] is String && d['message'] is String)
              FieldError(d['field'] as String, d['message'] as String),
      ],
    );
  }

  static const networkError = 'NETWORK_ERROR';
  static const unknownError = 'UNKNOWN';

  final String code;

  /// Human-readable message written by the API for end users.
  final String message;
  final int? status;
  final List<FieldError> fieldErrors;

  bool get isNetwork => code == networkError;
  bool get isUnauthenticated => status == 401;

  @override
  String toString() => 'ApiException($code, $status): $message';
}

/// Runs [request] and converts Dio failures into [ApiException].
Future<T> guardApi<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on DioException catch (e) {
    final inner = e.error;
    if (inner is ApiException) throw inner;
    throw ApiException.fromDio(e);
  }
}
