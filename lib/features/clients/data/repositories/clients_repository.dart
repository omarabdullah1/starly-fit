import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../models/body_metric.dart';
import '../models/client.dart';
import '../models/client_note.dart';
import '../models/subscription_package.dart';

/// Contract for member records, subscriptions, QR check-in, body metrics and notes.
abstract interface class ClientsRepository {
  Stream<List<Client>> watchTrainerClients(String trainerId);
  Stream<List<Client>> watchBranchClients(String branchId);
  Stream<List<Client>> watchAllClients();
  Stream<Client?> watchClient(String clientId);
  Future<List<Client>> fetchClients({String? branchId});

  Future<Result<String>> createClient(Client draft, AppUser actor, {String? initialPassword});
  Future<Result<void>> updateClient(Client client);

  /// Activates a pending or expired member subscription & records target revenue.
  Future<Result<void>> activateSubscription({
    required Client client,
    required AppUser actor,
    required int packageSessions,
    required TrainingType trainingType,
    required double packagePrice,
    required int discountPct,
    required PaymentMethod paymentMethod,
    String? trainerId,
    String? trainerName,
  });

  /// Confirms 1 attended session for [client] under [trainerId] (or actor's coach id).
  Future<Result<void>> confirmSessionCheckIn(Client client, AppUser actor, {String? trainerId});

  Stream<List<BodyMetric>> watchMetrics(String clientId);
  Future<List<BodyMetric>> fetchMetrics(String clientId);
  Future<Result<void>> saveMetric(
    String clientId,
    BodyMetric metric,
    AppUser actor, {
    bool isNew = true,
  });
  Future<Result<void>> deleteMetric(String clientId, String metricId);

  Stream<List<ClientNote>> watchNotes(String clientId);
  Future<Result<void>> addNote(String clientId, ClientNote note);
  Future<Result<void>> deleteNote(String clientId, String noteId);
}
