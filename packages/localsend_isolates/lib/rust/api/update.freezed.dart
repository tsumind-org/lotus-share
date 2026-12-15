// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RsUpdateEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RsUpdateEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RsUpdateEvent()';
}


}

/// @nodoc
class $RsUpdateEventCopyWith<$Res>  {
$RsUpdateEventCopyWith(RsUpdateEvent _, $Res Function(RsUpdateEvent) __);
}


/// Adds pattern-matching-related methods to [RsUpdateEvent].
extension RsUpdateEventPatterns on RsUpdateEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( RsUpdateEvent_Progress value)?  progress,TResult Function( RsUpdateEvent_Ready value)?  ready,TResult Function( RsUpdateEvent_Failed value)?  failed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case RsUpdateEvent_Progress() when progress != null:
return progress(_that);case RsUpdateEvent_Ready() when ready != null:
return ready(_that);case RsUpdateEvent_Failed() when failed != null:
return failed(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( RsUpdateEvent_Progress value)  progress,required TResult Function( RsUpdateEvent_Ready value)  ready,required TResult Function( RsUpdateEvent_Failed value)  failed,}){
final _that = this;
switch (_that) {
case RsUpdateEvent_Progress():
return progress(_that);case RsUpdateEvent_Ready():
return ready(_that);case RsUpdateEvent_Failed():
return failed(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( RsUpdateEvent_Progress value)?  progress,TResult? Function( RsUpdateEvent_Ready value)?  ready,TResult? Function( RsUpdateEvent_Failed value)?  failed,}){
final _that = this;
switch (_that) {
case RsUpdateEvent_Progress() when progress != null:
return progress(_that);case RsUpdateEvent_Ready() when ready != null:
return ready(_that);case RsUpdateEvent_Failed() when failed != null:
return failed(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( BigInt received,  BigInt total)?  progress,TResult Function( String path,  String version,  String sha256)?  ready,TResult Function( RsUpdateError reason)?  failed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case RsUpdateEvent_Progress() when progress != null:
return progress(_that.received,_that.total);case RsUpdateEvent_Ready() when ready != null:
return ready(_that.path,_that.version,_that.sha256);case RsUpdateEvent_Failed() when failed != null:
return failed(_that.reason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( BigInt received,  BigInt total)  progress,required TResult Function( String path,  String version,  String sha256)  ready,required TResult Function( RsUpdateError reason)  failed,}) {final _that = this;
switch (_that) {
case RsUpdateEvent_Progress():
return progress(_that.received,_that.total);case RsUpdateEvent_Ready():
return ready(_that.path,_that.version,_that.sha256);case RsUpdateEvent_Failed():
return failed(_that.reason);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( BigInt received,  BigInt total)?  progress,TResult? Function( String path,  String version,  String sha256)?  ready,TResult? Function( RsUpdateError reason)?  failed,}) {final _that = this;
switch (_that) {
case RsUpdateEvent_Progress() when progress != null:
return progress(_that.received,_that.total);case RsUpdateEvent_Ready() when ready != null:
return ready(_that.path,_that.version,_that.sha256);case RsUpdateEvent_Failed() when failed != null:
return failed(_that.reason);case _:
  return null;

}
}

}

/// @nodoc


class RsUpdateEvent_Progress extends RsUpdateEvent {
  const RsUpdateEvent_Progress({required this.received, required this.total}): super._();
  

 final  BigInt received;
 final  BigInt total;

/// Create a copy of RsUpdateEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RsUpdateEvent_ProgressCopyWith<RsUpdateEvent_Progress> get copyWith => _$RsUpdateEvent_ProgressCopyWithImpl<RsUpdateEvent_Progress>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RsUpdateEvent_Progress&&(identical(other.received, received) || other.received == received)&&(identical(other.total, total) || other.total == total));
}


@override
int get hashCode {
    return Object.hash(runtimeType,received,total);
}

@override
String toString() {
    return 'RsUpdateEvent.progress(received: $received, total: $total)';
}


}

/// @nodoc
abstract mixin class $RsUpdateEvent_ProgressCopyWith<$Res> implements $RsUpdateEventCopyWith<$Res> {
  factory $RsUpdateEvent_ProgressCopyWith(RsUpdateEvent_Progress value, $Res Function(RsUpdateEvent_Progress) _then) = _$RsUpdateEvent_ProgressCopyWithImpl;
@useResult
$Res call({
 BigInt received, BigInt total
});




}
/// @nodoc
class _$RsUpdateEvent_ProgressCopyWithImpl<$Res>
    implements $RsUpdateEvent_ProgressCopyWith<$Res> {
  _$RsUpdateEvent_ProgressCopyWithImpl(this._self, this._then);

  final RsUpdateEvent_Progress _self;
  final $Res Function(RsUpdateEvent_Progress) _then;

/// Create a copy of RsUpdateEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? received = null,Object? total = null,}) {
  return _then(RsUpdateEvent_Progress(
received: null == received ? _self.received : received // ignore: cast_nullable_to_non_nullable
as BigInt,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as BigInt,
  ));
}


}

