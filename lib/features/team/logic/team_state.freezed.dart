// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'team_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TeamState {

 ViewStatus get status; List<AppUser> get crew; List<Branch> get branches;/// Director filter (null = all branches).
 String? get branchFilter; bool get submitting; String? get message; bool get messageIsError; String? get error;
/// Create a copy of TeamState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TeamStateCopyWith<TeamState> get copyWith => _$TeamStateCopyWithImpl<TeamState>(this as TeamState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TeamState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TeamState&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.crew, _this.crew)&&const DeepCollectionEquality().equals(other.branches, _this.branches)&&(identical(other.branchFilter, _this.branchFilter) || other.branchFilter == _this.branchFilter)&&(identical(other.submitting, _this.submitting) || other.submitting == _this.submitting)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.messageIsError, _this.messageIsError) || other.messageIsError == _this.messageIsError)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as TeamState;
  return Object.hash(runtimeType,_this.status,const DeepCollectionEquality().hash(_this.crew),const DeepCollectionEquality().hash(_this.branches),_this.branchFilter,_this.submitting,_this.message,_this.messageIsError,_this.error);
}

@override
String toString() {
  final _this = this as TeamState;
  return 'TeamState(status: ${_this.status}, crew: ${_this.crew}, branches: ${_this.branches}, branchFilter: ${_this.branchFilter}, submitting: ${_this.submitting}, message: ${_this.message}, messageIsError: ${_this.messageIsError}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $TeamStateCopyWith<$Res>  {
  factory $TeamStateCopyWith(TeamState value, $Res Function(TeamState) _then) = _$TeamStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, List<AppUser> crew, List<Branch> branches, String? branchFilter, bool submitting, String? message, bool messageIsError, String? error
});




}
/// @nodoc
class _$TeamStateCopyWithImpl<$Res>
    implements $TeamStateCopyWith<$Res> {
  _$TeamStateCopyWithImpl(this._self, this._then);

  final TeamState _self;
  final $Res Function(TeamState) _then;

/// Create a copy of TeamState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? crew = null,Object? branches = null,Object? branchFilter = freezed,Object? submitting = null,Object? message = freezed,Object? messageIsError = null,Object? error = freezed,}) {
  return _then(TeamState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,crew: null == crew ? _self.crew : crew // ignore: cast_nullable_to_non_nullable
as List<AppUser>,branches: null == branches ? _self.branches : branches // ignore: cast_nullable_to_non_nullable
as List<Branch>,branchFilter: freezed == branchFilter ? _self.branchFilter : branchFilter // ignore: cast_nullable_to_non_nullable
as String?,submitting: null == submitting ? _self.submitting : submitting // ignore: cast_nullable_to_non_nullable
as bool,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TeamState].
extension TeamStatePatterns on TeamState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TeamState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TeamState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TeamState value)  $default,){
final _that = this;
switch (_that) {
case _TeamState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TeamState value)?  $default,){
final _that = this;
switch (_that) {
case _TeamState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  List<AppUser> crew,  List<Branch> branches,  String? branchFilter,  bool submitting,  String? message,  bool messageIsError,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TeamState() when $default != null:
return $default(_that.status,_that.crew,_that.branches,_that.branchFilter,_that.submitting,_that.message,_that.messageIsError,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  List<AppUser> crew,  List<Branch> branches,  String? branchFilter,  bool submitting,  String? message,  bool messageIsError,  String? error)  $default,) {final _that = this;
switch (_that) {
case _TeamState():
return $default(_that.status,_that.crew,_that.branches,_that.branchFilter,_that.submitting,_that.message,_that.messageIsError,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  List<AppUser> crew,  List<Branch> branches,  String? branchFilter,  bool submitting,  String? message,  bool messageIsError,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _TeamState() when $default != null:
return $default(_that.status,_that.crew,_that.branches,_that.branchFilter,_that.submitting,_that.message,_that.messageIsError,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _TeamState extends TeamState {
  const _TeamState({this.status = ViewStatus.initial,  List<AppUser> crew = const <AppUser>[],  List<Branch> branches = const <Branch>[], this.branchFilter, this.submitting = false, this.message, this.messageIsError = false, this.error}): _crew = crew,_branches = branches,super._();
  

@override@JsonKey() final  ViewStatus status;
 final  List<AppUser> _crew;
@override@JsonKey() List<AppUser> get crew {
  if (_crew is EqualUnmodifiableListView) return _crew;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_crew);
}

 final  List<Branch> _branches;
@override@JsonKey() List<Branch> get branches {
  if (_branches is EqualUnmodifiableListView) return _branches;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_branches);
}

/// Director filter (null = all branches).
@override final  String? branchFilter;
@override@JsonKey() final  bool submitting;
@override final  String? message;
@override@JsonKey() final  bool messageIsError;
@override final  String? error;

/// Create a copy of TeamState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TeamStateCopyWith<_TeamState> get copyWith => __$TeamStateCopyWithImpl<_TeamState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TeamState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.crew, _crew)&&const DeepCollectionEquality().equals(other.branches, _branches)&&(identical(other.branchFilter, branchFilter) || other.branchFilter == branchFilter)&&(identical(other.submitting, submitting) || other.submitting == submitting)&&(identical(other.message, message) || other.message == message)&&(identical(other.messageIsError, messageIsError) || other.messageIsError == messageIsError)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_crew),const DeepCollectionEquality().hash(_branches),branchFilter,submitting,message,messageIsError,error);
}

@override
String toString() {
    return 'TeamState(status: $status, crew: $crew, branches: $branches, branchFilter: $branchFilter, submitting: $submitting, message: $message, messageIsError: $messageIsError, error: $error)';
}


}

/// @nodoc
abstract mixin class _$TeamStateCopyWith<$Res> implements $TeamStateCopyWith<$Res> {
  factory _$TeamStateCopyWith(_TeamState value, $Res Function(_TeamState) _then) = __$TeamStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, List<AppUser> crew, List<Branch> branches, String? branchFilter, bool submitting, String? message, bool messageIsError, String? error
});




}
/// @nodoc
class __$TeamStateCopyWithImpl<$Res>
    implements _$TeamStateCopyWith<$Res> {
  __$TeamStateCopyWithImpl(this._self, this._then);

  final _TeamState _self;
  final $Res Function(_TeamState) _then;

/// Create a copy of TeamState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? crew = null,Object? branches = null,Object? branchFilter = freezed,Object? submitting = null,Object? message = freezed,Object? messageIsError = null,Object? error = freezed,}) {
  return _then(_TeamState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,crew: null == crew ? _self._crew : crew // ignore: cast_nullable_to_non_nullable
as List<AppUser>,branches: null == branches ? _self._branches : branches // ignore: cast_nullable_to_non_nullable
as List<Branch>,branchFilter: freezed == branchFilter ? _self.branchFilter : branchFilter // ignore: cast_nullable_to_non_nullable
as String?,submitting: null == submitting ? _self.submitting : submitting // ignore: cast_nullable_to_non_nullable
as bool,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
