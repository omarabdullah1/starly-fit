// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'breaks_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BreaksState {

 ViewStatus get status;/// The viewer's own breaks today (trainers).
 List<BreakRecord> get mine;/// Branch breaks today (approvers).
 List<BreakRecord> get branch; List<BreakDelegation> get delegations;/// Branch trainers (for counters / delegate picker).
 List<AppUser> get trainers; String? get busyId; String? get message; bool get messageIsError;
/// Create a copy of BreaksState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BreaksStateCopyWith<BreaksState> get copyWith => _$BreaksStateCopyWithImpl<BreaksState>(this as BreaksState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BreaksState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BreaksState&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.mine, _this.mine)&&const DeepCollectionEquality().equals(other.branch, _this.branch)&&const DeepCollectionEquality().equals(other.delegations, _this.delegations)&&const DeepCollectionEquality().equals(other.trainers, _this.trainers)&&(identical(other.busyId, _this.busyId) || other.busyId == _this.busyId)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.messageIsError, _this.messageIsError) || other.messageIsError == _this.messageIsError));
}


@override
int get hashCode {
  final _this = this as BreaksState;
  return Object.hash(runtimeType,_this.status,const DeepCollectionEquality().hash(_this.mine),const DeepCollectionEquality().hash(_this.branch),const DeepCollectionEquality().hash(_this.delegations),const DeepCollectionEquality().hash(_this.trainers),_this.busyId,_this.message,_this.messageIsError);
}

@override
String toString() {
  final _this = this as BreaksState;
  return 'BreaksState(status: ${_this.status}, mine: ${_this.mine}, branch: ${_this.branch}, delegations: ${_this.delegations}, trainers: ${_this.trainers}, busyId: ${_this.busyId}, message: ${_this.message}, messageIsError: ${_this.messageIsError})';
}


}

/// @nodoc
abstract mixin class $BreaksStateCopyWith<$Res>  {
  factory $BreaksStateCopyWith(BreaksState value, $Res Function(BreaksState) _then) = _$BreaksStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, List<BreakRecord> mine, List<BreakRecord> branch, List<BreakDelegation> delegations, List<AppUser> trainers, String? busyId, String? message, bool messageIsError
});




}
/// @nodoc
class _$BreaksStateCopyWithImpl<$Res>
    implements $BreaksStateCopyWith<$Res> {
  _$BreaksStateCopyWithImpl(this._self, this._then);

  final BreaksState _self;
  final $Res Function(BreaksState) _then;

/// Create a copy of BreaksState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? mine = null,Object? branch = null,Object? delegations = null,Object? trainers = null,Object? busyId = freezed,Object? message = freezed,Object? messageIsError = null,}) {
  return _then(BreaksState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,mine: null == mine ? _self.mine : mine // ignore: cast_nullable_to_non_nullable
as List<BreakRecord>,branch: null == branch ? _self.branch : branch // ignore: cast_nullable_to_non_nullable
as List<BreakRecord>,delegations: null == delegations ? _self.delegations : delegations // ignore: cast_nullable_to_non_nullable
as List<BreakDelegation>,trainers: null == trainers ? _self.trainers : trainers // ignore: cast_nullable_to_non_nullable
as List<AppUser>,busyId: freezed == busyId ? _self.busyId : busyId // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [BreaksState].
extension BreaksStatePatterns on BreaksState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BreaksState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BreaksState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BreaksState value)  $default,){
final _that = this;
switch (_that) {
case _BreaksState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BreaksState value)?  $default,){
final _that = this;
switch (_that) {
case _BreaksState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  List<BreakRecord> mine,  List<BreakRecord> branch,  List<BreakDelegation> delegations,  List<AppUser> trainers,  String? busyId,  String? message,  bool messageIsError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BreaksState() when $default != null:
return $default(_that.status,_that.mine,_that.branch,_that.delegations,_that.trainers,_that.busyId,_that.message,_that.messageIsError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  List<BreakRecord> mine,  List<BreakRecord> branch,  List<BreakDelegation> delegations,  List<AppUser> trainers,  String? busyId,  String? message,  bool messageIsError)  $default,) {final _that = this;
switch (_that) {
case _BreaksState():
return $default(_that.status,_that.mine,_that.branch,_that.delegations,_that.trainers,_that.busyId,_that.message,_that.messageIsError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  List<BreakRecord> mine,  List<BreakRecord> branch,  List<BreakDelegation> delegations,  List<AppUser> trainers,  String? busyId,  String? message,  bool messageIsError)?  $default,) {final _that = this;
switch (_that) {
case _BreaksState() when $default != null:
return $default(_that.status,_that.mine,_that.branch,_that.delegations,_that.trainers,_that.busyId,_that.message,_that.messageIsError);case _:
  return null;

}
}

}

/// @nodoc


class _BreaksState extends BreaksState {
  const _BreaksState({this.status = ViewStatus.initial,  List<BreakRecord> mine = const <BreakRecord>[],  List<BreakRecord> branch = const <BreakRecord>[],  List<BreakDelegation> delegations = const <BreakDelegation>[],  List<AppUser> trainers = const <AppUser>[], this.busyId, this.message, this.messageIsError = false}): _mine = mine,_branch = branch,_delegations = delegations,_trainers = trainers,super._();
  

@override@JsonKey() final  ViewStatus status;
/// The viewer's own breaks today (trainers).
 final  List<BreakRecord> _mine;
/// The viewer's own breaks today (trainers).
@override@JsonKey() List<BreakRecord> get mine {
  if (_mine is EqualUnmodifiableListView) return _mine;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_mine);
}

/// Branch breaks today (approvers).
 final  List<BreakRecord> _branch;
/// Branch breaks today (approvers).
@override@JsonKey() List<BreakRecord> get branch {
  if (_branch is EqualUnmodifiableListView) return _branch;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_branch);
}

 final  List<BreakDelegation> _delegations;
