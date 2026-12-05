import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';

/// Chronological event recorded on a monthly [BranchTarget] document so every
/// target page clearly explains what happened during that month.
class TargetEvent extends Equatable {
  const TargetEvent({
    required this.action,
    required this.summary,
    required this.actorId,
    required this.actorName,
    required this.actorRole,
    required this.at,
    this.subjectId,
    this.amount,
  });

  final String action;
  final String summary;
  final String actorId;
  final String actorName;
  final String actorRole;
  final DateTime at;
  final String? subjectId;
  final double? amount;

  factory TargetEvent.fromMap(Map<String, dynamic> m) => TargetEvent(
    action: FsX.str(m['action']),
    summary: FsX.str(m['summary']),
    actorId: FsX.str(m['actorId']),
    actorName: FsX.str(m['actorName']),
    actorRole: FsX.str(m['actorRole']),
    at: FsX.date(m['at']) ?? DateTime.now(),
    subjectId: FsX.strOrNull(m['subjectId']),
    amount: FsX.dbl(m['amount']),
  );

  Map<String, dynamic> toMap() => FsX.compact({
    'action': action,
    'summary': summary,
    'actorId': actorId,
    'actorName': actorName,
    'actorRole': actorRole,
    'at': Timestamp.fromDate(at),
    'subjectId': subjectId,
    'amount': amount,
  });

  @override
  List<Object?> get props => [action, summary, actorId, at, subjectId, amount];
}

/// Monthly branch revenue target set by the Director and distributed by the
/// Fitness Manager (or permitted Assistant, pending Manager confirmation) across
/// trainers and assistants.
class BranchTarget extends Equatable {
  const BranchTarget({
    required this.id,
    required this.branchId,
    required this.branchName,
    required this.year,
    required this.month,
    this.totalTarget = 0,
    this.trainerTargets = const {},
    this.trainerAchieved = const {},
    this.trainerNames = const {},
    this.distributionStatus,
    this.pendingTrainerTargets = const {},
    this.pendingById,
    this.pendingByName,
    this.pendingAt,
    this.distributionNote,
    this.events = const [],
    this.updatedById,
    this.updatedByName,
    this.updatedAt,
  });

  final String id;
  final String branchId;
  final String branchName;
  final int year;
  final int month;

  /// Overall target set by the Director for this branch & month.
  final double totalTarget;

  /// Confirmed target allocated per crew uid (Trainers & Assistants).
  final Map<String, double> trainerTargets;

  /// Confirmed revenue collected per crew uid.
  final Map<String, double> trainerAchieved;

  final Map<String, String> trainerNames;

  /// `approved`, `pending_manager`, `rejected`, or null.
  final String? distributionStatus;

  /// Proposed target distribution submitted by an authorized Assistant awaiting
  /// Manager confirmation.
  final Map<String, double> pendingTrainerTargets;
  final String? pendingById;
  final String? pendingByName;
  final DateTime? pendingAt;
  final String? distributionNote;

  /// Chronological log of all target actions & revenue collections this month.
  final List<TargetEvent> events;

  final String? updatedById;
  final String? updatedByName;
  final DateTime? updatedAt;

  bool get hasPendingDistribution =>
      distributionStatus == 'pending_manager' && pendingTrainerTargets.isNotEmpty;

  double get distributedTotal => trainerTargets.values.fold(0.0, (a, b) => a + b);
  double get pendingDistributedTotal =>
      pendingTrainerTargets.values.fold(0.0, (a, b) => a + b);
  double get remainingToDistribute => (totalTarget - distributedTotal).clamp(0, double.infinity);
  double get achievedTotal => trainerAchieved.values.fold(0.0, (a, b) => a + b);
  double get remainingBranchTarget => (totalTarget - achievedTotal).clamp(0, double.infinity);

  double targetFor(String uid) => trainerTargets[uid] ?? 0;
  double pendingTargetFor(String uid) => pendingTrainerTargets[uid] ?? 0;
  double achievedFor(String uid) => trainerAchieved[uid] ?? 0;
  double remainingFor(String uid) =>
      (targetFor(uid) - achievedFor(uid)).clamp(0, double.infinity);

