// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_history_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SessionHistoryState {

 ViewStatus get status; StatsPeriod get period; List<TrainingSession> get sessions;/// Branch scope: trainer uid -> name (includes trainers without sessions).
 Map<String, String> get trainerNames;/// Branch scope (director): selected branch, null = all branches.
 String? get branchId; List<Branch> get branches; String? get error;
/// Create a copy of SessionHistoryState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionHistoryStateCopyWith<SessionHistoryState> get copyWith => _$SessionHistoryStateCopyWithImpl<SessionHistoryState>(this as SessionHistoryState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SessionHistoryState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionHistoryState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.period, _this.period) || other.period == _this.period)&&const DeepCollectionEquality().equals(other.sessions, _this.sessions)&&const DeepCollectionEquality().equals(other.trainerNames, _this.trainerNames)&&(identical(other.branchId, _this.branchId) || other.branchId == _this.branchId)&&const DeepCollectionEquality().equals(other.branches, _this.branches)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as SessionHistoryState;
  return Object.hash(runtimeType,_this.status,_this.period,const DeepCollectionEquality().hash(_this.sessions),const DeepCollectionEquality().hash(_this.trainerNames),_this.branchId,const DeepCollectionEquality().hash(_this.branches),_this.error);
}

@override
String toString() {
  final _this = this as SessionHistoryState;
  return 'SessionHistoryState(status: ${_this.status}, period: ${_this.period}, sessions: ${_this.sessions}, trainerNames: ${_this.trainerNames}, branchId: ${_this.branchId}, branches: ${_this.branches}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $SessionHistoryStateCopyWith<$Res>  {
  factory $SessionHistoryStateCopyWith(SessionHistoryState value, $Res Function(SessionHistoryState) _then) = _$SessionHistoryStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, StatsPeriod period, List<TrainingSession> sessions, Map<String, String> trainerNames, String? branchId, List<Branch> branches, String? error
});




}
/// @nodoc
class _$SessionHistoryStateCopyWithImpl<$Res>
    implements $SessionHistoryStateCopyWith<$Res> {
  _$SessionHistoryStateCopyWithImpl(this._self, this._then);

  final SessionHistoryState _self;
  final $Res Function(SessionHistoryState) _then;

/// Create a copy of SessionHistoryState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? period = null,Object? sessions = null,Object? trainerNames = null,Object? branchId = freezed,Object? branches = null,Object? error = freezed,}) {
  return _then(SessionHistoryState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,period: null == period ? _self.period : period // ignore: cast_nullable_to_non_nullable
as StatsPeriod,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,trainerNames: null == trainerNames ? _self.trainerNames : trainerNames // ignore: cast_nullable_to_non_nullable
as Map<String, String>,branchId: freezed == branchId ? _self.branchId : branchId // ignore: cast_nullable_to_non_nullable
as String?,branches: null == branches ? _self.branches : branches // ignore: cast_nullable_to_non_nullable
as List<Branch>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SessionHistoryState].
extension SessionHistoryStatePatterns on SessionHistoryState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionHistoryState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionHistoryState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionHistoryState value)  $default,){
final _that = this;
switch (_that) {
case _SessionHistoryState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionHistoryState value)?  $default,){
final _that = this;
switch (_that) {
case _SessionHistoryState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  StatsPeriod period,  List<TrainingSession> sessions,  Map<String, String> trainerNames,  String? branchId,  List<Branch> branches,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionHistoryState() when $default != null:
return $default(_that.status,_that.period,_that.sessions,_that.trainerNames,_that.branchId,_that.branches,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  StatsPeriod period,  List<TrainingSession> sessions,  Map<String, String> trainerNames,  String? branchId,  List<Branch> branches,  String? error)  $default,) {final _that = this;
switch (_that) {
case _SessionHistoryState():
return $default(_that.status,_that.period,_that.sessions,_that.trainerNames,_that.branchId,_that.branches,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  StatsPeriod period,  List<TrainingSession> sessions,  Map<String, String> trainerNames,  String? branchId,  List<Branch> branches,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _SessionHistoryState() when $default != null:
return $default(_that.status,_that.period,_that.sessions,_that.trainerNames,_that.branchId,_that.branches,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _SessionHistoryState implements SessionHistoryState {
  const _SessionHistoryState({this.status = ViewStatus.initial, this.period = StatsPeriod.month,  List<TrainingSession> sessions = const <TrainingSession>[],  Map<String, String> trainerNames = const <String, String>{}, this.branchId,  List<Branch> branches = const <Branch>[], this.error}): _sessions = sessions,_trainerNames = trainerNames,_branches = branches;
  

@override@JsonKey() final  ViewStatus status;
@override@JsonKey() final  StatsPeriod period;
 final  List<TrainingSession> _sessions;
@override@JsonKey() List<TrainingSession> get sessions {
  if (_sessions is EqualUnmodifiableListView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sessions);
}

/// Branch scope: trainer uid -> name (includes trainers without sessions).
 final  Map<String, String> _trainerNames;
/// Branch scope: trainer uid -> name (includes trainers without sessions).
@override@JsonKey() Map<String, String> get trainerNames {
  if (_trainerNames is EqualUnmodifiableMapView) return _trainerNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_trainerNames);
}

/// Branch scope (director): selected branch, null = all branches.
@override final  String? branchId;
 final  List<Branch> _branches;
@override@JsonKey() List<Branch> get branches {
  if (_branches is EqualUnmodifiableListView) return _branches;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_branches);
}

@override final  String? error;

/// Create a copy of SessionHistoryState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionHistoryStateCopyWith<_SessionHistoryState> get copyWith => __$SessionHistoryStateCopyWithImpl<_SessionHistoryState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionHistoryState&&(identical(other.status, status) || other.status == status)&&(identical(other.period, period) || other.period == period)&&const DeepCollectionEquality().equals(other.sessions, _sessions)&&const DeepCollectionEquality().equals(other.trainerNames, _trainerNames)&&(identical(other.branchId, branchId) || other.branchId == branchId)&&const DeepCollectionEquality().equals(other.branches, _branches)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,period,const DeepCollectionEquality().hash(_sessions),const DeepCollectionEquality().hash(_trainerNames),branchId,const DeepCollectionEquality().hash(_branches),error);
}

@override
String toString() {
    return 'SessionHistoryState(status: $status, period: $period, sessions: $sessions, trainerNames: $trainerNames, branchId: $branchId, branches: $branches, error: $error)';
}


}

/// @nodoc
abstract mixin class _$SessionHistoryStateCopyWith<$Res> implements $SessionHistoryStateCopyWith<$Res> {
  factory _$SessionHistoryStateCopyWith(_SessionHistoryState value, $Res Function(_SessionHistoryState) _then) = __$SessionHistoryStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, StatsPeriod period, List<TrainingSession> sessions, Map<String, String> trainerNames, String? branchId, List<Branch> branches, String? error
});




}
/// @nodoc
class __$SessionHistoryStateCopyWithImpl<$Res>
    implements _$SessionHistoryStateCopyWith<$Res> {
  __$SessionHistoryStateCopyWithImpl(this._self, this._then);

  final _SessionHistoryState _self;
  final $Res Function(_SessionHistoryState) _then;

/// Create a copy of SessionHistoryState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? period = null,Object? sessions = null,Object? trainerNames = null,Object? branchId = freezed,Object? branches = null,Object? error = freezed,}) {
  return _then(_SessionHistoryState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,period: null == period ? _self.period : period // ignore: cast_nullable_to_non_nullable
as StatsPeriod,sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TrainingSession>,trainerNames: null == trainerNames ? _self._trainerNames : trainerNames // ignore: cast_nullable_to_non_nullable
as Map<String, String>,branchId: freezed == branchId ? _self.branchId : branchId // ignore: cast_nullable_to_non_nullable
as String?,branches: null == branches ? _self._branches : branches // ignore: cast_nullable_to_non_nullable
as List<Branch>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
