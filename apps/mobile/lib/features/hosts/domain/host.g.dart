// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'host.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Host _$HostFromJson(Map<String, dynamic> json) => _Host(
  id: json['id'] as String,
  name: json['name'] as String,
  audioCoinsPerMinute: (json['audioCoinsPerMinute'] as num).toInt(),
  videoCoinsPerMinute: (json['videoCoinsPerMinute'] as num).toInt(),
  age: (json['age'] as num?)?.toInt(),
  languages:
      (json['languages'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  bio: json['bio'] as String?,
  photoUrls:
      (json['photoUrls'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  rating: (json['rating'] as num?)?.toDouble(),
  ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
  online: json['online'] as bool? ?? false,
  busy: json['busy'] as bool? ?? false,
);

Map<String, dynamic> _$HostToJson(_Host instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'audioCoinsPerMinute': instance.audioCoinsPerMinute,
  'videoCoinsPerMinute': instance.videoCoinsPerMinute,
  'age': instance.age,
  'languages': instance.languages,
  'bio': instance.bio,
  'photoUrls': instance.photoUrls,
  'rating': instance.rating,
  'ratingCount': instance.ratingCount,
  'online': instance.online,
  'busy': instance.busy,
};

_HostPage _$HostPageFromJson(Map<String, dynamic> json) => _HostPage(
  items: (json['items'] as List<dynamic>)
      .map((e) => Host.fromJson(e as Map<String, dynamic>))
      .toList(),
  nextCursor: (json['nextCursor'] as num?)?.toInt(),
);

Map<String, dynamic> _$HostPageToJson(_HostPage instance) => <String, dynamic>{
  'items': instance.items,
  'nextCursor': instance.nextCursor,
};
