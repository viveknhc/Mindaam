import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindaam/core/network/api_exception.dart';

DioException _withBody(int status, Object? body) {
  final req = RequestOptions(path: '/x');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: req,
    response: Response(requestOptions: req, statusCode: status, data: body),
  );
}

void main() {
  test('parses the API error body', () {
    final e = ApiException.fromDio(
      _withBody(400, {
        'error': {
          'code': 'VALIDATION_FAILED',
          'message': 'Some fields are missing or invalid.',
          'details': [
            {'field': 'name', 'message': 'Name is too short'},
            {'oops': true},
          ],
        },
      }),
    );
    expect(e.code, 'VALIDATION_FAILED');
    expect(e.status, 400);
    expect(e.message, 'Some fields are missing or invalid.');
    expect(e.fieldErrors.single.field, 'name');
    expect(e.isNetwork, isFalse);
  });

  test('no response means a network error', () {
    final e = ApiException.fromDio(
      DioException.connectionError(
        requestOptions: RequestOptions(path: '/x'),
        reason: 'refused',
      ),
    );
    expect(e.isNetwork, isTrue);
  });

  test('unexpected body shape becomes UNKNOWN with the status', () {
    final e = ApiException.fromDio(_withBody(502, '<html>bad gateway</html>'));
    expect(e.code, ApiException.unknownError);
    expect(e.status, 502);
    expect(e.message, isEmpty);
  });

  test('401 is unauthenticated', () {
    final e = ApiException.fromDio(
      _withBody(401, {
        'error': {'code': 'UNAUTHENTICATED', 'message': 'Sign in'},
      }),
    );
    expect(e.isUnauthenticated, isTrue);
  });
}
