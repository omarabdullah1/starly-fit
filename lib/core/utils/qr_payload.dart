/// Encodes and parses GYMICS QR codes for coach join & member check-in.
abstract final class QrPayload {
  static String coachJoin({required String trainerId, required String branchId}) =>
      'gymics://join?trainerId=$trainerId&branchId=$branchId';

  static String memberPass(String clientId) => 'gymics://member?clientId=$clientId';

  static ({String trainerId, String branchId})? parseCoachJoin(String raw) {
    final trimmed = raw.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme == 'gymics' && uri.host == 'join') {
      final tid = uri.queryParameters['trainerId']?.trim() ?? '';
      final bid = uri.queryParameters['branchId']?.trim() ?? '';
      if (tid.isNotEmpty) return (trainerId: tid, branchId: bid);
    }
    // Fallback compact format: join:<branchId>:<trainerId> or just trainerId
    if (trimmed.startsWith('join:')) {
      final parts = trimmed.split(':');
      if (parts.length >= 3 && parts[2].isNotEmpty) {
        return (trainerId: parts[2], branchId: parts[1]);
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
