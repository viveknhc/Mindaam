import 'package:freezed_annotation/freezed_annotation.dart';

part 'host.freezed.dart';
part 'host.g.dart';

/// A host as men see her in the list and on her profile
/// (`HostCard` in services/api/src/presence/hosts-list.service.ts).
@freezed
abstract class Host with _$Host {
  const factory Host({
    required String id,
    required String name,
    required int audioCoinsPerMinute,
    required int videoCoinsPerMinute,
    int? age,
    @Default(<String>[]) List<String> languages,
    String? bio,
    @Default(<String>[]) List<String> photoUrls,

    /// Average out of 5, or null before her first rating.
    double? rating,
    @Default(0) int ratingCount,
    @Default(false) bool online,

    /// In a call right now.
    @Default(false) bool busy,
  }) = _Host;

  factory Host.fromJson(Map<String, dynamic> json) => _$HostFromJson(json);
}

extension HostAvailability on Host {
  /// Online and not already in a call.
  bool get canBeCalled => online && !busy;
}

/// One page of `GET /hosts/online`.
@freezed
abstract class HostPage with _$HostPage {
  const factory HostPage({
    required List<Host> items,

    /// Pass back as `cursor` for the next page; null on the last page.
    int? nextCursor,
  }) = _HostPage;

  factory HostPage.fromJson(Map<String, dynamic> json) =>
      _$HostPageFromJson(json);
}
