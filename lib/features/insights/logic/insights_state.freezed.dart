// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'insights_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InsightsState {

 ViewStatus get status; BranchInsights? get data;/// Director drill-down (null = all branches).
 String? get branchId; String? get error;
/// Create a copy of InsightsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InsightsStateCopyWith<InsightsState> get copyWith => _$InsightsStateCopyWithImpl<InsightsState>(this as InsightsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as InsightsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InsightsState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.data, _this.data) || other.data == _this.data)&&(identical(other.branchId, _this.branchId) || other.branchId == _this.branchId)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as InsightsState;
  return Object.hash(runtimeType,_this.status,_this.data,_this.branchId,_this.error);
}

@override
String toString() {
  final _this = this as InsightsState;
  return 'InsightsState(status: ${_this.status}, data: ${_this.data}, branchId: ${_this.branchId}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $InsightsStateCopyWith<$Res>  {
  factory $InsightsStateCopyWith(InsightsState value, $Res Function(InsightsState) _then) = _$InsightsStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, BranchInsights? data, String? branchId, String? error
});




}
/// @nodoc
class _$InsightsStateCopyWithImpl<$Res>
    implements $InsightsStateCopyWith<$Res> {
  _$InsightsStateCopyWithImpl(this._self, this._then);

  final InsightsState _self;
  final $Res Function(InsightsState) _then;

/// Create a copy of InsightsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? data = freezed,Object? branchId = freezed,Object? error = freezed,}) {
  return _then(InsightsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as BranchInsights?,branchId: freezed == branchId ? _self.branchId : branchId // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [InsightsState].
extension InsightsStatePatterns on InsightsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InsightsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InsightsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InsightsState value)  $default,){
final _that = this;
switch (_that) {
case _InsightsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InsightsState value)?  $default,){
final _that = this;
switch (_that) {
case _InsightsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  BranchInsights? data,  String? branchId,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InsightsState() when $default != null:
return $default(_that.status,_that.data,_that.branchId,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  BranchInsights? data,  String? branchId,  String? error)  $default,) {final _that = this;
switch (_that) {
case _InsightsState():
return $default(_that.status,_that.data,_that.branchId,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  BranchInsights? data,  String? branchId,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _InsightsState() when $default != null:
return $default(_that.status,_that.data,_that.branchId,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _InsightsState implements InsightsState {
  const _InsightsState({this.status = ViewStatus.initial, this.data, this.branchId, this.error});
  

@override@JsonKey() final  ViewStatus status;
@override final  BranchInsights? data;
/// Director drill-down (null = all branches).
@override final  String? branchId;
@override final  String? error;

/// Create a copy of InsightsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InsightsStateCopyWith<_InsightsState> get copyWith => __$InsightsStateCopyWithImpl<_InsightsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _InsightsState&&(identical(other.status, status) || other.status == status)&&(identical(other.data, data) || other.data == data)&&(identical(other.branchId, branchId) || other.branchId == branchId)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,data,branchId,error);
}

@override
String toString() {
    return 'InsightsState(status: $status, data: $data, branchId: $branchId, error: $error)';
}


}

/// @nodoc
abstract mixin class _$InsightsStateCopyWith<$Res> implements $InsightsStateCopyWith<$Res> {
  factory _$InsightsStateCopyWith(_InsightsState value, $Res Function(_InsightsState) _then) = __$InsightsStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, BranchInsights? data, String? branchId, String? error
});




}
/// @nodoc
class __$InsightsStateCopyWithImpl<$Res>
    implements _$InsightsStateCopyWith<$Res> {
  __$InsightsStateCopyWithImpl(this._self, this._then);

  final _InsightsState _self;
  final $Res Function(_InsightsState) _then;

/// Create a copy of InsightsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? data = freezed,Object? branchId = freezed,Object? error = freezed,}) {
  return _then(_InsightsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as BranchInsights?,branchId: freezed == branchId ? _self.branchId : branchId // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
