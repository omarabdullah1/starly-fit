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

/// Lifecycle state of a member's training subscription.
enum SubscriptionStatus {
  pendingActivation('pending_activation', 'Pending Activation'),
  active('active', 'Active'),
  expired('expired', 'Expired');

  const SubscriptionStatus(this.key, this.label);

  final String key;
  final String label;

  bool get isPending => this == SubscriptionStatus.pendingActivation;
  bool get isActive => this == SubscriptionStatus.active;

  static SubscriptionStatus fromKey(String? key) => switch (key) {
    'pending_activation' => SubscriptionStatus.pendingActivation,
    'expired' => SubscriptionStatus.expired,
    _ => SubscriptionStatus.active,
  };
}

/// Per-coach subscription snapshot stored inside `clients/{id}.coachPlans[trainerId]`.
class CoachSubscription extends Equatable {
  const CoachSubscription({
    required this.trainerId,
    this.trainerName,
    this.branchId,
    this.subscriptionStatus = SubscriptionStatus.active,
    this.trainingType = TrainingType.oneToOne,
    this.packageSessions = 0,
    this.remainingSessions = 0,
    this.packagePrice = 0,
    this.discountPct = 0,
    this.paidAmount = 0,
    this.paymentMethod,
    this.activatedAt,
  });

  final String trainerId;
  final String? trainerName;
  final String? branchId;
  final SubscriptionStatus subscriptionStatus;
  final TrainingType trainingType;
  final int packageSessions;
  final int remainingSessions;
  final double packagePrice;
  final int discountPct;
  final double paidAmount;
  final String? paymentMethod;
  final DateTime? activatedAt;

  bool get canBook =>
      subscriptionStatus.isActive && (packageSessions == 0 || remainingSessions > 0);

  factory CoachSubscription.fromMap(String trainerId, Map<String, dynamic> m) => CoachSubscription(
    trainerId: trainerId,
    trainerName: FsX.strOrNull(m['trainerName']),
    branchId: FsX.strOrNull(m['branchId']),
    subscriptionStatus: SubscriptionStatus.fromKey(m['subscriptionStatus'] as String?),
    trainingType: TrainingType.fromKey(m['trainingType'] as String?),
    packageSessions: FsX.integer(m['packageSessions']) ?? 0,
    remainingSessions: FsX.integer(m['remainingSessions']) ?? 0,
    packagePrice: FsX.dbl(m['packagePrice']) ?? 0,
    discountPct: FsX.integer(m['discountPct']) ?? 0,
    paidAmount: FsX.dbl(m['paidAmount']) ?? 0,
    paymentMethod: FsX.strOrNull(m['paymentMethod']),
    activatedAt: FsX.date(m['activatedAt']),
  );

  Map<String, dynamic> toMap() => FsX.compact({
    'trainerId': trainerId,
    'trainerName': trainerName,
    'branchId': branchId,
    'subscriptionStatus': subscriptionStatus.key,
    'trainingType': trainingType.key,
    'packageSessions': packageSessions,
    'remainingSessions': remainingSessions,
    'packagePrice': packagePrice,
    'discountPct': discountPct,
    'paidAmount': paidAmount,
    'paymentMethod': paymentMethod,
    'activatedAt': FsX.ts(activatedAt),
  });

  @override
  List<Object?> get props => [
    trainerId,
    trainerName,
    branchId,
    subscriptionStatus,
    trainingType,
    packageSessions,
    remainingSessions,
    packagePrice,
    discountPct,
    paidAmount,
    paymentMethod,
    activatedAt,
  ];
}

