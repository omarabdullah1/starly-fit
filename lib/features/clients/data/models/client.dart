import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';
import '../../../auth/data/models/user_role.dart';

/// How a member trains with their coach.
enum TrainingType {
  oneToOne('one_to_one', '1 : 1', 'One to One'),
  group('group', 'GROUP', 'Group');

  const TrainingType(this.key, this.short, this.label);

  final String key;
  final String short;
  final String label;

  /// Max members per slot.
  int get capacity => this == TrainingType.group ? groupCapacity : 1;

  static const int groupCapacity = 5;

  static TrainingType fromKey(String? key) =>
      key == TrainingType.group.key ? TrainingType.group : TrainingType.oneToOne;
}

/// Member (gym client) record at `clients/{id}`.
class Client extends Equatable {
  const Client({
    required this.id,
    required this.name,
    required this.phone,
    required this.trainerId,
    required this.branchId,
    this.trainerName,
    this.age,
    this.gender = Gender.male,
    this.heightCm,
    this.weightKg,
    this.bmi,
    this.bodyFatPct,
    this.muscleMassKg,
    this.trainingType = TrainingType.oneToOne,
    this.goal,
    this.medicalNotes,
    this.authUid,
    this.hasPin = false,
    this.xp = 0,
    this.sessionsCompleted = 0,
    this.metricsCount = 0,
    this.lastMetricAt,
    this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final String trainerId;
  final String? trainerName;
  final String branchId;
  final int? age;
  final Gender gender;

  // Latest body snapshot (denormalized from the newest metric entry).
  final double? heightCm;
  final double? weightKg;
  final double? bmi;
  final double? bodyFatPct;
  final double? muscleMassKg;

  final TrainingType trainingType;
  final String? goal;
  final String? medicalNotes;

  /// Firebase Auth uid of the member login (set once a PIN is generated).
  final String? authUid;
  final bool hasPin;

  // Gamification.
  final int xp;
  final int sessionsCompleted;
  final int metricsCount;
  final DateTime? lastMetricAt;
  final DateTime? createdAt;

  static const int xpPerLevel = 500;
  static const int xpPerSession = 50;
  static const int xpPerMetric = 20;

  int get level => xp ~/ xpPerLevel + 1;
  int get xpInLevel => xp % xpPerLevel;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory Client.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return Client(
      id: doc.id,
      name: FsX.str(m['name'], 'Member'),
      phone: FsX.str(m['phone']),
      trainerId: FsX.str(m['trainerId']),
      trainerName: FsX.strOrNull(m['trainerName']),
      branchId: FsX.str(m['branchId']),
      age: FsX.integer(m['age']),
      gender: Gender.fromKey(m['gender'] as String?),
      heightCm: FsX.dbl(m['heightCm']),
      weightKg: FsX.dbl(m['weightKg']),
      bmi: FsX.dbl(m['bmi']),
      bodyFatPct: FsX.dbl(m['bodyFatPct']),
      muscleMassKg: FsX.dbl(m['muscleMassKg']),
      trainingType: TrainingType.fromKey(m['trainingType'] as String?),
      goal: FsX.strOrNull(m['goal']),
      medicalNotes: FsX.strOrNull(m['medicalNotes']),
      authUid: FsX.strOrNull(m['authUid']),
      hasPin: FsX.boolean(m['hasPin']),
      xp: FsX.integer(m['xp']) ?? 0,
      sessionsCompleted: FsX.integer(m['sessionsCompleted']) ?? 0,
      metricsCount: FsX.integer(m['metricsCount']) ?? 0,
      lastMetricAt: FsX.date(m['lastMetricAt']),
      createdAt: FsX.date(m['createdAt']),
    );
  }

  /// Fields editable from the member form.
  Map<String, dynamic> toProfileMap() => {
    'name': name,
    'phone': phone,
    'trainerId': trainerId,
    'trainerName': trainerName,
    'branchId': branchId,
    'age': age,
    'gender': gender.key,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'bmi': bmi,
    'bodyFatPct': bodyFatPct,
    'muscleMassKg': muscleMassKg,
    'trainingType': trainingType.key,
    'goal': goal,
    'medicalNotes': medicalNotes,
  };

  @override
  List<Object?> get props => [
    id,
    name,
    phone,
    trainerId,
    trainerName,
    branchId,
    age,
    gender,
    heightCm,
    weightKg,
    bmi,
    bodyFatPct,
    muscleMassKg,
    trainingType,
    goal,
    medicalNotes,
    authUid,
    hasPin,
    xp,
    sessionsCompleted,
    metricsCount,
    lastMetricAt,
  ];
}
