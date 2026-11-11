import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';
import 'user_role.dart';

/// Weekly working hours of a trainer (or any crew member).
class WorkSchedule extends Equatable {
  const WorkSchedule({this.days = const [1, 2, 3, 4, 6, 7], this.startHour = 9, this.endHour = 17});

  /// ISO weekdays (1 = Monday ... 7 = Sunday).
  final List<int> days;

  /// First working hour (inclusive), 0-23.
  final int startHour;

  /// End hour (exclusive), 1-24. A 9 -> 17 shift has slots 9..16.
  final int endHour;

  bool worksOn(DateTime d) => days.contains(d.weekday);

  List<int> get hours => [for (var h = startHour; h < endHour; h++) h];

  factory WorkSchedule.fromMap(Map<String, dynamic> m) => WorkSchedule(
    days: m['days'] == null ? const [1, 2, 3, 4, 6, 7] : FsX.intList(m['days']),
    startHour: FsX.integer(m['startHour']) ?? 9,
    endHour: FsX.integer(m['endHour']) ?? 17,
  );

  Map<String, dynamic> toMap() => {'days': days, 'startHour': startHour, 'endHour': endHour};

  WorkSchedule copyWith({List<int>? days, int? startHour, int? endHour}) => WorkSchedule(
    days: days ?? this.days,
    startHour: startHour ?? this.startHour,
    endHour: endHour ?? this.endHour,
  );

  @override
  List<Object?> get props => [days, startHour, endHour];
}

/// Permissions a Fitness Manager grants to an Assistant.
class AssistantPermissions extends Equatable {
  const AssistantPermissions({this.finalApproveOffDay = false, this.delegateBreakApprover = false});

  /// Full authority: assistant approval of an off-day booking request is
  /// final (no manager approval needed).
  final bool finalApproveOffDay;

  /// Assistant may appoint a trainer to approve other trainers' breaks.
  final bool delegateBreakApprover;

  factory AssistantPermissions.fromMap(Map<String, dynamic> m) => AssistantPermissions(
    finalApproveOffDay: FsX.boolean(m['finalApproveOffDay']),
    delegateBreakApprover: FsX.boolean(m['delegateBreakApprover']),
  );

  Map<String, dynamic> toMap() => {
    'finalApproveOffDay': finalApproveOffDay,
    'delegateBreakApprover': delegateBreakApprover,
  };

  AssistantPermissions copyWith({bool? finalApproveOffDay, bool? delegateBreakApprover}) =>
      AssistantPermissions(
        finalApproveOffDay: finalApproveOffDay ?? this.finalApproveOffDay,
        delegateBreakApprover: delegateBreakApprover ?? this.delegateBreakApprover,
      );

  @override
  List<Object?> get props => [finalApproveOffDay, delegateBreakApprover];
}

