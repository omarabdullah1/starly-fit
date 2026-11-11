import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';

/// Trainer comment about a member, optionally tied to a session, stored at
/// `clients/{clientId}/notes/{id}`.
class ClientNote extends Equatable {
  const ClientNote({
    required this.id,
    required this.text,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    this.sessionId,
    this.sessionLabel,
  });

  final String id;
  final String text;
  final String authorId;
  final String authorName;
  final DateTime createdAt;
  final String? sessionId;

  /// Human readable session label, e.g. "Mon, 4 Nov · 10 AM".
  final String? sessionLabel;

  factory ClientNote.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return ClientNote(
      id: doc.id,
      text: FsX.str(m['text']),
      authorId: FsX.str(m['authorId']),
      authorName: FsX.str(m['authorName'], 'Coach'),
      createdAt: FsX.date(m['createdAt']) ?? DateTime.now(),
      sessionId: FsX.strOrNull(m['sessionId']),
      sessionLabel: FsX.strOrNull(m['sessionLabel']),
    );
  }

  Map<String, dynamic> toMap() => {
    'text': text,
    'authorId': authorId,
    'authorName': authorName,
    'createdAt': Timestamp.fromDate(createdAt),
    'sessionId': sessionId,
    'sessionLabel': sessionLabel,
  };

  @override
  List<Object?> get props => [id, text, authorId, authorName, createdAt, sessionId, sessionLabel];
}
