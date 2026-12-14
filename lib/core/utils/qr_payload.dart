/// Encodes and parses GYMICS QR codes for coach join & member check-in.
abstract final class QrPayload {
  static String coachJoin({
    required String trainerId,
    required String branchId,
    String? trainerName,
  }) => Uri(
    scheme: 'gymics',
    host: 'join',
    queryParameters: {
      'trainerId': trainerId,
      'branchId': branchId,
      if (trainerName != null && trainerName.trim().isNotEmpty) 'name': trainerName.trim(),
    },
  ).toString();

  static String memberPass(String clientId) => 'gymics://member?clientId=$clientId';

  static String crewJoin({
    required String branchId,
    required String inviterId,
    String? branchName,
    String? inviterName,
  }) => Uri(
    scheme: 'gymics',
    host: 'crew-join',
    queryParameters: {
      'branchId': branchId,
      'inviterId': inviterId,
      if (branchName != null && branchName.trim().isNotEmpty) 'branchName': branchName.trim(),
      if (inviterName != null && inviterName.trim().isNotEmpty) 'inviterName': inviterName.trim(),
    },
  ).toString();

  static ({String branchId, String inviterId, String? branchName, String? inviterName})?
  parseCrewJoin(String raw) {
    final trimmed = raw.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme == 'gymics' && uri.host == 'crew-join') {
      final bid = uri.queryParameters['branchId']?.trim() ?? '';
      final iid = uri.queryParameters['inviterId']?.trim() ?? '';
      final bName = uri.queryParameters['branchName']?.trim();
      final iName = uri.queryParameters['inviterName']?.trim();
      if (bid.isNotEmpty) {
        return (
          branchId: bid,
          inviterId: iid,
          branchName: (bName == null || bName.isEmpty) ? null : bName,
          inviterName: (iName == null || iName.isEmpty) ? null : iName,
        );
      }
    }
    return null;
  }

  static ({String trainerId, String branchId, String? trainerName})? parseCoachJoin(String raw) {
    final trimmed = raw.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme == 'gymics' && uri.host == 'join') {
      final tid = uri.queryParameters['trainerId']?.trim() ?? '';
      final bid = uri.queryParameters['branchId']?.trim() ?? '';
      final name = uri.queryParameters['name']?.trim();
      if (tid.isNotEmpty) {
        return (
          trainerId: tid,
          branchId: bid,
          trainerName: (name == null || name.isEmpty) ? null : name,
        );
      }
    }
    if (trimmed.startsWith('join:')) {
      final parts = trimmed.split(':');
      if (parts.length >= 3 && parts[2].isNotEmpty) {
        return (trainerId: parts[2], branchId: parts[1], trainerName: null);
      }
    }
    return null;
  }

  static String? parseMemberPass(String raw) {
    final trimmed = raw.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme == 'gymics' && uri.host == 'member') {
      final id = uri.queryParameters['clientId']?.trim() ?? '';
      return id.isEmpty ? null : id;
    }
    if (trimmed.startsWith('member:')) {
      final id = trimmed.substring('member:'.length).trim();
      return id.isEmpty ? null : id;
    }
    return null;
  }
}
