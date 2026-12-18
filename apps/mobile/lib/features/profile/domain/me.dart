import 'package:freezed_annotation/freezed_annotation.dart';

part 'me.freezed.dart';
part 'me.g.dart';

enum Gender {
  @JsonValue('MALE')
  male,
  @JsonValue('FEMALE')
  female,
}

enum VerificationStatus {
  @JsonValue('NOT_SUBMITTED')
  notSubmitted,
  @JsonValue('PENDING')
  pending,
  @JsonValue('APPROVED')
  approved,
  @JsonValue('REJECTED')
  rejected,
}

/// Language codes the API accepts (services/api/src/users/users.dto.ts).
const supportedLanguages = ['en', 'ml', 'ta', 'te', 'kn', 'hi'];

/// The signed-in user, as returned by `GET /me`.
@freezed
abstract class Me with _$Me {
  const factory Me({
    required String id,
    required String status,
    required bool profileComplete,
    required bool needsConsent,
    String? phone,
    String? email,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    Gender? gender,
    String? name,

    /// `YYYY-MM-DD`.
    String? dateOfBirth,
    String? bio,
    @Default(<String>[]) List<String> languages,
    @Default(<String>[]) List<String> photoUrls,
    @Default(0) int coinBalance,
    @Default(0) int earningsPaise,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    VerificationStatus? verificationStatus,
  }) = _Me;

  factory Me.fromJson(Map<String, dynamic> json) => _$MeFromJson(json);
}

/// The onboarding screen this user still has to complete, or null when done.
enum OnboardingStep { gender, consent, profile }

extension MeOnboarding on Me {
  OnboardingStep? get nextOnboardingStep {
    if (gender == null) return OnboardingStep.gender;
    if (needsConsent) return OnboardingStep.consent;
    if (!profileComplete) return OnboardingStep.profile;
    return null;
  }
}
