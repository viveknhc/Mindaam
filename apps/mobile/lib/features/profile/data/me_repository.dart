import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/features/profile/domain/me.dart';

class Terms {
  const Terms({required this.version, required this.url});
  final String version;
  final String url;
}

/// Calls the `/me` endpoints for the signed-in user.
class MeRepository {
  MeRepository(this._dio);
  final Dio _dio;

  Future<Me> _me(Future<Response<Map<String, dynamic>>> call) =>
      guardApi(() async => Me.fromJson((await call).data!));

  Future<Me> fetch() => _me(_dio.get('/me'));

  Future<Terms> terms() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/me/terms');
    return Terms(
      version: res.data!['version'] as String,
      url: res.data!['url'] as String,
    );
  });

  /// Gender can be set once; the API rejects a change with GENDER_LOCKED.
  Future<Me> setGender(Gender gender) => _me(
    _dio.post(
      '/me/gender',
      data: {'gender': gender == Gender.male ? 'MALE' : 'FEMALE'},
    ),
  );

  Future<Me> acceptTerms(String termsVersion) => _me(
    _dio.post(
      '/me/consent',
      data: {'ageConfirmed': true, 'termsVersion': termsVersion},
    ),
  );

  Future<Me> updateProfile({
    String? name,
    DateTime? dateOfBirth,
    List<String>? languages,
  }) => _me(
    _dio.patch(
      '/me/profile',
      data: {
        'name': ?name,
        if (dateOfBirth != null) 'dateOfBirth': formatDate(dateOfBirth),
        'languages': ?languages,
      },
    ),
  );

  Future<void> deleteAccount() => guardApi(() => _dio.delete<void>('/me'));
}

/// `YYYY-MM-DD`, the format the API uses for dates of birth.
String formatDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

final meRepositoryProvider = Provider<MeRepository>(
  (ref) => MeRepository(ref.watch(dioProvider)),
);
