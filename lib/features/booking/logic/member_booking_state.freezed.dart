// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_booking_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberBookingState {

 ViewStatus get status; Client? get client; AppUser? get trainer; List<AppUser> get trainers; DateTime get selectedDay; List<DateTime> get days; List<TrainingSession> get sessions;/// Every session the member holds a spot in (any trainer).
 List<TrainingSession> get mySessions;/// Off-day requests still in progress.
 List<AppRequest> get pendingRequests; List<HourSlot> get slots;/// Hour currently being booked / cancelled.
 int? get busyHour; String? get message; bool get messageIsError; String? get error;
/// Create a copy of MemberBookingState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberBookingStateCopyWith<MemberBookingState> get copyWith => _$MemberBookingStateCopyWithImpl<MemberBookingState>(this as MemberBookingState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemberBookingState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberBookingState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.client, _this.client) || other.client == _this.client)&&(identical(other.trainer, _this.trainer) || other.trainer == _this.trainer)&&const DeepCollectionEquality().equals(other.trainers, _this.trainers)&&(identical(other.selectedDay, _this.selectedDay) || other.selectedDay == _this.selectedDay)&&const DeepCollectionEquality().equals(other.days, _this.days)&&const DeepCollectionEquality().equals(other.sessions, _this.sessions)&&const DeepCollectionEquality().equals(other.mySessions, _this.mySessions)&&const DeepCollectionEquality().equals(other.pendingRequests, _this.pendingRequests)&&const DeepCollectionEquality().equals(other.slots, _this.slots)&&(identical(other.busyHour, _this.busyHour) || other.busyHour == _this.busyHour)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.messageIsError, _this.messageIsError) || other.messageIsError == _this.messageIsError)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as MemberBookingState;
  return Object.hash(runtimeType,_this.status,_this.client,_this.trainer,const DeepCollectionEquality().hash(_this.trainers),_this.selectedDay,const DeepCollectionEquality().hash(_this.days),const DeepCollectionEquality().hash(_this.sessions),const DeepCollectionEquality().hash(_this.mySessions),const DeepCollectionEquality().hash(_this.pendingRequests),const DeepCollectionEquality().hash(_this.slots),_this.busyHour,_this.message,_this.messageIsError,_this.error);
}