/// Profile document stored at `users/{uid}` for every account.
class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    required this.role,
    required this.name,
    this.email,
    this.phone,
    this.gender = Gender.male,
    this.branchId,
    this.managerId,
    this.clientId,
    this.trainerId,
    this.active = true,
    this.schedule = const WorkSchedule(),
    this.coverTrainerIds = const [],
    this.offDates = const [],
    this.breakSplits = 3,
    this.breakMinutesPerDay = 60,
    this.permissions = const AssistantPermissions(),
    this.createdAt,
  });

  final String uid;
  final UserRole role;
  final String name;
  final String? email;
  final String? phone;
  final Gender gender;

  /// Branch this account belongs to (null for directors).
  final String? branchId;

  /// Manager of the branch (crew only).
  final String? managerId;

  /// For member accounts: linked `clients/{clientId}` record.
  final String? clientId;

  /// For member accounts: assigned trainer uid.
  final String? trainerId;

  final bool active;

  // ── Trainer settings ────────────────────────────────────────────
  final WorkSchedule schedule;

  /// Trainers allowed to cover this trainer on off days.
  final List<String> coverTrainerIds;

  /// Extra days off (`yyyy-MM-dd`) on top of weekly off days.
  final List<String> offDates;

  /// How many pieces the daily break hour is split into (3 or 4).
  final int breakSplits;
  final int breakMinutesPerDay;

  // ── Assistant settings ──────────────────────────────────────────
  final AssistantPermissions permissions;

  final DateTime? createdAt;

  int get minutesPerBreak => (breakMinutesPerDay / breakSplits).round();

  String get firstName => name.split(' ').first;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AppUser.fromMap(doc.id, doc.data() ?? const {});

  factory AppUser.fromMap(String uid, Map<String, dynamic> m) => AppUser(
    uid: uid,
    role: UserRole.fromKey(m['role'] as String?),
    name: FsX.str(m['name'], 'Unknown'),
    email: FsX.strOrNull(m['email']),
    phone: FsX.strOrNull(m['phone']),
    gender: Gender.fromKey(m['gender'] as String?),
    branchId: FsX.strOrNull(m['branchId']),
    managerId: FsX.strOrNull(m['managerId']),
    clientId: FsX.strOrNull(m['clientId']),
    trainerId: FsX.strOrNull(m['trainerId']),
    active: FsX.boolean(m['active'], true),
    schedule: WorkSchedule.fromMap(FsX.map(m['schedule'])),
    coverTrainerIds: FsX.strList(m['coverTrainerIds']),
    offDates: FsX.strList(m['offDates']),
    breakSplits: FsX.integer(m['breakSplits']) ?? 3,
    breakMinutesPerDay: FsX.integer(m['breakMinutesPerDay']) ?? 60,
    permissions: AssistantPermissions.fromMap(FsX.map(m['permissions'])),
    createdAt: FsX.date(m['createdAt']),
  );

  Map<String, dynamic> toMap() => {
    'role': role.key,
    'name': name,
    'email': email,
    'phone': phone,
    'gender': gender.key,
    'branchId': branchId,
    'managerId': managerId,
    'clientId': clientId,
    'trainerId': trainerId,
    'active': active,
    if (role.isCrew) 'schedule': schedule.toMap(),
    if (role.isCrew) 'coverTrainerIds': coverTrainerIds,
    if (role.isCrew) 'offDates': offDates,
    if (role.isCrew) 'breakSplits': breakSplits,
    if (role.isCrew) 'breakMinutesPerDay': breakMinutesPerDay,
    if (role.isAssistant) 'permissions': permissions.toMap(),
    'createdAt': FsX.ts(createdAt) ?? FieldValue.serverTimestamp(),
  };

  /// Whether this crew member is off on [day] (weekly off day or off date).
  bool isOffOn(DateTime day, String dayKey) => !schedule.worksOn(day) || offDates.contains(dayKey);

  AppUser copyWith({
    String? name,
    String? phone,
    Gender? gender,
    String? branchId,
    String? managerId,
    String? trainerId,
    bool? active,
    WorkSchedule? schedule,
    List<String>? coverTrainerIds,
    List<String>? offDates,
    int? breakSplits,
    AssistantPermissions? permissions,
  }) => AppUser(
    uid: uid,
    role: role,
    name: name ?? this.name,
    email: email,
    phone: phone ?? this.phone,
    gender: gender ?? this.gender,
    branchId: branchId ?? this.branchId,
    managerId: managerId ?? this.managerId,
    clientId: clientId,
    trainerId: trainerId ?? this.trainerId,
    active: active ?? this.active,
    schedule: schedule ?? this.schedule,
    coverTrainerIds: coverTrainerIds ?? this.coverTrainerIds,
    offDates: offDates ?? this.offDates,
    breakSplits: breakSplits ?? this.breakSplits,
    breakMinutesPerDay: breakMinutesPerDay,
    permissions: permissions ?? this.permissions,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [
    uid,
    role,
    name,
    email,
    phone,
    gender,
    branchId,
    managerId,
    clientId,
    trainerId,
    active,
    schedule,
    coverTrainerIds,
    offDates,
    breakSplits,
    breakMinutesPerDay,
    permissions,
  ];
}
