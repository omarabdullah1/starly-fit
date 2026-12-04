// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'client_detail_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ClientDetailState {

 ViewStatus get status; Client? get client; List<BodyMetric> get metrics; List<ClientNote> get notes; bool get actionBusy; String? get error;/// One-shot feedback message for snackbars.
 String? get message; bool get messageIsError;
/// Create a copy of ClientDetailState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClientDetailStateCopyWith<ClientDetailState> get copyWith => _$ClientDetailStateCopyWithImpl<ClientDetailState>(this as ClientDetailState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClientDetailState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClientDetailState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.client, _this.client) || other.client == _this.client)&&const DeepCollectionEquality().equals(other.metrics, _this.metrics)&&const DeepCollectionEquality().equals(other.notes, _this.notes)&&(identical(other.actionBusy, _this.actionBusy) || other.actionBusy == _this.actionBusy)&&(identical(other.error, _this.error) || other.error == _this.error)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.messageIsError, _this.messageIsError) || other.messageIsError == _this.messageIsError));
}


@override
int get hashCode {
  final _this = this as ClientDetailState;
  return Object.hash(runtimeType,_this.status,_this.client,const DeepCollectionEquality().hash(_this.metrics),const DeepCollectionEquality().hash(_this.notes),_this.actionBusy,_this.error,_this.message,_this.messageIsError);
}

@override
String toString() {
  final _this = this as ClientDetailState;
  return 'ClientDetailState(status: ${_this.status}, client: ${_this.client}, metrics: ${_this.metrics}, notes: ${_this.notes}, actionBusy: ${_this.actionBusy}, error: ${_this.error}, message: ${_this.message}, messageIsError: ${_this.messageIsError})';
}


}

/// @nodoc
abstract mixin class $ClientDetailStateCopyWith<$Res>  {
  factory $ClientDetailStateCopyWith(ClientDetailState value, $Res Function(ClientDetailState) _then) = _$ClientDetailStateCopyWithImpl;
@useResult
$Res call({
 ViewStatus status, Client? client, List<BodyMetric> metrics, List<ClientNote> notes, bool actionBusy, String? error, String? message, bool messageIsError
});




}
/// @nodoc
class _$ClientDetailStateCopyWithImpl<$Res>
    implements $ClientDetailStateCopyWith<$Res> {
  _$ClientDetailStateCopyWithImpl(this._self, this._then);

  final ClientDetailState _self;
  final $Res Function(ClientDetailState) _then;

/// Create a copy of ClientDetailState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? client = freezed,Object? metrics = null,Object? notes = null,Object? actionBusy = null,Object? error = freezed,Object? message = freezed,Object? messageIsError = null,}) {
  return _then(ClientDetailState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,client: freezed == client ? _self.client : client // ignore: cast_nullable_to_non_nullable
as Client?,metrics: null == metrics ? _self.metrics : metrics // ignore: cast_nullable_to_non_nullable
as List<BodyMetric>,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as List<ClientNote>,actionBusy: null == actionBusy ? _self.actionBusy : actionBusy // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ClientDetailState].
extension ClientDetailStatePatterns on ClientDetailState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClientDetailState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClientDetailState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClientDetailState value)  $default,){
final _that = this;
switch (_that) {
case _ClientDetailState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClientDetailState value)?  $default,){
final _that = this;
switch (_that) {
case _ClientDetailState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ViewStatus status,  Client? client,  List<BodyMetric> metrics,  List<ClientNote> notes,  bool actionBusy,  String? error,  String? message,  bool messageIsError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClientDetailState() when $default != null:
return $default(_that.status,_that.client,_that.metrics,_that.notes,_that.actionBusy,_that.error,_that.message,_that.messageIsError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ViewStatus status,  Client? client,  List<BodyMetric> metrics,  List<ClientNote> notes,  bool actionBusy,  String? error,  String? message,  bool messageIsError)  $default,) {final _that = this;
switch (_that) {
case _ClientDetailState():
return $default(_that.status,_that.client,_that.metrics,_that.notes,_that.actionBusy,_that.error,_that.message,_that.messageIsError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ViewStatus status,  Client? client,  List<BodyMetric> metrics,  List<ClientNote> notes,  bool actionBusy,  String? error,  String? message,  bool messageIsError)?  $default,) {final _that = this;
switch (_that) {
case _ClientDetailState() when $default != null:
return $default(_that.status,_that.client,_that.metrics,_that.notes,_that.actionBusy,_that.error,_that.message,_that.messageIsError);case _:
  return null;

}
}

}

/// @nodoc


class _ClientDetailState implements ClientDetailState {
  const _ClientDetailState({this.status = ViewStatus.initial, this.client,  List<BodyMetric> metrics = const <BodyMetric>[],  List<ClientNote> notes = const <ClientNote>[], this.actionBusy = false, this.error, this.message, this.messageIsError = false}): _metrics = metrics,_notes = notes;
  

@override@JsonKey() final  ViewStatus status;
@override final  Client? client;
 final  List<BodyMetric> _metrics;
@override@JsonKey() List<BodyMetric> get metrics {
  if (_metrics is EqualUnmodifiableListView) return _metrics;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_metrics);
}

 final  List<ClientNote> _notes;
@override@JsonKey() List<ClientNote> get notes {
  if (_notes is EqualUnmodifiableListView) return _notes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_notes);
}