@override
String toString() {
  final _this = this as MemberBookingState;
  return 'MemberBookingState(status: ${_this.status}, client: ${_this.client}, trainer: ${_this.trainer}, trainers: ${_this.trainers}, selectedDay: ${_this.selectedDay}, days: ${_this.days}, sessions: ${_this.sessions}, mySessions: ${_this.mySessions}, pendingRequests: ${_this.pendingRequests}, slots: ${_this.slots}, busyHour: ${_this.busyHour}, message: ${_this.message}, messageIsError: ${_this.messageIsError}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $MemberBookingStateCopyWith<$Res>  {
  factory $MemberBookingStateCopyWith(MemberBookingState value, $Res Function(MemberBookingState) _then) = _$MemberBookingStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, Client? client, AppUser? trainer, List<AppUser> trainers, DateTime selectedDay, List<DateTime> days, List<TrainingSession> sessions, List<TrainingSession> mySessions, List<AppRequest> pendingRequests, List<HourSlot> slots, int? busyHour, String? message, bool messageIsError, String? error
});




}
/// @nodoc
class _$MemberBookingStateCopyWithImpl<$Res>
    implements $MemberBookingStateCopyWith<$Res> {
  _$MemberBookingStateCopyWithImpl(this._self, this._then);

  final MemberBookingState _self;
  final $Res Function(MemberBookingState) _then;

/// Create a copy of MemberBookingState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? client = freezed,Object? trainer = freezed,Object? trainers = null,Object? selectedDay = null,Object? days = null,Object? sessions = null,Object? mySessions = null,Object? pendingRequests = null,Object? slots = null,Object? busyHour = freezed,Object? message = freezed,Object? messageIsError = null,Object? error = freezed,}) {
  return _then(MemberBookingState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,client: freezed == client ? _self.client : client // ignore: cast_nullable_to_non_nullable
as Client?,trainer: freezed == trainer ? _self.trainer : trainer // ignore: cast_nullable_to_non_nullable
as AppUser?,trainers: null == trainers ? _self.trainers : trainers // ignore: cast_nullable_to_non_nullable
as List<AppUser>,selectedDay: null == selectedDay ? _self.selectedDay : selectedDay // ignore: cast_nullable_to_non_nullable
as DateTime,days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as List<DateTime>,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,mySessions: null == mySessions ? _self.mySessions : mySessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,pendingRequests: null == pendingRequests ? _self.pendingRequests : pendingRequests // ignore: cast_nullable_to_non_nullable
as List<AppRequest>,slots: null == slots ? _self.slots : slots // ignore: cast_nullable_to_non_nullable
as List<HourSlot>,busyHour: freezed == busyHour ? _self.busyHour : busyHour // ignore: cast_nullable_to_non_nullable
as int?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberBookingState].
extension MemberBookingStatePatterns on MemberBookingState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberBookingState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberBookingState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberBookingState value)  $default,){
final _that = this;
switch (_that) {
case _MemberBookingState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberBookingState value)?  $default,){
final _that = this;
switch (_that) {
case _MemberBookingState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  Client? client,  AppUser? trainer,  List<AppUser> trainers,  DateTime selectedDay,  List<DateTime> days,  List<TrainingSession> sessions,  List<TrainingSession> mySessions,  List<AppRequest> pendingRequests,  List<HourSlot> slots,  int? busyHour,  String? message,  bool messageIsError,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberBookingState() when $default != null:
return $default(_that.status,_that.client,_that.trainer,_that.trainers,_that.selectedDay,_that.days,_that.sessions,_that.mySessions,_that.pendingRequests,_that.slots,_that.busyHour,_that.message,_that.messageIsError,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  Client? client,  AppUser? trainer,  List<AppUser> trainers,  DateTime selectedDay,  List<DateTime> days,  List<TrainingSession> sessions,  List<TrainingSession> mySessions,  List<AppRequest> pendingRequests,  List<HourSlot> slots,  int? busyHour,  String? message,  bool messageIsError,  String? error)  $default,) {final _that = this;
switch (_that) {
case _MemberBookingState():
return $default(_that.status,_that.client,_that.trainer,_that.trainers,_that.selectedDay,_that.days,_that.sessions,_that.mySessions,_that.pendingRequests,_that.slots,_that.busyHour,_that.message,_that.messageIsError,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  Client? client,  AppUser? trainer,  List<AppUser> trainers,  DateTime selectedDay,  List<DateTime> days,  List<TrainingSession> sessions,  List<TrainingSession> mySessions,  List<AppRequest> pendingRequests,  List<HourSlot> slots,  int? busyHour,  String? message,  bool messageIsError,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _MemberBookingState() when $default != null:
return $default(_that.status,_that.client,_that.trainer,_that.trainers,_that.selectedDay,_that.days,_that.sessions,_that.mySessions,_that.pendingRequests,_that.slots,_that.busyHour,_that.message,_that.messageIsError,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _MemberBookingState implements MemberBookingState {
  const _MemberBookingState({this.status = ViewStatus.initial, this.client, this.trainer,  List<AppUser> trainers = const <AppUser>[], required this.selectedDay,  List<DateTime> days = const <DateTime>[],  List<TrainingSession> sessions = const <TrainingSession>[],  List<TrainingSession> mySessions = const <TrainingSession>[],  List<AppRequest> pendingRequests = const <AppRequest>[],  List<HourSlot> slots = const <HourSlot>[], this.busyHour, this.message, this.messageIsError = false, this.error}): _trainers = trainers,_days = days,_sessions = sessions,_mySessions = mySessions,_pendingRequests = pendingRequests,_slots = slots;
  

@override@JsonKey() final  ViewStatus status;
@override final  Client? client;
@override final  AppUser? trainer;
 final  List<AppUser> _trainers;
@override@JsonKey() List<AppUser> get trainers {
  if (_trainers is EqualUnmodifiableListView) return _trainers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_trainers);
}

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

/// Every session the member holds a spot in (any trainer).
 final  List<TrainingSession> _mySessions;
/// Every session the member holds a spot in (any trainer).
@override@JsonKey() List<TrainingSession> get mySessions {
  if (_mySessions is EqualUnmodifiableListView) return _mySessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_mySessions);
}

/// Off-day requests still in progress.
 final  List<AppRequest> _pendingRequests;
/// Off-day requests still in progress.
@override@JsonKey() List<AppRequest> get pendingRequests {
  if (_pendingRequests is EqualUnmodifiableListView) return _pendingRequests;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingRequests);
}

 final  List<HourSlot> _slots;
@override@JsonKey() List<HourSlot> get slots {
  if (_slots is EqualUnmodifiableListView) return _slots;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_slots);
}

/// Hour currently being booked / cancelled.
@override final  int? busyHour;
@override final  String? message;
@override@JsonKey() final  bool messageIsError;
@override final  String? error;

/// Create a copy of MemberBookingState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberBookingStateCopyWith<_MemberBookingState> get copyWith => __$MemberBookingStateCopyWithImpl<_MemberBookingState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberBookingState&&(identical(other.status, status) || other.status == status)&&(identical(other.client, client) || other.client == client)&&(identical(other.trainer, trainer) || other.trainer == trainer)&&const DeepCollectionEquality().equals(other.trainers, _trainers)&&(identical(other.selectedDay, selectedDay) || other.selectedDay == selectedDay)&&const DeepCollectionEquality().equals(other.days, _days)&&const DeepCollectionEquality().equals(other.sessions, _sessions)&&const DeepCollectionEquality().equals(other.mySessions, _mySessions)&&const DeepCollectionEquality().equals(other.pendingRequests, _pendingRequests)&&const DeepCollectionEquality().equals(other.slots, _slots)&&(identical(other.busyHour, busyHour) || other.busyHour == busyHour)&&(identical(other.message, message) || other.message == message)&&(identical(other.messageIsError, messageIsError) || other.messageIsError == messageIsError)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,client,trainer,const DeepCollectionEquality().hash(_trainers),selectedDay,const DeepCollectionEquality().hash(_days),const DeepCollectionEquality().hash(_sessions),const DeepCollectionEquality().hash(_mySessions),const DeepCollectionEquality().hash(_pendingRequests),const DeepCollectionEquality().hash(_slots),busyHour,message,messageIsError,error);
}

@override
String toString() {
    return 'MemberBookingState(status: $status, client: $client, trainer: $trainer, trainers: $trainers, selectedDay: $selectedDay, days: $days, sessions: $sessions, mySessions: $mySessions, pendingRequests: $pendingRequests, slots: $slots, busyHour: $busyHour, message: $message, messageIsError: $messageIsError, error: $error)';
}


}