/// @nodoc


class RsUpdateEvent_Ready extends RsUpdateEvent {
  const RsUpdateEvent_Ready({required this.path, required this.version, required this.sha256}): super._();
  

 final  String path;
 final  String version;
/// SHA-256 đã kiểm (hex thường) - Android băm lại trên luồng ghi vào phiên cài đặt (ADR-0004 mục 2.6).
 final  String sha256;

/// Create a copy of RsUpdateEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RsUpdateEvent_ReadyCopyWith<RsUpdateEvent_Ready> get copyWith => _$RsUpdateEvent_ReadyCopyWithImpl<RsUpdateEvent_Ready>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RsUpdateEvent_Ready&&(identical(other.path, path) || other.path == path)&&(identical(other.version, version) || other.version == version)&&(identical(other.sha256, sha256) || other.sha256 == sha256));
}


@override
int get hashCode {
    return Object.hash(runtimeType,path,version,sha256);
}

@override
String toString() {
    return 'RsUpdateEvent.ready(path: $path, version: $version, sha256: $sha256)';
}


}

/// @nodoc
abstract mixin class $RsUpdateEvent_ReadyCopyWith<$Res> implements $RsUpdateEventCopyWith<$Res> {
  factory $RsUpdateEvent_ReadyCopyWith(RsUpdateEvent_Ready value, $Res Function(RsUpdateEvent_Ready) _then) = _$RsUpdateEvent_ReadyCopyWithImpl;
@useResult
$Res call({
 String path, String version, String sha256
});




}
/// @nodoc
class _$RsUpdateEvent_ReadyCopyWithImpl<$Res>
    implements $RsUpdateEvent_ReadyCopyWith<$Res> {
  _$RsUpdateEvent_ReadyCopyWithImpl(this._self, this._then);

  final RsUpdateEvent_Ready _self;
  final $Res Function(RsUpdateEvent_Ready) _then;

/// Create a copy of RsUpdateEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? path = null,Object? version = null,Object? sha256 = null,}) {
  return _then(RsUpdateEvent_Ready(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,sha256: null == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class RsUpdateEvent_Failed extends RsUpdateEvent {
  const RsUpdateEvent_Failed({required this.reason}): super._();
  

 final  RsUpdateError reason;

/// Create a copy of RsUpdateEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RsUpdateEvent_FailedCopyWith<RsUpdateEvent_Failed> get copyWith => _$RsUpdateEvent_FailedCopyWithImpl<RsUpdateEvent_Failed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RsUpdateEvent_Failed&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'RsUpdateEvent.failed(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $RsUpdateEvent_FailedCopyWith<$Res> implements $RsUpdateEventCopyWith<$Res> {
  factory $RsUpdateEvent_FailedCopyWith(RsUpdateEvent_Failed value, $Res Function(RsUpdateEvent_Failed) _then) = _$RsUpdateEvent_FailedCopyWithImpl;
@useResult
$Res call({
 RsUpdateError reason
});




}
/// @nodoc
class _$RsUpdateEvent_FailedCopyWithImpl<$Res>
    implements $RsUpdateEvent_FailedCopyWith<$Res> {
  _$RsUpdateEvent_FailedCopyWithImpl(this._self, this._then);

  final RsUpdateEvent_Failed _self;
  final $Res Function(RsUpdateEvent_Failed) _then;

/// Create a copy of RsUpdateEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(RsUpdateEvent_Failed(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as RsUpdateError,
  ));
}


}

// dart format on
