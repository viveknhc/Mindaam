// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'me.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Me {

 String get id; String get status; bool get profileComplete; bool get needsConsent; String? get phone; String? get email;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Gender? get gender; String? get name;/// `YYYY-MM-DD`.
 String? get dateOfBirth; String? get bio; List<String> get languages; List<String> get photoUrls; int get coinBalance; int get earningsPaise;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) VerificationStatus? get verificationStatus;
/// Create a copy of Me
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MeCopyWith<Me> get copyWith => _$MeCopyWithImpl<Me>(this as Me, _$identity);

  /// Serializes this Me to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Me&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&(identical(other.profileComplete, profileComplete) || other.profileComplete == profileComplete)&&(identical(other.needsConsent, needsConsent) || other.needsConsent == needsConsent)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.email, email) || other.email == email)&&(identical(other.gender, gender) || other.gender == gender)&&(identical(other.name, name) || other.name == name)&&(identical(other.dateOfBirth, dateOfBirth) || other.dateOfBirth == dateOfBirth)&&(identical(other.bio, bio) || other.bio == bio)&&const DeepCollectionEquality().equals(other.languages, languages)&&const DeepCollectionEquality().equals(other.photoUrls, photoUrls)&&(identical(other.coinBalance, coinBalance) || other.coinBalance == coinBalance)&&(identical(other.earningsPaise, earningsPaise) || other.earningsPaise == earningsPaise)&&(identical(other.verificationStatus, verificationStatus) || other.verificationStatus == verificationStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,status,profileComplete,needsConsent,phone,email,gender,name,dateOfBirth,bio,const DeepCollectionEquality().hash(languages),const DeepCollectionEquality().hash(photoUrls),coinBalance,earningsPaise,verificationStatus);

@override
String toString() {
  return 'Me(id: $id, status: $status, profileComplete: $profileComplete, needsConsent: $needsConsent, phone: $phone, email: $email, gender: $gender, name: $name, dateOfBirth: $dateOfBirth, bio: $bio, languages: $languages, photoUrls: $photoUrls, coinBalance: $coinBalance, earningsPaise: $earningsPaise, verificationStatus: $verificationStatus)';
}


}

/// @nodoc
abstract mixin class $MeCopyWith<$Res>  {
  factory $MeCopyWith(Me value, $Res Function(Me) _then) = _$MeCopyWithImpl;
@useResult
$Res call({
 String id, String status, bool profileComplete, bool needsConsent, String? phone, String? email,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Gender? gender, String? name, String? dateOfBirth, String? bio, List<String> languages, List<String> photoUrls, int coinBalance, int earningsPaise,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) VerificationStatus? verificationStatus
});




}
/// @nodoc
class _$MeCopyWithImpl<$Res>
    implements $MeCopyWith<$Res> {
  _$MeCopyWithImpl(this._self, this._then);

  final Me _self;
  final $Res Function(Me) _then;

/// Create a copy of Me
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? status = null,Object? profileComplete = null,Object? needsConsent = null,Object? phone = freezed,Object? email = freezed,Object? gender = freezed,Object? name = freezed,Object? dateOfBirth = freezed,Object? bio = freezed,Object? languages = null,Object? photoUrls = null,Object? coinBalance = null,Object? earningsPaise = null,Object? verificationStatus = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,profileComplete: null == profileComplete ? _self.profileComplete : profileComplete // ignore: cast_nullable_to_non_nullable
as bool,needsConsent: null == needsConsent ? _self.needsConsent : needsConsent // ignore: cast_nullable_to_non_nullable
as bool,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,gender: freezed == gender ? _self.gender : gender // ignore: cast_nullable_to_non_nullable
as Gender?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,dateOfBirth: freezed == dateOfBirth ? _self.dateOfBirth : dateOfBirth // ignore: cast_nullable_to_non_nullable
as String?,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,languages: null == languages ? _self.languages : languages // ignore: cast_nullable_to_non_nullable
as List<String>,photoUrls: null == photoUrls ? _self.photoUrls : photoUrls // ignore: cast_nullable_to_non_nullable
as List<String>,coinBalance: null == coinBalance ? _self.coinBalance : coinBalance // ignore: cast_nullable_to_non_nullable
as int,earningsPaise: null == earningsPaise ? _self.earningsPaise : earningsPaise // ignore: cast_nullable_to_non_nullable
as int,verificationStatus: freezed == verificationStatus ? _self.verificationStatus : verificationStatus // ignore: cast_nullable_to_non_nullable
as VerificationStatus?,
  ));
}

}


