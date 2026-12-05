// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_home_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberHomeState {

 ViewStatus get status; Client? get client; AppUser? get trainer; List<AppUser> get trainers; List<TrainingSession> get sessions; List<BodyMetric> get metrics; String? get error;
/// Create a copy of MemberHomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberHomeStateCopyWith<MemberHomeState> get copyWith => _$MemberHomeStateCopyWithImpl<MemberHomeState>(this as MemberHomeState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemberHomeState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberHomeState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.client, _this.client) || other.client == _this.client)&&(identical(other.trainer, _this.trainer) || other.trainer == _this.trainer)&&const DeepCollectionEquality().equals(other.trainers, _this.trainers)&&const DeepCollectionEquality().equals(other.sessions, _this.sessions)&&const DeepCollectionEquality().equals(other.metrics, _this.metrics)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as MemberHomeState;
  return Object.hash(runtimeType,_this.status,_this.client,_this.trainer,const DeepCollectionEquality().hash(_this.trainers),const DeepCollectionEquality().hash(_this.sessions),const DeepCollectionEquality().hash(_this.metrics),_this.error);
}

@override
String toString() {
  final _this = this as MemberHomeState;
  return 'MemberHomeState(status: ${_this.status}, client: ${_this.client}, trainer: ${_this.trainer}, trainers: ${_this.trainers}, sessions: ${_this.sessions}, metrics: ${_this.metrics}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $MemberHomeStateCopyWith<$Res>  {
  factory $MemberHomeStateCopyWith(MemberHomeState value, $Res Function(MemberHomeState) _then) = _$MemberHomeStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, Client? client, AppUser? trainer, List<AppUser> trainers, List<TrainingSession> sessions, List<BodyMetric> metrics, String? error
});




}
/// @nodoc
class _$MemberHomeStateCopyWithImpl<$Res>
    implements $MemberHomeStateCopyWith<$Res> {
  _$MemberHomeStateCopyWithImpl(this._self, this._then);

  final MemberHomeState _self;
  final $Res Function(MemberHomeState) _then;

/// Create a copy of MemberHomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? client = freezed,Object? trainer = freezed,Object? trainers = null,Object? sessions = null,Object? metrics = null,Object? error = freezed,}) {
  return _then(MemberHomeState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,client: freezed == client ? _self.client : client // ignore: cast_nullable_to_non_nullable
as Client?,trainer: freezed == trainer ? _self.trainer : trainer // ignore: cast_nullable_to_non_nullable
as AppUser?,trainers: null == trainers ? _self.trainers : trainers // ignore: cast_nullable_to_non_nullable
as List<AppUser>,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,metrics: null == metrics ? _self.metrics : metrics // ignore: cast_nullable_to_non_nullable
as List<BodyMetric>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberHomeState].
extension MemberHomeStatePatterns on MemberHomeState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberHomeState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberHomeState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberHomeState value)  $default,){
final _that = this;
switch (_that) {
case _MemberHomeState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberHomeState value)?  $default,){
final _that = this;
switch (_that) {
case _MemberHomeState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  Client? client,  AppUser? trainer,  List<AppUser> trainers,  List<TrainingSession> sessions,  List<BodyMetric> metrics,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberHomeState() when $default != null:
return $default(_that.status,_that.client,_that.trainer,_that.trainers,_that.sessions,_that.metrics,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  Client? client,  AppUser? trainer,  List<AppUser> trainers,  List<TrainingSession> sessions,  List<BodyMetric> metrics,  String? error)  $default,) {final _that = this;
switch (_that) {
case _MemberHomeState():
return $default(_that.status,_that.client,_that.trainer,_that.trainers,_that.sessions,_that.metrics,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  Client? client,  AppUser? trainer,  List<AppUser> trainers,  List<TrainingSession> sessions,  List<BodyMetric> metrics,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _MemberHomeState() when $default != null:
return $default(_that.status,_that.client,_that.trainer,_that.trainers,_that.sessions,_that.metrics,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _MemberHomeState extends MemberHomeState {
  const _MemberHomeState({this.status = ViewStatus.initial, this.client, this.trainer,  List<AppUser> trainers = const <AppUser>[],  List<TrainingSession> sessions = const <TrainingSession>[],  List<BodyMetric> metrics = const <BodyMetric>[], this.error}): _trainers = trainers,_sessions = sessions,_metrics = metrics,super._();
  

@override@JsonKey() final  ViewStatus status;
@override final  Client? client;
@override final  AppUser? trainer;
 final  List<AppUser> _trainers;
@override@JsonKey() List<AppUser> get trainers {
  if (_trainers is EqualUnmodifiableListView) return _trainers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_trainers);
}

 final  List<TrainingSession> _sessions;
@override@JsonKey() List<TrainingSession> get sessions {
  if (_sessions is EqualUnmodifiableListView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sessions);
}

 final  List<BodyMetric> _metrics;
@override@JsonKey() List<BodyMetric> get metrics {
  if (_metrics is EqualUnmodifiableListView) return _metrics;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_metrics);
}

@override final  String? error;

/// Create a copy of MemberHomeState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberHomeStateCopyWith<_MemberHomeState> get copyWith => __$MemberHomeStateCopyWithImpl<_MemberHomeState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberHomeState&&(identical(other.status, status) || other.status == status)&&(identical(other.client, client) || other.client == client)&&(identical(other.trainer, trainer) || other.trainer == trainer)&&const DeepCollectionEquality().equals(other.trainers, _trainers)&&const DeepCollectionEquality().equals(other.sessions, _sessions)&&const DeepCollectionEquality().equals(other.metrics, _metrics)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,client,trainer,const DeepCollectionEquality().hash(_trainers),const DeepCollectionEquality().hash(_sessions),const DeepCollectionEquality().hash(_metrics),error);
}

@override
String toString() {
    return 'MemberHomeState(status: $status, client: $client, trainer: $trainer, trainers: $trainers, sessions: $sessions, metrics: $metrics, error: $error)';
}


}

/// @nodoc
abstract mixin class _$MemberHomeStateCopyWith<$Res> implements $MemberHomeStateCopyWith<$Res> {
  factory _$MemberHomeStateCopyWith(_MemberHomeState value, $Res Function(_MemberHomeState) _then) = __$MemberHomeStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, Client? client, AppUser? trainer, List<AppUser> trainers, List<TrainingSession> sessions, List<BodyMetric> metrics, String? error
});




}
/// @nodoc
class __$MemberHomeStateCopyWithImpl<$Res>
    implements _$MemberHomeStateCopyWith<$Res> {
  __$MemberHomeStateCopyWithImpl(this._self, this._then);

  final _MemberHomeState _self;
  final $Res Function(_MemberHomeState) _then;

/// Create a copy of MemberHomeState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? client = freezed,Object? trainer = freezed,Object? trainers = null,Object? sessions = null,Object? metrics = null,Object? error = freezed,}) {
  return _then(_MemberHomeState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,client: freezed == client ? _self.client : client // ignore: cast_nullable_to_non_nullable
as Client?,trainer: freezed == trainer ? _self.trainer : trainer // ignore: cast_nullable_to_non_nullable
as AppUser?,trainers: null == trainers ? _self._trainers : trainers // ignore: cast_nullable_to_non_nullable
as List<AppUser>,sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,metrics: null == metrics ? _self._metrics : metrics // ignore: cast_nullable_to_non_nullable
as List<BodyMetric>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
