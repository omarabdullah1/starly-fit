// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'trainer_schedule_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TrainerScheduleState {

 ViewStatus get status; DateTime get selectedDay; List<DateTime> get days; List<TrainingSession> get sessions; String? get busySessionId; String? get message; String? get error;
/// Create a copy of TrainerScheduleState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TrainerScheduleStateCopyWith<TrainerScheduleState> get copyWith => _$TrainerScheduleStateCopyWithImpl<TrainerScheduleState>(this as TrainerScheduleState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TrainerScheduleState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TrainerScheduleState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.selectedDay, _this.selectedDay) || other.selectedDay == _this.selectedDay)&&const DeepCollectionEquality().equals(other.days, _this.days)&&const DeepCollectionEquality().equals(other.sessions, _this.sessions)&&(identical(other.busySessionId, _this.busySessionId) || other.busySessionId == _this.busySessionId)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as TrainerScheduleState;
  return Object.hash(runtimeType,_this.status,_this.selectedDay,const DeepCollectionEquality().hash(_this.days),const DeepCollectionEquality().hash(_this.sessions),_this.busySessionId,_this.message,_this.error);
}

@override
String toString() {
  final _this = this as TrainerScheduleState;
  return 'TrainerScheduleState(status: ${_this.status}, selectedDay: ${_this.selectedDay}, days: ${_this.days}, sessions: ${_this.sessions}, busySessionId: ${_this.busySessionId}, message: ${_this.message}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $TrainerScheduleStateCopyWith<$Res>  {
  factory $TrainerScheduleStateCopyWith(TrainerScheduleState value, $Res Function(TrainerScheduleState) _then) = _$TrainerScheduleStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, DateTime selectedDay, List<DateTime> days, List<TrainingSession> sessions, String? busySessionId, String? message, String? error
});




}
/// @nodoc
class _$TrainerScheduleStateCopyWithImpl<$Res>
    implements $TrainerScheduleStateCopyWith<$Res> {
  _$TrainerScheduleStateCopyWithImpl(this._self, this._then);

  final TrainerScheduleState _self;
  final $Res Function(TrainerScheduleState) _then;

/// Create a copy of TrainerScheduleState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? selectedDay = null,Object? days = null,Object? sessions = null,Object? busySessionId = freezed,Object? message = freezed,Object? error = freezed,}) {
  return _then(TrainerScheduleState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,selectedDay: null == selectedDay ? _self.selectedDay : selectedDay // ignore: cast_nullable_to_non_nullable
as DateTime,days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as List<DateTime>,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,busySessionId: freezed == busySessionId ? _self.busySessionId : busySessionId // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TrainerScheduleState].
extension TrainerScheduleStatePatterns on TrainerScheduleState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TrainerScheduleState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TrainerScheduleState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TrainerScheduleState value)  $default,){
final _that = this;
switch (_that) {
case _TrainerScheduleState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TrainerScheduleState value)?  $default,){
final _that = this;
switch (_that) {
case _TrainerScheduleState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  DateTime selectedDay,  List<DateTime> days,  List<TrainingSession> sessions,  String? busySessionId,  String? message,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TrainerScheduleState() when $default != null:
return $default(_that.status,_that.selectedDay,_that.days,_that.sessions,_that.busySessionId,_that.message,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  DateTime selectedDay,  List<DateTime> days,  List<TrainingSession> sessions,  String? busySessionId,  String? message,  String? error)  $default,) {final _that = this;
switch (_that) {
case _TrainerScheduleState():
return $default(_that.status,_that.selectedDay,_that.days,_that.sessions,_that.busySessionId,_that.message,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  DateTime selectedDay,  List<DateTime> days,  List<TrainingSession> sessions,  String? busySessionId,  String? message,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _TrainerScheduleState() when $default != null:
return $default(_that.status,_that.selectedDay,_that.days,_that.sessions,_that.busySessionId,_that.message,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _TrainerScheduleState extends TrainerScheduleState {
  const _TrainerScheduleState({this.status = ViewStatus.initial, required this.selectedDay,  List<DateTime> days = const <DateTime>[],  List<TrainingSession> sessions = const <TrainingSession>[], this.busySessionId, this.message, this.error}): _days = days,_sessions = sessions,super._();
  

@override@JsonKey() final  ViewStatus status;
@override final  DateTime selectedDay;
 final  List<DateTime> _days;
@override@JsonKey() List<DateTime> get days {
  if (_days is EqualUnmodifiableListView) return _days;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_days);
}

 final  List<TrainingSession> _sessions;
@override@JsonKey() List<TrainingSession> get sessions {
  if (_sessions is EqualUnmodifiableListView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sessions);
}

@override final  String? busySessionId;
@override final  String? message;
@override final  String? error;

/// Create a copy of TrainerScheduleState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TrainerScheduleStateCopyWith<_TrainerScheduleState> get copyWith => __$TrainerScheduleStateCopyWithImpl<_TrainerScheduleState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TrainerScheduleState&&(identical(other.status, status) || other.status == status)&&(identical(other.selectedDay, selectedDay) || other.selectedDay == selectedDay)&&const DeepCollectionEquality().equals(other.days, _days)&&const DeepCollectionEquality().equals(other.sessions, _sessions)&&(identical(other.busySessionId, busySessionId) || other.busySessionId == busySessionId)&&(identical(other.message, message) || other.message == message)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,selectedDay,const DeepCollectionEquality().hash(_days),const DeepCollectionEquality().hash(_sessions),busySessionId,message,error);
}

@override
String toString() {
    return 'TrainerScheduleState(status: $status, selectedDay: $selectedDay, days: $days, sessions: $sessions, busySessionId: $busySessionId, message: $message, error: $error)';
}


}

/// @nodoc
abstract mixin class _$TrainerScheduleStateCopyWith<$Res> implements $TrainerScheduleStateCopyWith<$Res> {
  factory _$TrainerScheduleStateCopyWith(_TrainerScheduleState value, $Res Function(_TrainerScheduleState) _then) = __$TrainerScheduleStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, DateTime selectedDay, List<DateTime> days, List<TrainingSession> sessions, String? busySessionId, String? message, String? error
});




}
/// @nodoc
class __$TrainerScheduleStateCopyWithImpl<$Res>
    implements _$TrainerScheduleStateCopyWith<$Res> {
  __$TrainerScheduleStateCopyWithImpl(this._self, this._then);

  final _TrainerScheduleState _self;
  final $Res Function(_TrainerScheduleState) _then;

/// Create a copy of TrainerScheduleState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? selectedDay = null,Object? days = null,Object? sessions = null,Object? busySessionId = freezed,Object? message = freezed,Object? error = freezed,}) {
  return _then(_TrainerScheduleState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,selectedDay: null == selectedDay ? _self.selectedDay : selectedDay // ignore: cast_nullable_to_non_nullable
as DateTime,days: null == days ? _self._days : days // ignore: cast_nullable_to_non_nullable
as List<DateTime>,sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,busySessionId: freezed == busySessionId ? _self.busySessionId : busySessionId // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