/// Adds pattern-matching-related methods to [Me].
extension MePatterns on Me {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Me value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Me() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Me value)  $default,){
final _that = this;
switch (_that) {
case _Me():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Me value)?  $default,){
final _that = this;
switch (_that) {
case _Me() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String status,  bool profileComplete,  bool needsConsent,  String? phone,  String? email, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Gender? gender,  String? name,  String? dateOfBirth,  String? bio,  List<String> languages,  List<String> photoUrls,  int coinBalance,  int earningsPaise, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  VerificationStatus? verificationStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Me() when $default != null:
return $default(_that.id,_that.status,_that.profileComplete,_that.needsConsent,_that.phone,_that.email,_that.gender,_that.name,_that.dateOfBirth,_that.bio,_that.languages,_that.photoUrls,_that.coinBalance,_that.earningsPaise,_that.verificationStatus);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String status,  bool profileComplete,  bool needsConsent,  String? phone,  String? email, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Gender? gender,  String? name,  String? dateOfBirth,  String? bio,  List<String> languages,  List<String> photoUrls,  int coinBalance,  int earningsPaise, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  VerificationStatus? verificationStatus)  $default,) {final _that = this;
switch (_that) {
case _Me():
return $default(_that.id,_that.status,_that.profileComplete,_that.needsConsent,_that.phone,_that.email,_that.gender,_that.name,_that.dateOfBirth,_that.bio,_that.languages,_that.photoUrls,_that.coinBalance,_that.earningsPaise,_that.verificationStatus);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String status,  bool profileComplete,  bool needsConsent,  String? phone,  String? email, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Gender? gender,  String? name,  String? dateOfBirth,  String? bio,  List<String> languages,  List<String> photoUrls,  int coinBalance,  int earningsPaise, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  VerificationStatus? verificationStatus)?  $default,) {final _that = this;
switch (_that) {
case _Me() when $default != null:
return $default(_that.id,_that.status,_that.profileComplete,_that.needsConsent,_that.phone,_that.email,_that.gender,_that.name,_that.dateOfBirth,_that.bio,_that.languages,_that.photoUrls,_that.coinBalance,_that.earningsPaise,_that.verificationStatus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Me implements Me {
  const _Me({required this.id, required this.status, required this.profileComplete, required this.needsConsent, this.phone, this.email, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.gender, this.name, this.dateOfBirth, this.bio, final  List<String> languages = const <String>[], final  List<String> photoUrls = const <String>[], this.coinBalance = 0, this.earningsPaise = 0, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.verificationStatus}): _languages = languages,_photoUrls = photoUrls;
  factory _Me.fromJson(Map<String, dynamic> json) => _$MeFromJson(json);

@override final  String id;
@override final  String status;
@override final  bool profileComplete;
@override final  bool needsConsent;
@override final  String? phone;
@override final  String? email;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  Gender? gender;
@override final  String? name;
/// `YYYY-MM-DD`.
@override final  String? dateOfBirth;
@override final  String? bio;
 final  List<String> _languages;
@override@JsonKey() List<String> get languages {
  if (_languages is EqualUnmodifiableListView) return _languages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_languages);
}

 final  List<String> _photoUrls;
@override@JsonKey() List<String> get photoUrls {
  if (_photoUrls is EqualUnmodifiableListView) return _photoUrls;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_photoUrls);
}

@override@JsonKey() final  int coinBalance;
@override@JsonKey() final  int earningsPaise;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  VerificationStatus? verificationStatus;

/// Create a copy of Me
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MeCopyWith<_Me> get copyWith => __$MeCopyWithImpl<_Me>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Me&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&(identical(other.profileComplete, profileComplete) || other.profileComplete == profileComplete)&&(identical(other.needsConsent, needsConsent) || other.needsConsent == needsConsent)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.email, email) || other.email == email)&&(identical(other.gender, gender) || other.gender == gender)&&(identical(other.name, name) || other.name == name)&&(identical(other.dateOfBirth, dateOfBirth) || other.dateOfBirth == dateOfBirth)&&(identical(other.bio, bio) || other.bio == bio)&&const DeepCollectionEquality().equals(other._languages, _languages)&&const DeepCollectionEquality().equals(other._photoUrls, _photoUrls)&&(identical(other.coinBalance, coinBalance) || other.coinBalance == coinBalance)&&(identical(other.earningsPaise, earningsPaise) || other.earningsPaise == earningsPaise)&&(identical(other.verificationStatus, verificationStatus) || other.verificationStatus == verificationStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,status,profileComplete,needsConsent,phone,email,gender,name,dateOfBirth,bio,const DeepCollectionEquality().hash(_languages),const DeepCollectionEquality().hash(_photoUrls),coinBalance,earningsPaise,verificationStatus);

