// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'client_form_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ClientFormState {

 ViewStatus get status; String? get savedId; String? get error;
/// Create a copy of ClientFormState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClientFormStateCopyWith<ClientFormState> get copyWith => _$ClientFormStateCopyWithImpl<ClientFormState>(this as ClientFormState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClientFormState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClientFormState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.savedId, _this.savedId) || other.savedId == _this.savedId)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as ClientFormState;
  return Object.hash(runtimeType,_this.status,_this.savedId,_this.error);
}

@override
String toString() {
  final _this = this as ClientFormState;
  return 'ClientFormState(status: ${_this.status}, savedId: ${_this.savedId}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $ClientFormStateCopyWith<$Res>  {
  factory $ClientFormStateCopyWith(ClientFormState value, $Res Function(ClientFormState) _then) = _$ClientFormStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, String? savedId, String? error
});




}
/// @nodoc
class _$ClientFormStateCopyWithImpl<$Res>
    implements $ClientFormStateCopyWith<$Res> {
  _$ClientFormStateCopyWithImpl(this._self, this._then);

  final ClientFormState _self;
  final $Res Function(ClientFormState) _then;

/// Create a copy of ClientFormState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? savedId = freezed,Object? error = freezed,}) {
  return _then(ClientFormState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,savedId: freezed == savedId ? _self.savedId : savedId // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ClientFormState].
extension ClientFormStatePatterns on ClientFormState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClientFormState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClientFormState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClientFormState value)  $default,){
final _that = this;
switch (_that) {
case _ClientFormState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClientFormState value)?  $default,){
final _that = this;
switch (_that) {
case _ClientFormState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  String? savedId,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClientFormState() when $default != null:
return $default(_that.status,_that.savedId,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  String? savedId,  String? error)  $default,) {final _that = this;
switch (_that) {
case _ClientFormState():
return $default(_that.status,_that.savedId,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  String? savedId,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _ClientFormState() when $default != null:
return $default(_that.status,_that.savedId,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _ClientFormState implements ClientFormState {
  const _ClientFormState({this.status = ViewStatus.initial, this.savedId, this.error});
  

@override@JsonKey() final  ViewStatus status;
@override final  String? savedId;
@override final  String? error;

/// Create a copy of ClientFormState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClientFormStateCopyWith<_ClientFormState> get copyWith => __$ClientFormStateCopyWithImpl<_ClientFormState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClientFormState&&(identical(other.status, status) || other.status == status)&&(identical(other.savedId, savedId) || other.savedId == savedId)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,savedId,error);
}

@override
String toString() {
    return 'ClientFormState(status: $status, savedId: $savedId, error: $error)';
}


}

/// @nodoc
abstract mixin class _$ClientFormStateCopyWith<$Res> implements $ClientFormStateCopyWith<$Res> {
  factory _$ClientFormStateCopyWith(_ClientFormState value, $Res Function(_ClientFormState) _then) = __$ClientFormStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, String? savedId, String? error
});




}
/// @nodoc
class __$ClientFormStateCopyWithImpl<$Res>
    implements _$ClientFormStateCopyWith<$Res> {
  __$ClientFormStateCopyWithImpl(this._self, this._then);

  final _ClientFormState _self;
  final $Res Function(_ClientFormState) _then;

/// Create a copy of ClientFormState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? savedId = freezed,Object? error = freezed,}) {
  return _then(_ClientFormState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,savedId: freezed == savedId ? _self.savedId : savedId // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
