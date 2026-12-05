import 'package:supabase_flutter/supabase_flutter.dart';

/// Simple sealed result type used across data repositories.
///
/// Usage:
/// ```dart
/// final result = await repo.signIn(...);
/// result.when(
///   success: (user) => ...,
///   failure: (error) => ...,
/// );
/// ```
sealed class Result<T> {
  const Result();

  R when<R>({
    required R Function(T data) success,
    required R Function(String error) failure,
  });

  bool get isSuccess => this is Success<T>;
}

class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;

  @override
  R when<R>({
    required R Function(T data) success,
    required R Function(String error) failure,
  }) =>
      success(data);
}

class Failure<T> extends Result<T> {
  const Failure(this.message);

  final String message;

  @override
  R when<R>({
    required R Function(T data) success,
    required R Function(String error) failure,
  }) =>
      failure(message);
}

/// Runs [body] and wraps the outcome in a [Result], mapping exceptions
/// to readable messages.
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Success(await body());
  } catch (e) {
    return Failure(readableError(e));
  }
}

/// Converts Supabase / Dart exceptions into user-facing text.
String readableError(Object e) {
  if (e is AuthException) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid_credentials')) {
      return 'Invalid credentials. Please check and try again.';
    }
    if (msg.contains('already registered') ||
        msg.contains('already exists')) {
      return 'An account already exists for this login.';
    }
    if (msg.contains('rate limit') || msg.contains('too many requests')) {
      return 'Too many attempts. Try again later.';
    }
    return e.message;
  }
  if (e is PostgrestException) {
    if (e.code == '42501' ||
        e.message.toLowerCase().contains('permission denied') ||
        e.message.toLowerCase().contains('row-level security')) {
      return 'You do not have permission to do this.';
    }
    if (e.code == '23505') {
      return 'A matching record already exists.';
    }
    if (e.code == 'PGRST116') {
      return 'Record not found.';
    }
    return e.message;
  }
  if (e is StorageException) {
    if (e.statusCode == '403' || e.statusCode == '401') {
      return 'You do not have permission to upload files here.';
    }
    return e.message;
  }
  if (e is FunctionException) {
    final details = e.details;
    if (details is Map && details['error'] != null) {
      return '${details['error']}';
    }
    return e.reasonPhrase ?? 'Server function error.';
  }

  final text = e.toString();
  final lower = text.toLowerCase();
  if (lower.contains('socketexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('connection')) {
    return 'Network error. Check your connection.';
  }
  return text.replaceFirst('Exception: ', '').replaceFirst('Bad state: ', '');
}