@override
String toString() {
  return 'Me(id: $id, status: $status, profileComplete: $profileComplete, needsConsent: $needsConsent, phone: $phone, email: $email, gender: $gender, name: $name, dateOfBirth: $dateOfBirth, bio: $bio, languages: $languages, photoUrls: $photoUrls, coinBalance: $coinBalance, earningsPaise: $earningsPaise, verificationStatus: $verificationStatus)';
}


}

/// @nodoc
abstract mixin class _$MeCopyWith<$Res> implements $MeCopyWith<$Res> {
  factory _$MeCopyWith(_Me value, $Res Function(_Me) _then) = __$MeCopyWithImpl;
@override @useResult
$Res call({
 String id, String status, bool profileComplete, bool needsConsent, String? phone, String? email,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Gender? gender, String? name, String? dateOfBirth, String? bio, List<String> languages, List<String> photoUrls, int coinBalance, int earningsPaise,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) VerificationStatus? verificationStatus
});




}
/// @nodoc
class __$MeCopyWithImpl<$Res>
    implements _$MeCopyWith<$Res> {
  __$MeCopyWithImpl(this._self, this._then);

  final _Me _self;
  final $Res Function(_Me) _then;

/// Create a copy of Me
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? status = null,Object? profileComplete = null,Object? needsConsent = null,Object? phone = freezed,Object? email = freezed,Object? gender = freezed,Object? name = freezed,Object? dateOfBirth = freezed,Object? bio = freezed,Object? languages = null,Object? photoUrls = null,Object? coinBalance = null,Object? earningsPaise = null,Object? verificationStatus = freezed,}) {
  return _then(_Me(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,profileComplete: null == profileComplete ? _self.profileComplete : profileComplete // ignore: cast_nullable_to_non_nullable
as bool,needsConsent: null == needsConsent ? _self.needsConsent : needsConsent // ignore: cast_nullable_to_non_nullable
as bool,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,gender: freezed == gender ? _self.gender : gender // ignore: cast_nullable_to_non_nullable
as Gender?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,dateOfBirth: freezed == dateOfBirth ? _self.dateOfBirth : dateOfBirth // ignore: cast_nullable_to_non_nullable
as String?,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,languages: null == languages ? _self._languages : languages // ignore: cast_nullable_to_non_nullable
as List<String>,photoUrls: null == photoUrls ? _self._photoUrls : photoUrls // ignore: cast_nullable_to_non_nullable
as List<String>,coinBalance: null == coinBalance ? _self.coinBalance : coinBalance // ignore: cast_nullable_to_non_nullable
as int,earningsPaise: null == earningsPaise ? _self.earningsPaise : earningsPaise // ignore: cast_nullable_to_non_nullable
as int,verificationStatus: freezed == verificationStatus ? _self.verificationStatus : verificationStatus // ignore: cast_nullable_to_non_nullable
as VerificationStatus?,
  ));
}


}

// dart format on
