import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindaam/core/router/app_router.dart';
import 'package:mindaam/features/profile/domain/me.dart';

Me _me({
  Gender? gender = Gender.male,
  bool needsConsent = false,
  bool profileComplete = true,
}) => Me(
  id: 'u1',
  status: 'ACTIVE',
  gender: gender,
  needsConsent: needsConsent,
  profileComplete: profileComplete,
);

void main() {
  group('redirectFor', () {
    test('loading or failed start goes to splash', () {
      expect(redirectFor(const AsyncLoading(), Routes.home), Routes.splash);
      expect(redirectFor(const AsyncLoading(), Routes.splash), isNull);
      expect(
        redirectFor(const AsyncError<Me?>('x', StackTrace.empty), Routes.login),
        Routes.splash,
      );
    });

    test('signed out may only see login and OTP', () {
      const out = AsyncData<Me?>(null);
      expect(redirectFor(out, Routes.splash), Routes.login);
      expect(redirectFor(out, Routes.home), Routes.login);
      expect(redirectFor(out, Routes.login), isNull);
      expect(redirectFor(out, Routes.otp), isNull);
    });

    test('onboarding steps run in order: gender, consent, profile', () {
      expect(
        redirectFor(
          AsyncData(
            _me(gender: null, needsConsent: true, profileComplete: false),
          ),
          Routes.home,
        ),
        Routes.gender,
      );
      expect(
        redirectFor(
          AsyncData(_me(needsConsent: true, profileComplete: false)),
          Routes.gender,
        ),
        Routes.consent,
      );
      expect(
        redirectFor(AsyncData(_me(profileComplete: false)), Routes.consent),
        Routes.profile,
      );
      expect(
        redirectFor(AsyncData(_me(profileComplete: false)), Routes.profile),
        isNull,
      );
    });

    test('a complete user lands on home and can open settings', () {
      final done = AsyncData<Me?>(_me());
      expect(redirectFor(done, Routes.splash), Routes.home);
      expect(redirectFor(done, Routes.otp), Routes.home);
      expect(redirectFor(done, Routes.profile), Routes.home);
      expect(redirectFor(done, Routes.home), isNull);
      expect(redirectFor(done, Routes.settings), isNull);
    });
  });
}