/// Member (gym client) record at `clients/{id}`.
class Client extends Equatable {
  const Client({
    required this.id,
    required this.name,
    required this.phone,
    required this.trainerId,
    required this.branchId,
    this.trainerIds = const [],
    this.coachPlans = const {},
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
    this.subscriptionStatus = SubscriptionStatus.active,
    this.packageSessions = 0,
    this.remainingSessions = 0,
    this.packagePrice = 0,
    this.discountPct = 0,
    this.paidAmount = 0,
    this.paymentMethod,
    this.qrToken,
    this.hasTransferRequest = false,
    this.pendingTransferReason,
    this.activatedAt,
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
  final List<String> trainerIds;
  final Map<String, CoachSubscription> coachPlans;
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

  /// Firebase Auth uid of the member login.
  final String? authUid;

  // Subscription & QR state (primary / fallback).
  final SubscriptionStatus subscriptionStatus;
  final int packageSessions;
  final int remainingSessions;
  final double packagePrice;
  final int discountPct;
  final double paidAmount;
  final String? paymentMethod;
  final String? qrToken;
  final DateTime? activatedAt;

  // Transfer alert state.
  final bool hasTransferRequest;
  final String? pendingTransferReason;

  // Gamification.
  final int xp;
  final int sessionsCompleted;
  final int metricsCount;
  final DateTime? lastMetricAt;
  final DateTime? createdAt;

  static const int xpPerLevel = 500;
  static const int xpPerSession = 50;
  static const int xpPerMetric = 20;

  bool get hasAccount => authUid != null && authUid!.isNotEmpty;

  /// All coaches associated with this member (active or legacy primary).
  List<String> get allTrainerIds {
    final set = <String>{
      ...trainerIds.where((e) => e.isNotEmpty),
      ...coachPlans.keys.where((e) => e.isNotEmpty),
      if (trainerId.isNotEmpty && subscriptionStatus.isActive) trainerId,
    };
    return set.toList();
  }

  /// Subscription details for a specific [tid] (falls back to top-level for legacy docs).
  CoachSubscription? planFor(String tid) {
    final p = coachPlans[tid];
    if (p != null) return p;
    if (tid == trainerId && tid.isNotEmpty) {
      return CoachSubscription(
        trainerId: trainerId,
        trainerName: trainerName,
        branchId: branchId,
        subscriptionStatus: subscriptionStatus,
        trainingType: trainingType,
        packageSessions: packageSessions,
        remainingSessions: remainingSessions,
        packagePrice: packagePrice,
        discountPct: discountPct,
        paidAmount: paidAmount,
        paymentMethod: paymentMethod,
        activatedAt: activatedAt,
      );
    }
    return null;
  }

  List<CoachSubscription> get allPlans {
    if (coachPlans.isNotEmpty) return coachPlans.values.toList();
    if (trainerId.isNotEmpty && subscriptionStatus.isActive) {
      return [planFor(trainerId)!];
    }
    return const [];
  }

  bool get canBook => subscriptionStatus.isActive && (packageSessions == 0 || remainingSessions > 0);

  bool canBookWith(String tid) {
    final p = planFor(tid);
    if (p != null) return p.canBook;
    return tid == trainerId && canBook;
  }

  int get level => xp ~/ xpPerLevel + 1;
  int get xpInLevel => xp % xpPerLevel;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory Client.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    final rawPlans = FsX.map(m['coachPlans']);
    final plans = <String, CoachSubscription>{};
    for (final entry in rawPlans.entries) {
      if (entry.value is Map) {
        plans[entry.key] = CoachSubscription.fromMap(
          entry.key,
          Map<String, dynamic>.from(entry.value as Map),
        );
      }
    }
    return Client(
      id: doc.id,
      name: FsX.str(m['name'], 'Member'),
      phone: FsX.str(m['phone']),
      trainerId: FsX.str(m['trainerId']),
      trainerName: FsX.strOrNull(m['trainerName']),
      trainerIds: FsX.strList(m['trainerIds']),
      coachPlans: plans,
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
      subscriptionStatus: SubscriptionStatus.fromKey(m['subscriptionStatus'] as String?),
      packageSessions: FsX.integer(m['packageSessions']) ?? 0,
      remainingSessions: FsX.integer(m['remainingSessions']) ?? 0,
      packagePrice: FsX.dbl(m['packagePrice']) ?? 0,
      discountPct: FsX.integer(m['discountPct']) ?? 0,
      paidAmount: FsX.dbl(m['paidAmount']) ?? 0,
      paymentMethod: FsX.strOrNull(m['paymentMethod']),
      qrToken: FsX.strOrNull(m['qrToken']) ?? doc.id,
      hasTransferRequest: FsX.boolean(m['hasTransferRequest']),
      pendingTransferReason: FsX.strOrNull(m['pendingTransferReason']),
      activatedAt: FsX.date(m['activatedAt']),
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
    trainerIds,
    coachPlans,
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
    subscriptionStatus,
    packageSessions,
    remainingSessions,
    packagePrice,
    discountPct,
    paidAmount,
    paymentMethod,
    qrToken,
    hasTransferRequest,
    pendingTransferReason,
    activatedAt,
    xp,
    sessionsCompleted,
    metricsCount,
    lastMetricAt,
  ];
}