  List<TargetEvent> eventsFor(String uid) => events
      .where(
        (e) =>
            e.subjectId == uid ||
            e.actorId == uid ||
            e.action == 'branch_target' ||
            e.action == 'distributed' ||
            e.action == 'confirmed_distribution',
      )
      .toList();

  factory BranchTarget.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      BranchTarget.fromMap(doc.id, doc.data() ?? const {});

  factory BranchTarget.fromMap(String id, Map<String, dynamic> m) {
    Map<String, double> parseDoubles(dynamic raw) {
      final out = <String, double>{};
      if (raw is Map) {
        for (final e in raw.entries) {
          final v = FsX.dbl(e.value);
          if (v != null) out[e.key.toString()] = v;
        }
      }
      return out;
    }

    final rawEvents = m['events'];
    final parsedEvents = rawEvents is List
        ? rawEvents
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => TargetEvent.fromMap(Map<String, dynamic>.from(e)))
              .toList()
        : <TargetEvent>[];
    parsedEvents.sort((a, b) => b.at.compareTo(a.at));

    return BranchTarget(
      id: id,
      branchId: FsX.str(m['branchId']),
      branchName: FsX.str(m['branchName'], 'Branch'),
      year: FsX.integer(m['year']) ?? DateTime.now().year,
      month: FsX.integer(m['month']) ?? DateTime.now().month,
      totalTarget: FsX.dbl(m['totalTarget']) ?? 0,
      trainerTargets: parseDoubles(m['trainerTargets']),
      trainerAchieved: parseDoubles(m['trainerAchieved']),
      trainerNames: FsX.map(m['trainerNames']).map((k, v) => MapEntry(k, v.toString())),
      distributionStatus: FsX.strOrNull(m['distributionStatus']),
      pendingTrainerTargets: parseDoubles(m['pendingTrainerTargets']),
      pendingById: FsX.strOrNull(m['pendingById']),
      pendingByName: FsX.strOrNull(m['pendingByName']),
      pendingAt: FsX.date(m['pendingAt']),
      distributionNote: FsX.strOrNull(m['distributionNote']),
      events: parsedEvents,
      updatedById: FsX.strOrNull(m['updatedById']),
      updatedByName: FsX.strOrNull(m['updatedByName']),
      updatedAt: FsX.date(m['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'branchId': branchId,
    'branchName': branchName,
    'year': year,
    'month': month,
    'totalTarget': totalTarget,
    'trainerTargets': trainerTargets,
    'trainerAchieved': trainerAchieved,
    'trainerNames': trainerNames,
    if (distributionStatus != null) 'distributionStatus': distributionStatus,
    if (pendingTrainerTargets.isNotEmpty) 'pendingTrainerTargets': pendingTrainerTargets,
    if (pendingById != null) 'pendingById': pendingById,
    if (pendingByName != null) 'pendingByName': pendingByName,
    if (distributionNote != null) 'distributionNote': distributionNote,
    'updatedById': updatedById,
    'updatedByName': updatedByName,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  @override
  List<Object?> get props => [
    id,
    branchId,
    year,
    month,
    totalTarget,
    trainerTargets,
    trainerAchieved,
    trainerNames,
    distributionStatus,
    pendingTrainerTargets,
    events,
  ];
}

/// Direct comment / coaching note from Fitness Manager to a Trainer.
class TrainerComment extends Equatable {
  const TrainerComment({
    required this.id,
    required this.branchId,
    required this.trainerId,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.text,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final String branchId;
  final String trainerId;
  final String authorId;
  final String authorName;
  final String authorRole;
  final String text;
  final bool read;
  final DateTime createdAt;

  factory TrainerComment.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return TrainerComment(
      id: doc.id,
      branchId: FsX.str(m['branchId']),
      trainerId: FsX.str(m['trainerId']),
      authorId: FsX.str(m['authorId']),
      authorName: FsX.str(m['authorName']),
      authorRole: FsX.str(m['authorRole']),
      text: FsX.str(m['text']),
      read: FsX.boolean(m['read']),
      createdAt: FsX.date(m['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'branchId': branchId,
    'trainerId': trainerId,
    'authorId': authorId,
    'authorName': authorName,
    'authorRole': authorRole,
    'text': text.trim(),
    'read': read,
    'createdAt': FieldValue.serverTimestamp(),
  };

  @override
  List<Object?> get props => [id, trainerId, text, read, createdAt];
}
