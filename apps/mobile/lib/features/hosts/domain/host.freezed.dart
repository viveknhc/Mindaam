// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'host.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Host {

 String get id; String get name; int get audioCoinsPerMinute; int get videoCoinsPerMinute; int? get age; List<String> get languages; String? get bio; List<String> get photoUrls;/// Average out of 5, or null before her first rating.
 double? get rating; int get ratingCount; bool get online;/// In a call right now.
 bool get busy;
/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostCopyWith<Host> get copyWith => _$HostCopyWithImpl<Host>(this as Host, _$identity);

  /// Serializes this Host to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Host&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.audioCoinsPerMinute, audioCoinsPerMinute) || other.audioCoinsPerMinute == audioCoinsPerMinute)&&(identical(other.videoCoinsPerMinute, videoCoinsPerMinute) || other.videoCoinsPerMinute == videoCoinsPerMinute)&&(identical(other.age, age) || other.age == age)&&const DeepCollectionEquality().equals(other.languages, languages)&&(identical(other.bio, bio) || other.bio == bio)&&const DeepCollectionEquality().equals(other.photoUrls, photoUrls)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount)&&(identical(other.online, online) || other.online == online)&&(identical(other.busy, busy) || other.busy == busy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,audioCoinsPerMinute,videoCoinsPerMinute,age,const DeepCollectionEquality().hash(languages),bio,const DeepCollectionEquality().hash(photoUrls),rating,ratingCount,online,busy);

@override
String toString() {
  return 'Host(id: $id, name: $name, audioCoinsPerMinute: $audioCoinsPerMinute, videoCoinsPerMinute: $videoCoinsPerMinute, age: $age, languages: $languages, bio: $bio, photoUrls: $photoUrls, rating: $rating, ratingCount: $ratingCount, online: $online, busy: $busy)';
}


}