@override@JsonKey() final  bool actionBusy;
@override final  String? error;
/// One-shot feedback message for snackbars.
@override final  String? message;
@override@JsonKey() final  bool messageIsError;

/// Create a copy of ClientDetailState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClientDetailStateCopyWith<_ClientDetailState> get copyWith => __$ClientDetailStateCopyWithImpl<_ClientDetailState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClientDetailState&&(identical(other.status, status) || other.status == status)&&(identical(other.client, client) || other.client == client)&&const DeepCollectionEquality().equals(other.metrics, _metrics)&&const DeepCollectionEquality().equals(other.notes, _notes)&&(identical(other.actionBusy, actionBusy) || other.actionBusy == actionBusy)&&(identical(other.error, error) || other.error == error)&&(identical(other.message, message) || other.message == message)&&(identical(other.messageIsError, messageIsError) || other.messageIsError == messageIsError));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,client,const DeepCollectionEquality().hash(_metrics),const DeepCollectionEquality().hash(_notes),actionBusy,error,message,messageIsError);
}

@override
String toString() {
    return 'ClientDetailState(status: $status, client: $client, metrics: $metrics, notes: $notes, actionBusy: $actionBusy, error: $error, message: $message, messageIsError: $messageIsError)';
}


}

/// @nodoc
abstract mixin class _$ClientDetailStateCopyWith<$Res> implements $ClientDetailStateCopyWith<$Res> {
  factory _$ClientDetailStateCopyWith(_ClientDetailState value, $Res Function(_ClientDetailState) _then) = __$ClientDetailStateCopyWithImpl;
@override @useResult
$Res call({
 ViewStatus status, Client? client, List<BodyMetric> metrics, List<ClientNote> notes, bool actionBusy, String? error, String? message, bool messageIsError
});




}
/// @nodoc
class __$ClientDetailStateCopyWithImpl<$Res>
    implements _$ClientDetailStateCopyWith<$Res> {
  __$ClientDetailStateCopyWithImpl(this._self, this._then);

  final _ClientDetailState _self;
  final $Res Function(_ClientDetailState) _then;

/// Create a copy of ClientDetailState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? client = freezed,Object? metrics = null,Object? notes = null,Object? actionBusy = null,Object? error = freezed,Object? message = freezed,Object? messageIsError = null,}) {
  return _then(_ClientDetailState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ViewStatus,client: freezed == client ? _self.client : client // ignore: cast_nullable_to_non_nullable
as Client?,metrics: null == metrics ? _self._metrics : metrics // ignore: cast_nullable_to_non_nullable
as List<BodyMetric>,notes: null == notes ? _self._notes : notes // ignore: cast_nullable_to_non_nullable
as List<ClientNote>,actionBusy: null == actionBusy ? _self.actionBusy : actionBusy // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,messageIsError: null == messageIsError ? _self.messageIsError : messageIsError // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
