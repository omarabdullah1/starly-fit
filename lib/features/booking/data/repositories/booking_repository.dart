import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import '../models/training_session.dart';

/// Contract for trainer hour-slot bookings.
abstract interface class BookingRepository {
  /// Sessions of [trainerId] between two day keys (inclusive).
  Stream<List<TrainingSession>> watchTrainerRange(String trainerId, String fromDay, String toDay);

  /// The slot of [trainerId] at [dayKey] / [hour], if any.
  Future<TrainingSession?> getSlot(String trainerId, String dayKey, int hour);

  /// Every session of [trainerId] (history).
  Stream<List<TrainingSession>> watchTrainerSessions(String trainerId);

  /// All sessions a member holds a spot in.
  Stream<List<TrainingSession>> watchClientSessions(String clientId);

  /// Branch sessions between two day keys (insights / assistant views).
  Future<List<TrainingSession>> fetchBranchRange(String? branchId, String fromDay, String toDay);

  /// Books [client] into [trainer]'s hour. The first booker sets the slot type.
  Future<Result<void>> book({
    required AppUser trainer,
    required Client client,
    required String dayKey,
    required int hour,
    required TrainingType type,
  });

  /// Removes [clientId] from the session; empty sessions free the hour.
  Future<Result<void>> cancel(TrainingSession session, String clientId);

  /// Marks the session done and awards XP to the members who attended.
  Future<Result<void>> complete(TrainingSession session, List<String> attendedIds);
}