/// @nodoc
abstract mixin class $HostCopyWith<$Res>  {
  factory $HostCopyWith(Host value, $Res Function(Host) _then) = _$HostCopyWithImpl;
@useResult
$Res call({
 String id, String name, int audioCoinsPerMinute, int videoCoinsPerMinute, int? age, List<String> languages, String? bio, List<String> photoUrls, double? rating, int ratingCount, bool online, bool busy
});




}
/// @nodoc
class _$HostCopyWithImpl<$Res>
    implements $HostCopyWith<$Res> {
  _$HostCopyWithImpl(this._self, this._then);

  final Host _self;
  final $Res Function(Host) _then;

/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? audioCoinsPerMinute = null,Object? videoCoinsPerMinute = null,Object? age = freezed,Object? languages = null,Object? bio = freezed,Object? photoUrls = null,Object? rating = freezed,Object? ratingCount = null,Object? online = null,Object? busy = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,audioCoinsPerMinute: null == audioCoinsPerMinute ? _self.audioCoinsPerMinute : audioCoinsPerMinute // ignore: cast_nullable_to_non_nullable
as int,videoCoinsPerMinute: null == videoCoinsPerMinute ? _self.videoCoinsPerMinute : videoCoinsPerMinute // ignore: cast_nullable_to_non_nullable
as int,age: freezed == age ? _self.age : age // ignore: cast_nullable_to_non_nullable
as int?,languages: null == languages ? _self.languages : languages // ignore: cast_nullable_to_non_nullable
as List<String>,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,photoUrls: null == photoUrls ? _self.photoUrls : photoUrls // ignore: cast_nullable_to_non_nullable
as List<String>,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as double?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Host].
extension HostPatterns on Host {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Host value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Host() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Host value)  $default,){
final _that = this;
switch (_that) {
case _Host():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Host value)?  $default,){
final _that = this;
switch (_that) {
case _Host() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int audioCoinsPerMinute,  int videoCoinsPerMinute,  int? age,  List<String> languages,  String? bio,  List<String> photoUrls,  double? rating,  int ratingCount,  bool online,  bool busy)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Host() when $default != null:
return $default(_that.id,_that.name,_that.audioCoinsPerMinute,_that.videoCoinsPerMinute,_that.age,_that.languages,_that.bio,_that.photoUrls,_that.rating,_that.ratingCount,_that.online,_that.busy);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int audioCoinsPerMinute,  int videoCoinsPerMinute,  int? age,  List<String> languages,  String? bio,  List<String> photoUrls,  double? rating,  int ratingCount,  bool online,  bool busy)  $default,) {final _that = this;
switch (_that) {
case _Host():
return $default(_that.id,_that.name,_that.audioCoinsPerMinute,_that.videoCoinsPerMinute,_that.age,_that.languages,_that.bio,_that.photoUrls,_that.rating,_that.ratingCount,_that.online,_that.busy);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int audioCoinsPerMinute,  int videoCoinsPerMinute,  int? age,  List<String> languages,  String? bio,  List<String> photoUrls,  double? rating,  int ratingCount,  bool online,  bool busy)?  $default,) {final _that = this;
switch (_that) {
case _Host() when $default != null:
return $default(_that.id,_that.name,_that.audioCoinsPerMinute,_that.videoCoinsPerMinute,_that.age,_that.languages,_that.bio,_that.photoUrls,_that.rating,_that.ratingCount,_that.online,_that.busy);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Host implements Host {
  const _Host({required this.id, required this.name, required this.audioCoinsPerMinute, required this.videoCoinsPerMinute, this.age, final  List<String> languages = const <String>[], this.bio, final  List<String> photoUrls = const <String>[], this.rating, this.ratingCount = 0, this.online = false, this.busy = false}): _languages = languages,_photoUrls = photoUrls;
  factory _Host.fromJson(Map<String, dynamic> json) => _$HostFromJson(json);

@override final  String id;
@override final  String name;
@override final  int audioCoinsPerMinute;
@override final  int videoCoinsPerMinute;
@override final  int? age;
 final  List<String> _languages;
@override@JsonKey() List<String> get languages {
  if (_languages is EqualUnmodifiableListView) return _languages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_languages);
}

@override final  String? bio;
 final  List<String> _photoUrls;
@override@JsonKey() List<String> get photoUrls {
  if (_photoUrls is EqualUnmodifiableListView) return _photoUrls;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_photoUrls);
}

/// Average out of 5, or null before her first rating.
@override final  double? rating;
@override@JsonKey() final  int ratingCount;
@override@JsonKey() final  bool online;
/// In a call right now.
@override@JsonKey() final  bool busy;

/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HostCopyWith<_Host> get copyWith => __$HostCopyWithImpl<_Host>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HostToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Host&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.audioCoinsPerMinute, audioCoinsPerMinute) || other.audioCoinsPerMinute == audioCoinsPerMinute)&&(identical(other.videoCoinsPerMinute, videoCoinsPerMinute) || other.videoCoinsPerMinute == videoCoinsPerMinute)&&(identical(other.age, age) || other.age == age)&&const DeepCollectionEquality().equals(other._languages, _languages)&&(identical(other.bio, bio) || other.bio == bio)&&const DeepCollectionEquality().equals(other._photoUrls, _photoUrls)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount)&&(identical(other.online, online) || other.online == online)&&(identical(other.busy, busy) || other.busy == busy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,audioCoinsPerMinute,videoCoinsPerMinute,age,const DeepCollectionEquality().hash(_languages),bio,const DeepCollectionEquality().hash(_photoUrls),rating,ratingCount,online,busy);

@override
String toString() {
  return 'Host(id: $id, name: $name, audioCoinsPerMinute: $audioCoinsPerMinute, videoCoinsPerMinute: $videoCoinsPerMinute, age: $age, languages: $languages, bio: $bio, photoUrls: $photoUrls, rating: $rating, ratingCount: $ratingCount, online: $online, busy: $busy)';
}


}

