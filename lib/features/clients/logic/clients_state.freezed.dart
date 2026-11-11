// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'clients_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ClientsState {

 ViewStatus get status; List<Client> get clients; String get query;/// null = all, otherwise filter by training type.
 TrainingType? get typeFilter; String? get error;
/// Create a copy of ClientsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClientsStateCopyWith<ClientsState> get copyWith => _$ClientsStateCopyWithImpl<ClientsState>(this as ClientsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClientsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClientsState&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.clients, _this.clients)&&(identical(other.query, _this.query) || other.query == _this.query)&&(identical(other.typeFilter, _this.typeFilter) || other.typeFilter == _this.typeFilter)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as ClientsState;
  return Object.hash(runtimeType,_this.status,const DeepCollectionEquality().hash(_this.clients),_this.query,_this.typeFilter,_this.error);
}

@override
String toString() {
  final _this = this as ClientsState;
  return 'ClientsState(status: ${_this.status}, clients: ${_this.clients}, query: ${_this.query}, typeFilter: ${_this.typeFilter}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $ClientsStateCopyWith<$Res>  {
  factory $ClientsStateCopyWith(ClientsState value, $Res Function(ClientsState) _then) = _$ClientsStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, List<Client> clients, String query, TrainingType? typeFilter, String? error
});




}
/// @nodoc
class _$ClientsStateCopyWithImpl<$Res>
    implements $ClientsStateCopyWith<$Res> {
  _$ClientsStateCopyWithImpl(this._self, this._then);

  final ClientsState _self;
  final $Res Function(ClientsState) _then;

/// Create a copy of ClientsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? clients = null,Object? query = null,Object? typeFilter = freezed,Object? error = freezed,}) {
  return _then(ClientsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,clients: null == clients ? _self.clients : clients // ignore: cast_nullable_to_non_nullable
as List<Client>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,typeFilter: freezed == typeFilter ? _self.typeFilter : typeFilter // ignore: cast_nullable_to_non_nullable
as TrainingType?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ClientsState].
extension ClientsStatePatterns on ClientsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClientsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClientsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClientsState value)  $default,){
final _that = this;
switch (_that) {
case _ClientsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClientsState value)?  $default,){
final _that = this;
switch (_that) {
case _ClientsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  List<Client> clients,  String query,  TrainingType? typeFilter,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClientsState() when $default != null:
return $default(_that.status,_that.clients,_that.query,_that.typeFilter,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  List<Client> clients,  String query,  TrainingType? typeFilter,  String? error)  $default,) {final _that = this;
switch (_that) {
case _ClientsState():
return $default(_that.status,_that.clients,_that.query,_that.typeFilter,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  List<Client> clients,  String query,  TrainingType? typeFilter,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _ClientsState() when $default != null:
return $default(_that.status,_that.clients,_that.query,_that.typeFilter,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _ClientsState extends ClientsState {
  const _ClientsState({this.status = ViewStatus.initial,  List<Client> clients = const <Client>[], this.query = '', this.typeFilter, this.error}): _clients = clients,super._();
  

@override@JsonKey() final  ViewStatus status;
 final  List<Client> _clients;
@override@JsonKey() List<Client> get clients {
  if (_clients is EqualUnmodifiableListView) return _clients;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_clients);
}

@override@JsonKey() final  String query;
/// null = all, otherwise filter by training type.
@override final  TrainingType? typeFilter;
@override final  String? error;

/// Create a copy of ClientsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClientsStateCopyWith<_ClientsState> get copyWith => __$ClientsStateCopyWithImpl<_ClientsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClientsState&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.clients, _clients)&&(identical(other.query, query) || other.query == query)&&(identical(other.typeFilter, typeFilter) || other.typeFilter == typeFilter)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,const DeepCollectionEquality().hash(_clients),query,typeFilter,error);
}

@override
String toString() {
    return 'ClientsState(status: $status, clients: $clients, query: $query, typeFilter: $typeFilter, error: $error)';
}


}

/// @nodoc
abstract mixin class _$ClientsStateCopyWith<$Res> implements $ClientsStateCopyWith<$Res> {
  factory _$ClientsStateCopyWith(_ClientsState value, $Res Function(_ClientsState) _then) = __$ClientsStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, List<Client> clients, String query, TrainingType? typeFilter, String? error
});




}
/// @nodoc
class __$ClientsStateCopyWithImpl<$Res>
    implements _$ClientsStateCopyWith<$Res> {
  __$ClientsStateCopyWithImpl(this._self, this._then);

  final _ClientsState _self;
  final $Res Function(_ClientsState) _then;

/// Create a copy of ClientsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? clients = null,Object? query = null,Object? typeFilter = freezed,Object? error = freezed,}) {
  return _then(_ClientsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,clients: null == clients ? _self._clients : clients // ignore: cast_nullable_to_non_nullable
as List<Client>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,typeFilter: freezed == typeFilter ? _self.typeFilter : typeFilter // ignore: cast_nullable_to_non_nullable
as TrainingType?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
