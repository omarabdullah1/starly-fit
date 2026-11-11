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

  R when<R>({required R Function(T data) success, required R Function(String error) failure});

  bool get isSuccess => this is Success<T>;
}

class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;

  @override
  R when<R>({required R Function(T data) success, required R Function(String error) failure}) =>
      success(data);
}

class Failure<T> extends Result<T> {
  const Failure(this.message);

  final String message;

  @override
  R when<R>({required R Function(T data) success, required R Function(String error) failure}) =>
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

/// Converts Firebase / Dart exceptions into user-facing text.
String readableError(Object e) {
  final text = e.toString();
  // Firebase exceptions look like "[firebase_auth/wrong-password] message".
  final match = RegExp(r'\[(.+?)\]\s*(.*)').firstMatch(text);
  if (match != null) {
    final code = match.group(1)!.split('/').last;
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return 'Invalid credentials. Please check and try again.';
      case 'email-already-in-use':
        return 'An account already exists for this login.';
      case 'permission-denied':
        return 'You do not have permission to do this.';
      case 'network-request-failed':
      case 'unavailable':
        return 'Network error. Check your connection.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
    }
    final msg = match.group(2) ?? '';
    return msg.isEmpty ? code : msg;
  }
  return text.replaceFirst('Exception: ', '').replaceFirst('Bad state: ', '');
}