/// @nodoc
abstract mixin class _$HostCopyWith<$Res> implements $HostCopyWith<$Res> {
  factory _$HostCopyWith(_Host value, $Res Function(_Host) _then) = __$HostCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int audioCoinsPerMinute, int videoCoinsPerMinute, int? age, List<String> languages, String? bio, List<String> photoUrls, double? rating, int ratingCount, bool online, bool busy
});




}
/// @nodoc
class __$HostCopyWithImpl<$Res>
    implements _$HostCopyWith<$Res> {
  __$HostCopyWithImpl(this._self, this._then);

  final _Host _self;
  final $Res Function(_Host) _then;

/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? audioCoinsPerMinute = null,Object? videoCoinsPerMinute = null,Object? age = freezed,Object? languages = null,Object? bio = freezed,Object? photoUrls = null,Object? rating = freezed,Object? ratingCount = null,Object? online = null,Object? busy = null,}) {
  return _then(_Host(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,audioCoinsPerMinute: null == audioCoinsPerMinute ? _self.audioCoinsPerMinute : audioCoinsPerMinute // ignore: cast_nullable_to_non_nullable
as int,videoCoinsPerMinute: null == videoCoinsPerMinute ? _self.videoCoinsPerMinute : videoCoinsPerMinute // ignore: cast_nullable_to_non_nullable
as int,age: freezed == age ? _self.age : age // ignore: cast_nullable_to_non_nullable
as int?,languages: null == languages ? _self._languages : languages // ignore: cast_nullable_to_non_nullable
as List<String>,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,photoUrls: null == photoUrls ? _self._photoUrls : photoUrls // ignore: cast_nullable_to_non_nullable
as List<String>,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as double?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$HostPage {

 List<Host> get items;/// Pass back as `cursor` for the next page; null on the last page.
 int? get nextCursor;
/// Create a copy of HostPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostPageCopyWith<HostPage> get copyWith => _$HostPageCopyWithImpl<HostPage>(this as HostPage, _$identity);

  /// Serializes this HostPage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HostPage&&const DeepCollectionEquality().equals(other.items, items)&&(identical(other.nextCursor, nextCursor) || other.nextCursor == nextCursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(items),nextCursor);

@override
String toString() {
  return 'HostPage(items: $items, nextCursor: $nextCursor)';
}


}

/// @nodoc
abstract mixin class $HostPageCopyWith<$Res>  {
  factory $HostPageCopyWith(HostPage value, $Res Function(HostPage) _then) = _$HostPageCopyWithImpl;
@useResult
$Res call({
 List<Host> items, int? nextCursor
});




}
/// @nodoc
class _$HostPageCopyWithImpl<$Res>
    implements $HostPageCopyWith<$Res> {
  _$HostPageCopyWithImpl(this._self, this._then);

  final HostPage _self;
  final $Res Function(HostPage) _then;

/// Create a copy of HostPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? nextCursor = freezed,}) {
  return _then(_self.copyWith(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<Host>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [HostPage].
extension HostPagePatterns on HostPage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HostPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HostPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HostPage value)  $default,){
final _that = this;
switch (_that) {
case _HostPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HostPage value)?  $default,){
final _that = this;
switch (_that) {
case _HostPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Host> items,  int? nextCursor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HostPage() when $default != null:
return $default(_that.items,_that.nextCursor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Host> items,  int? nextCursor)  $default,) {final _that = this;
switch (_that) {
case _HostPage():
return $default(_that.items,_that.nextCursor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Host> items,  int? nextCursor)?  $default,) {final _that = this;
switch (_that) {
case _HostPage() when $default != null:
return $default(_that.items,_that.nextCursor);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HostPage implements HostPage {
  const _HostPage({required final  List<Host> items, this.nextCursor}): _items = items;
  factory _HostPage.fromJson(Map<String, dynamic> json) => _$HostPageFromJson(json);

 final  List<Host> _items;
@override List<Host> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// Pass back as `cursor` for the next page; null on the last page.
@override final  int? nextCursor;

/// Create a copy of HostPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HostPageCopyWith<_HostPage> get copyWith => __$HostPageCopyWithImpl<_HostPage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HostPageToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HostPage&&const DeepCollectionEquality().equals(other._items, _items)&&(identical(other.nextCursor, nextCursor) || other.nextCursor == nextCursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),nextCursor);

@override
String toString() {
  return 'HostPage(items: $items, nextCursor: $nextCursor)';
}


}

/// @nodoc
abstract mixin class _$HostPageCopyWith<$Res> implements $HostPageCopyWith<$Res> {
  factory _$HostPageCopyWith(_HostPage value, $Res Function(_HostPage) _then) = __$HostPageCopyWithImpl;
@override @useResult
$Res call({
 List<Host> items, int? nextCursor
});




}
/// @nodoc
class __$HostPageCopyWithImpl<$Res>
    implements _$HostPageCopyWith<$Res> {
  __$HostPageCopyWithImpl(this._self, this._then);

  final _HostPage _self;
  final $Res Function(_HostPage) _then;

/// Create a copy of HostPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? nextCursor = freezed,}) {
  return _then(_HostPage(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<Host>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
