import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindaam/features/profile/domain/me.dart';

/// Real `GET /me` responses captured from the API.
const _newUser = '''
{"id":"ee3958af","phone":"+919896399301","email":null,"gender":null,"name":null,
"dateOfBirth":null,"languages":[],"bio":null,"photoUrls":[],"status":"ACTIVE",
"profileComplete":false,"needsConsent":true,"coinBalance":0,"earningsPaise":0,
"verificationStatus":null}''';

const _complete = '''
{"id":"ee3958af","phone":"+919896399301","email":null,"gender":"MALE",
"name":"Test User","dateOfBirth":"1995-04-12","languages":["en","ml"],"bio":null,
"photoUrls":[],"status":"ACTIVE","profileComplete":true,"needsConsent":false,
"coinBalance":120,"earningsPaise":0,"verificationStatus":null}''';

Me _parse(String s) => Me.fromJson(jsonDecode(s) as Map<String, dynamic>);

void main() {
  test('parses a brand-new user and starts onboarding at gender', () {
    final me = _parse(_newUser);
    expect(me.gender, isNull);
    expect(me.languages, isEmpty);
    expect(me.nextOnboardingStep, OnboardingStep.gender);
  });

  test('parses a complete caller', () {
    final me = _parse(_complete);
    expect(me.gender, Gender.male);
    expect(me.name, 'Test User');
    expect(me.languages, ['en', 'ml']);
    expect(me.coinBalance, 120);
    expect(me.nextOnboardingStep, isNull);
  });

  test('host verification status and unknown values', () {
    final host = (jsonDecode(_complete) as Map<String, dynamic>)
      ..['gender'] = 'FEMALE'
      ..['verificationStatus'] = 'PENDING';
    expect(Me.fromJson(host).verificationStatus, VerificationStatus.pending);

    host['verificationStatus'] = 'SOMETHING_NEW';
    expect(Me.fromJson(host).verificationStatus, isNull);
  });
}
