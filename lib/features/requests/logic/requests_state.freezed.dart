// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'requests_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RequestsState {

 ViewStatus get status; List<AppRequest> get requests;/// 0 = needs my action, 1 = mine, 2 = history / all.
 int get tab; String? get busyId; String? get message; bool get messageIsError; String? get error;
/// Create a copy of RequestsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RequestsStateCopyWith<RequestsState> get copyWith => _$RequestsStateCopyWithImpl<RequestsState>(this as RequestsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RequestsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RequestsState&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.requests, _this.requests)&&(identical(other.tab, _this.tab) || other.tab == _this.tab)&&(identical(other.busyId, _this.busyId) || other.busyId == _this.busyId)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.messageIsError, _this.messageIsError) || other.messageIsError == _this.messageIsError)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as RequestsState;
  return Object.hash(runtimeType,_this.status,const DeepCollectionEquality().hash(_this.requests),_this.tab,_this.busyId,_this.message,_this.messageIsError,_this.error);
}

@override
String toString() {
  final _this = this as RequestsState;
  return 'RequestsState(status: ${_this.status}, requests: ${_this.requests}, tab: ${_this.tab}, busyId: ${_this.busyId}, message: ${_this.message}, messageIsError: ${_this.messageIsError}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $RequestsStateCopyWith<$Res>  {
  factory $RequestsStateCopyWith(RequestsState value, $Res Function(RequestsState) _then) = _$RequestsStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, List<AppRequest> requests, int tab, String? busyId, String? message, bool messageIsError, String? error
});




}
/// @nodoc
class _$RequestsStateCopyWithImpl<$Res>
    implements $RequestsStateCopyWith<$Res> {
  _$RequestsStateCopyWithImpl(this._self, this._then);

  final RequestsState _self;
  final $Res Function(RequestsState) _then;

/// Create a copy of RequestsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? requests = null,Object? tab = null,Object? busyId = freezed,Object? message = freezed,Object? messageIsError = null,Object? error = freezed,}) {
  return _then(RequestsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,requests: null == requests ? _self.requests : requests // ignore: cast_nullable_to_non_nullable
as List<AppRequest>,tab: null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as int,busyId: freezed == busyId ? _self.busyId : busyId // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [RequestsState].
extension RequestsStatePatterns on RequestsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RequestsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RequestsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RequestsState value)  $default,){
final _that = this;
switch (_that) {
case _RequestsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RequestsState value)?  $default,){
final _that = this;
switch (_that) {
case _RequestsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  List<AppRequest> requests,  int tab,  String? busyId,  String? message,  bool messageIsError,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RequestsState() when $default != null:
return $default(_that.status,_that.requests,_that.tab,_that.busyId,_that.message,_that.messageIsError,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  List<AppRequest> requests,  int tab,  String? busyId,  String? message,  bool messageIsError,  String? error)  $default,) {final _that = this;
switch (_that) {
case _RequestsState():
return $default(_that.status,_that.requests,_that.tab,_that.busyId,_that.message,_that.messageIsError,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  List<AppRequest> requests,  int tab,  String? busyId,  String? message,  bool messageIsError,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _RequestsState() when $default != null:
return $default(_that.status,_that.requests,_that.tab,_that.busyId,_that.message,_that.messageIsError,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _RequestsState implements RequestsState {
  const _RequestsState({this.status = ViewStatus.initial,  List<AppRequest> requests = const <AppRequest>[], this.tab = 0, this.busyId, this.message, this.messageIsError = false, this.error}): _requests = requests;
  

@override@JsonKey() final  ViewStatus status;
 final  List<AppRequest> _requests;
@override@JsonKey() List<AppRequest> get requests {
  if (_requests is EqualUnmodifiableListView) return _requests;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_requests);
}

/// 0 = needs my action, 1 = mine, 2 = history / all.
@override@JsonKey() final  int tab;
@override final  String? busyId;
@override final  String? message;
@override@JsonKey() final  bool messageIsError;
@override final  String? error;

/// Create a copy of RequestsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RequestsStateCopyWith<_RequestsState> get copyWith => __$RequestsStateCopyWithImpl<_RequestsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RequestsState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.requests, _requests)&&(identical(other.tab, tab) || other.tab == tab)&&(identical(other.busyId, busyId) || other.busyId == busyId)&&(identical(other.message, message) || other.message == message)&&(identical(other.messageIsError, messageIsError) || other.messageIsError == messageIsError)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_requests),tab,busyId,message,messageIsError,error);
}

@override
String toString() {
    return 'RequestsState(status: $status, requests: $requests, tab: $tab, busyId: $busyId, message: $message, messageIsError: $messageIsError, error: $error)';
}


}

/// @nodoc
abstract mixin class _$RequestsStateCopyWith<$Res> implements $RequestsStateCopyWith<$Res> {
  factory _$RequestsStateCopyWith(_RequestsState value, $Res Function(_RequestsState) _then) = __$RequestsStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, List<AppRequest> requests, int tab, String? busyId, String? message, bool messageIsError, String? error
});




}
/// @nodoc
class __$RequestsStateCopyWithImpl<$Res>
    implements _$RequestsStateCopyWith<$Res> {
  __$RequestsStateCopyWithImpl(this._self, this._then);

  final _RequestsState _self;
  final $Res Function(_RequestsState) _then;

/// Create a copy of RequestsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? requests = null,Object? tab = null,Object? busyId = freezed,Object? message = freezed,Object? messageIsError = null,Object? error = freezed,}) {
  return _then(_RequestsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,requests: null == requests ? _self._requests : requests // ignore: cast_nullable_to_non_nullable
as List<AppRequest>,tab: null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as int,busyId: freezed == busyId ? _self.busyId : busyId // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
