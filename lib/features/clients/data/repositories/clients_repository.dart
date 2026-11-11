import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../models/body_metric.dart';
import '../models/client.dart';
import '../models/client_note.dart';

/// Contract for member records, body metrics, notes and PIN logins.
abstract interface class ClientsRepository {
  Stream<List<Client>> watchTrainerClients(String trainerId);
  Stream<List<Client>> watchBranchClients(String branchId);
  Stream<List<Client>> watchAllClients();
  Stream<Client?> watchClient(String clientId);
  Future<List<Client>> fetchClients({String? branchId});

  Future<Result<String>> createClient(Client draft, AppUser actor);
  Future<Result<void>> updateClient(Client client);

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

  /// Creates (first time) or rotates the member login PIN. Returns the PIN.
  Future<Result<String>> generatePin(Client client);

  /// Reads the current PIN (crew only).
  Future<String?> readPin(String clientId);
}
