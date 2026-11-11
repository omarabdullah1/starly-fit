import '../../../../core/utils/result.dart';
import '../models/app_user.dart';

/// Contract for authentication operations.
abstract interface class AuthRepository {
  /// Crew (trainer / assistant / manager / director) email login.
  Future<Result<AppUser>> signInCrew({required String email, required String password});

  /// Member login with phone number + 6-digit PIN.
  Future<Result<AppUser>> signInMember({required String phone, required String pin});

  /// Returns the profile of a persisted Firebase session, if any.
  Future<AppUser?> restoreSession();

  /// Live profile updates for [uid].
  Stream<AppUser?> watchProfile(String uid);

  Future<void> signOut();

  /// Sends a password reset email to a crew account.
  Future<Result<void>> sendPasswordReset(String email);
}
