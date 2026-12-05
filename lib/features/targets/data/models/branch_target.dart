import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_x.dart';

/// Chronological event recorded on a monthly [BranchTarget].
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
        action: SbX.str(m, 'action'),
        summary: SbX.str(m, 'summary'),
        actorId: SbX.str(m, 'actorId', 'actor_id'),
        actorName: SbX.str(m, 'actorName', 'actor_name'),
        actorRole: SbX.str(m, 'actorRole', 'actor_role'),
        at: SbX.ts(SbX.pick(m, 'at')) ?? DateTime.now(),
        subjectId: SbX.optStr(m, 'subjectId', 'subject_id'),
        amount: SbX.optDbl(m, 'amount'),
      );

  Map<String, dynamic> toMap() => SbX.compact({
        'action': action,
        'summary': summary,
        'actorId': actorId,
        'actorName': actorName,
        'actorRole': actorRole,
        'at': SbX.iso(at),
        'subjectId': subjectId,
        'amount': amount,
      });

  @override
  List<Object?> get props => [action, summary, actorId, at, subjectId, amount];
}

/// Monthly branch revenue target stored in `public.targets`.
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
  double get remainingToDistribute =>
      (totalTarget - distributedTotal).clamp(0, double.infinity);
  double get achievedTotal => trainerAchieved.values.fold(0.0, (a, b) => a + b);
  double get remainingBranchTarget =>
      (totalTarget - achievedTotal).clamp(0, double.infinity);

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

  factory BranchTarget.fromRow(Map<String, dynamic> row) =>
      BranchTarget.fromMap(SbX.str(row, 'id'), row);

  factory BranchTarget.fromMap(String id, Map<String, dynamic> m) {
    Map<String, double> parseDoubles(dynamic raw) {
      final out = <String, double>{};
      if (raw is Map) {
        for (final e in raw.entries) {
          final v = (e.value as num?)?.toDouble();
          if (v != null) out[e.key.toString()] = v;
        }
      }
      return out;
    }

    final rawEvents = SbX.pick(m, 'events');
    final parsedEvents = rawEvents is List
        ? rawEvents
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => TargetEvent.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : <TargetEvent>[];
    parsedEvents.sort((a, b) => b.at.compareTo(a.at));

    return BranchTarget(
      id: id,
      branchId: SbX.str(m, 'branchId', 'branch_id'),
      branchName: SbX.str(m, 'branchName', 'branch_name', 'Branch'),
      year: SbX.intVal(m, 'year', null, DateTime.now().year),
      month: SbX.intVal(m, 'month', null, DateTime.now().month),
      totalTarget: SbX.dbl(m, 'totalTarget', 'total_target'),
      trainerTargets: parseDoubles(SbX.pick(m, 'trainerTargets', 'trainer_targets')),
      trainerAchieved: parseDoubles(
        SbX.pick(m, 'trainerAchieved', 'trainer_achieved'),
      ),
      trainerNames: SbX.strMap(m, 'trainerNames', 'trainer_names'),
      distributionStatus: SbX.optStr(
        m,
        'distributionStatus',
        'distribution_status',
      ),
      pendingTrainerTargets: parseDoubles(
        SbX.pick(m, 'pendingTrainerTargets', 'pending_trainer_targets'),
      ),
      pendingById: SbX.optStr(m, 'pendingById', 'pending_by_id'),
      pendingByName: SbX.optStr(m, 'pendingByName', 'pending_by_name'),
      pendingAt: SbX.ts(SbX.pick(m, 'pendingAt', 'pending_at')),
      distributionNote: SbX.optStr(m, 'distributionNote', 'distribution_note'),
      events: parsedEvents,
      updatedById: SbX.optStr(m, 'updatedById', 'updated_by_id'),
      updatedByName: SbX.optStr(m, 'updatedByName', 'updated_by_name'),
      updatedAt: SbX.ts(SbX.pick(m, 'updatedAt', 'updated_at')),
    );
  }

  Map<String, dynamic> toRow() => {
        'id': id,
        'branch_id': branchId,
        'branch_name': branchName,
        'year': year,
        'month': month,
        'total_target': totalTarget,
        'trainer_targets': trainerTargets,
        'trainer_achieved': trainerAchieved,
        'trainer_names': trainerNames,
        if (distributionStatus != null) 'distribution_status': distributionStatus,
        if (pendingTrainerTargets.isNotEmpty)
          'pending_trainer_targets': pendingTrainerTargets,
        if (pendingById != null) 'pending_by_id': pendingById,
        if (pendingByName != null) 'pending_by_name': pendingByName,
        if (pendingAt != null) 'pending_at': SbX.iso(pendingAt),
        if (distributionNote != null) 'distribution_note': distributionNote,
        'events': events.map((e) => e.toMap()).toList(),
        'updated_by_id': updatedById,
        'updated_by_name': updatedByName,
        'updated_at': SbX.iso(DateTime.now()),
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

  factory TrainerComment.fromRow(Map<String, dynamic> m) => TrainerComment(
        id: SbX.str(m, 'id'),
        branchId: SbX.str(m, 'branchId', 'branch_id'),
        trainerId: SbX.str(m, 'trainerId', 'trainer_id'),
        authorId: SbX.str(m, 'authorId', 'author_id'),
        authorName: SbX.str(m, 'authorName', 'author_name'),
        authorRole: SbX.str(m, 'authorRole', 'author_role'),
        text: SbX.str(m, 'text'),
        read: SbX.boolVal(m, 'read'),
        createdAt: SbX.ts(SbX.pick(m, 'createdAt', 'created_at')) ?? DateTime.now(),
      );

  Map<String, dynamic> toRow() => {
        'branch_id': branchId,
        'trainer_id': trainerId,
        'author_id': authorId,
        'author_name': authorName,
        'author_role': authorRole,
        'text': text.trim(),
        'read': read,
        'created_at': SbX.iso(createdAt),
      };

  @override
  List<Object?> get props => [id, trainerId, text, read, createdAt];
}
