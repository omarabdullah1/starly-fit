import '../../../../core/utils/result.dart';
import '../../../clients/data/models/client.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';

/// Contract for authentication operations.
abstract interface class AuthRepository {
  /// Crew (trainer / assistant / manager / director) email login.
  Future<Result<AppUser>> signInCrew({required String email, required String password});

  /// Member login with phone number + password.
  Future<Result<AppUser>> signInMember({required String phone, required String password});

  /// Self-registration of a new member via a coach's QR code.
  Future<Result<AppUser>> registerMemberViaQr({
    required String trainerId,
    required String branchId,
    required String name,
    required String phone,
    required String password,
    required Gender gender,
    int? age,
    double? heightCm,
    double? weightKg,
    String? goal,
    TrainingType trainingType = TrainingType.oneToOne,
  });

  /// Self-registration of a new coach via a manager/director's QR code.
  /// Account stays inactive until approved by the branch Fitness Manager / Director.
  Future<Result<void>> registerCoachViaQr({
    required String branchId,
    required String inviterId,
    required String name,
    required String identifier,
    required String password,
    required Gender gender,
    String? phone,
    required WorkSchedule schedule,
  });

  /// Returns the profile of a persisted Supabase session, if any.
  Future<AppUser?> restoreSession();

  /// Live profile updates for [uid].
  Stream<AppUser?> watchProfile(String uid);

  Future<void> signOut();

  /// Sends a password reset email to a crew account.
  Future<Result<void>> sendPasswordReset(String email);
}