@override@JsonKey() List<BreakDelegation> get delegations {
  if (_delegations is EqualUnmodifiableListView) return _delegations;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_delegations);
}

/// Branch trainers (for counters / delegate picker).
 final  List<AppUser> _trainers;
/// Branch trainers (for counters / delegate picker).
@override@JsonKey() List<AppUser> get trainers {
  if (_trainers is EqualUnmodifiableListView) return _trainers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_trainers);
}

@override final  String? busyId;
@override final  String? message;
@override@JsonKey() final  bool messageIsError;

/// Create a copy of BreaksState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BreaksStateCopyWith<_BreaksState> get copyWith => __$BreaksStateCopyWithImpl<_BreaksState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BreaksState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.mine, _mine)&&const DeepCollectionEquality().equals(other.branch, _branch)&&const DeepCollectionEquality().equals(other.delegations, _delegations)&&const DeepCollectionEquality().equals(other.trainers, _trainers)&&(identical(other.busyId, busyId) || other.busyId == busyId)&&(identical(other.message, message) || other.message == message)&&(identical(other.messageIsError, messageIsError) || other.messageIsError == messageIsError));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_mine),const DeepCollectionEquality().hash(_branch),const DeepCollectionEquality().hash(_delegations),const DeepCollectionEquality().hash(_trainers),busyId,message,messageIsError);
}

@override
String toString() {
    return 'BreaksState(status: $status, mine: $mine, branch: $branch, delegations: $delegations, trainers: $trainers, busyId: $busyId, message: $message, messageIsError: $messageIsError)';
}


}

/// @nodoc
abstract mixin class _$BreaksStateCopyWith<$Res> implements $BreaksStateCopyWith<$Res> {
  factory _$BreaksStateCopyWith(_BreaksState value, $Res Function(_BreaksState) _then) = __$BreaksStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, List<BreakRecord> mine, List<BreakRecord> branch, List<BreakDelegation> delegations, List<AppUser> trainers, String? busyId, String? message, bool messageIsError
});




}
/// @nodoc
class __$BreaksStateCopyWithImpl<$Res>
    implements _$BreaksStateCopyWith<$Res> {
  __$BreaksStateCopyWithImpl(this._self, this._then);

  final _BreaksState _self;
  final $Res Function(_BreaksState) _then;

/// Create a copy of BreaksState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? mine = null,Object? branch = null,Object? delegations = null,Object? trainers = null,Object? busyId = freezed,Object? message = freezed,Object? messageIsError = null,}) {
  return _then(_BreaksState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,mine: null == mine ? _self._mine : mine // ignore: cast_nullable_to_non_nullable
as List<BreakRecord>,branch: null == branch ? _self._branch : branch // ignore: cast_nullable_to_non_nullable
as List<BreakRecord>,delegations: null == delegations ? _self._delegations : delegations // ignore: cast_nullable_to_non_nullable
as List<BreakDelegation>,trainers: null == trainers ? _self._trainers : trainers // ignore: cast_nullable_to_non_nullable
as List<AppUser>,busyId: freezed == busyId ? _self.busyId : busyId // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