/// @nodoc
abstract mixin class _$MemberBookingStateCopyWith<$Res> implements $MemberBookingStateCopyWith<$Res> {
  factory _$MemberBookingStateCopyWith(_MemberBookingState value, $Res Function(_MemberBookingState) _then) = __$MemberBookingStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, Client? client, AppUser? trainer, List<AppUser> trainers, DateTime selectedDay, List<DateTime> days, List<TrainingSession> sessions, List<TrainingSession> mySessions, List<AppRequest> pendingRequests, List<HourSlot> slots, int? busyHour, String? message, bool messageIsError, String? error
});




}
/// @nodoc
class __$MemberBookingStateCopyWithImpl<$Res>
    implements _$MemberBookingStateCopyWith<$Res> {
  __$MemberBookingStateCopyWithImpl(this._self, this._then);

  final _MemberBookingState _self;
  final $Res Function(_MemberBookingState) _then;

/// Create a copy of MemberBookingState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? client = freezed,Object? trainer = freezed,Object? trainers = null,Object? selectedDay = null,Object? days = null,Object? sessions = null,Object? mySessions = null,Object? pendingRequests = null,Object? slots = null,Object? busyHour = freezed,Object? message = freezed,Object? messageIsError = null,Object? error = freezed,}) {
  return _then(_MemberBookingState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,client: freezed == client ? _self.client : client // ignore: cast_nullable_to_non_nullable
as Client?,trainer: freezed == trainer ? _self.trainer : trainer // ignore: cast_nullable_to_non_nullable
as AppUser?,trainers: null == trainers ? _self._trainers : trainers // ignore: cast_nullable_to_non_nullable
as List<AppUser>,selectedDay: null == selectedDay ? _self.selectedDay : selectedDay // ignore: cast_nullable_to_non_nullable
as DateTime,days: null == days ? _self._days : days // ignore: cast_nullable_to_non_nullable
as List<DateTime>,sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,mySessions: null == mySessions ? _self._mySessions : mySessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,pendingRequests: null == pendingRequests ? _self._pendingRequests : pendingRequests // ignore: cast_nullable_to_non_nullable
as List<AppRequest>,slots: null == slots ? _self._slots : slots // ignore: cast_nullable_to_non_nullable
as List<HourSlot>,busyHour: freezed == busyHour ? _self.busyHour : busyHour // ignore: cast_nullable_to_non_nullable
as int?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
