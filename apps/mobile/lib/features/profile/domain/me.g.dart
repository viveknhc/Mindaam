// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Me _$MeFromJson(Map<String, dynamic> json) => _Me(
  id: json['id'] as String,
  status: json['status'] as String,
  profileComplete: json['profileComplete'] as bool,
  needsConsent: json['needsConsent'] as bool,
  phone: json['phone'] as String?,
  email: json['email'] as String?,
  gender: $enumDecodeNullable(
    _$GenderEnumMap,
    json['gender'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  name: json['name'] as String?,
  dateOfBirth: json['dateOfBirth'] as String?,
  bio: json['bio'] as String?,
  languages:
      (json['languages'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  photoUrls:
      (json['photoUrls'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  coinBalance: (json['coinBalance'] as num?)?.toInt() ?? 0,
  earningsPaise: (json['earningsPaise'] as num?)?.toInt() ?? 0,
  verificationStatus: $enumDecodeNullable(
    _$VerificationStatusEnumMap,
    json['verificationStatus'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
);

Map<String, dynamic> _$MeToJson(_Me instance) => <String, dynamic>{
  'id': instance.id,
  'status': instance.status,
  'profileComplete': instance.profileComplete,
  'needsConsent': instance.needsConsent,
  'phone': instance.phone,
  'email': instance.email,
  'gender': _$GenderEnumMap[instance.gender],
  'name': instance.name,
  'dateOfBirth': instance.dateOfBirth,
  'bio': instance.bio,
  'languages': instance.languages,
  'photoUrls': instance.photoUrls,
  'coinBalance': instance.coinBalance,
  'earningsPaise': instance.earningsPaise,
  'verificationStatus':
      _$VerificationStatusEnumMap[instance.verificationStatus],
};

const _$GenderEnumMap = {Gender.male: 'MALE', Gender.female: 'FEMALE'};

const _$VerificationStatusEnumMap = {
  VerificationStatus.notSubmitted: 'NOT_SUBMITTED',
  VerificationStatus.pending: 'PENDING',
  VerificationStatus.approved: 'APPROVED',
  VerificationStatus.rejected: 'REJECTED',
};
