import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_x.dart';

/// Trainer comment about a member, optionally tied to a session, stored in `public.client_notes`.
class ClientNote extends Equatable {
  const ClientNote({
    required this.id,
    required this.text,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    this.clientId = '',
    this.sessionId,
    this.sessionLabel,
  });

  final String id;
  final String clientId;
  final String text;
  final String authorId;
  final String authorName;
  final DateTime createdAt;
  final String? sessionId;

  /// Human readable session label, e.g. "Mon, 4 Nov · 10 AM".
  final String? sessionLabel;

  factory ClientNote.fromRow(Map<String, dynamic> m) => ClientNote(
        id: SbX.str(m, 'id'),
        clientId: SbX.str(m, 'clientId', 'client_id'),
        text: SbX.str(m, 'text'),
        authorId: SbX.str(m, 'authorId', 'author_id'),
        authorName: SbX.str(m, 'authorName', 'author_name', 'Coach'),
        createdAt: SbX.ts(SbX.pick(m, 'createdAt', 'created_at')) ?? DateTime.now(),
        sessionId: SbX.optStr(m, 'sessionId', 'session_id'),
        sessionLabel: SbX.optStr(m, 'sessionLabel', 'session_label'),
      );

  Map<String, dynamic> toRow({String? overrideClientId}) => SbX.compact({
        if ((overrideClientId ?? clientId).isNotEmpty)
          'client_id': overrideClientId ?? clientId,
        'text': text,
        'author_id': authorId,
        'author_name': authorName,
        'created_at': SbX.iso(createdAt),
        'session_id': sessionId,
        'session_label': sessionLabel,
      });

  @override
  List<Object?> get props => [
        id,
        clientId,
        text,
        authorId,
        authorName,
        createdAt,
        sessionId,
        sessionLabel,
      ];
}
