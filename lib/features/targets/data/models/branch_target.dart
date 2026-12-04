import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';

/// Monthly branch revenue target set by the Director and distributed by the
/// Fitness Manager & Assistant across branch trainers.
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

  /// Target allocated per trainer uid by Manager / Assistant.
  final Map<String, double> trainerTargets;

  /// Confirmed revenue collected per trainer uid.
  final Map<String, double> trainerAchieved;

  final Map<String, String> trainerNames;
  final String? updatedById;
  final String? updatedByName;
  final DateTime? updatedAt;

  double get distributedTotal => trainerTargets.values.fold(0.0, (a, b) => a + b);
  double get remainingToDistribute => (totalTarget - distributedTotal).clamp(0, double.infinity);
  double get achievedTotal => trainerAchieved.values.fold(0.0, (a, b) => a + b);
  double get remainingBranchTarget => (totalTarget - achievedTotal).clamp(0, double.infinity);

  double targetFor(String trainerId) => trainerTargets[trainerId] ?? 0;
  double achievedFor(String trainerId) => trainerAchieved[trainerId] ?? 0;
  double remainingFor(String trainerId) =>
      (targetFor(trainerId) - achievedFor(trainerId)).clamp(0, double.infinity);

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
