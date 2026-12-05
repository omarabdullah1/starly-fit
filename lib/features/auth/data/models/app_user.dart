import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_x.dart';
import '../../../../core/utils/date_x.dart';
import 'user_role.dart';

/// Three official shift windows for trainers and crew.
enum ShiftType {
  morning('morning', 'Morning', 6, 15),
  evening1('evening_1', 'Evening 1', 11, 20),
  evening2('evening_2', 'Evening 2', 15, 24);

  const ShiftType(this.key, this.label, this.minHour, this.maxHour);

  final String key;
  final String label;

  /// Inclusive earliest start hour (0-23).
  final int minHour;

  /// Inclusive latest end hour (1-24).
  final int maxHour;

  String get rangeLabel => '${DateX.hourLabel(minHour)} – ${DateX.hourLabel(maxHour)}';

  static ShiftType fromKey(String? key) =>
      ShiftType.values.firstWhere((s) => s.key == key, orElse: () => ShiftType.morning);

  /// Infers the best-fitting shift for legacy schedules.
  static ShiftType infer(int startHour, int endHour) {
    if (startHour >= 15 || endHour > 20) return ShiftType.evening2;
    if (startHour >= 11 || endHour > 15) return ShiftType.evening1;
    return ShiftType.morning;
  }
}

/// Weekly working hours of a trainer (or any crew member).
class WorkSchedule extends Equatable {
  const WorkSchedule({
    this.days = const [1, 2, 3, 4, 6, 7],
    this.shiftType = ShiftType.morning,
    this.startHour = 6,
    this.endHour = 15,
  });

  /// ISO weekdays (1 = Monday ... 7 = Sunday).
  final List<int> days;

  /// Shift category (Morning 6-15, Evening1 11-20, Evening2 15-24).
  final ShiftType shiftType;

  /// First working hour (inclusive), within [shiftType.minHour]..[shiftType.maxHour - 1].
  final int startHour;

  /// End hour (exclusive), within [startHour + 1]..[shiftType.maxHour].
  final int endHour;

  bool worksOn(DateTime d) => days.contains(d.weekday);

  List<int> get hours => [for (var h = startHour; h < endHour; h++) h];

  factory WorkSchedule.fromMap(Map<String, dynamic> m) {
    final start = SbX.optInt(m, 'startHour', 'start_hour') ?? 6;
    final end = SbX.optInt(m, 'endHour', 'end_hour') ?? 15;
    final shiftRaw = SbX.optStr(m, 'shiftType', 'shift_type');
    final shift = shiftRaw != null ? ShiftType.fromKey(shiftRaw) : ShiftType.infer(start, end);
    return WorkSchedule(
      days: m['days'] == null ? const [1, 2, 3, 4, 6, 7] : SbX.intList(m, 'days'),
      shiftType: shift,
      startHour: start,
      endHour: end,
    );
  }

  Map<String, dynamic> toMap() => {
        'days': days,
        'shiftType': shiftType.key,
        'startHour': startHour,
        'endHour': endHour,
      };

  WorkSchedule copyWith({
    List<int>? days,
    ShiftType? shiftType,
    int? startHour,
    int? endHour,
  }) =>
      WorkSchedule(
        days: days ?? this.days,
        shiftType: shiftType ?? this.shiftType,
        startHour: startHour ?? this.startHour,
        endHour: endHour ?? this.endHour,
      );

  @override
  List<Object?> get props => [days, shiftType, startHour, endHour];
}

/// Permissions a Fitness Manager grants to an Assistant.
class AssistantPermissions extends Equatable {
  const AssistantPermissions({
    this.finalApproveOffDay = false,
    this.delegateBreakApprover = false,
    this.approveMemberTransfer = false,
    this.distributeTargets = false,
    this.transferAuthFrom,
    this.transferAuthTo,
  });

  /// Full authority: assistant approval of an off-day booking request is
  /// final (no manager approval needed).
  final bool finalApproveOffDay;

  /// Assistant may appoint a trainer to approve other trainers' breaks.
  final bool delegateBreakApprover;

  /// Assistant may approve transferring a member from one trainer to another.
  final bool approveMemberTransfer;

  /// Assistant may propose monthly target distributions (pending manager confirmation).
  final bool distributeTargets;

  /// Optional start day (`yyyy-MM-dd`) for temporary / dated transfer authority.
  final String? transferAuthFrom;

  /// Optional end day (`yyyy-MM-dd`) for temporary / dated transfer authority.
  final String? transferAuthTo;

  bool canApproveTransferOn(DateTime day) {
    if (!approveMemberTransfer) return false;
    final k = DateX.dayKey(day);
    if (transferAuthFrom != null && k.compareTo(transferAuthFrom!) < 0) return false;
    if (transferAuthTo != null && k.compareTo(transferAuthTo!) > 0) return false;
    return true;
  }

  factory AssistantPermissions.fromMap(Map<String, dynamic> m) => AssistantPermissions(
        finalApproveOffDay: SbX.boolVal(m, 'finalApproveOffDay', 'final_approve_off_day'),
        delegateBreakApprover:
            SbX.boolVal(m, 'delegateBreakApprover', 'delegate_break_approver'),
        approveMemberTransfer:
            SbX.boolVal(m, 'approveMemberTransfer', 'approve_member_transfer'),
        distributeTargets: SbX.boolVal(m, 'distributeTargets', 'distribute_targets'),
        transferAuthFrom: SbX.optStr(m, 'transferAuthFrom', 'transfer_auth_from'),
        transferAuthTo: SbX.optStr(m, 'transferAuthTo', 'transfer_auth_to'),
      );

  Map<String, dynamic> toMap() => SbX.compact({
        'finalApproveOffDay': finalApproveOffDay,
        'delegateBreakApprover': delegateBreakApprover,
        'approveMemberTransfer': approveMemberTransfer,
        'distributeTargets': distributeTargets,
        'transferAuthFrom': transferAuthFrom,
        'transferAuthTo': transferAuthTo,
      });

  AssistantPermissions copyWith({
    bool? finalApproveOffDay,
    bool? delegateBreakApprover,
    bool? approveMemberTransfer,
    bool? distributeTargets,
    String? transferAuthFrom,
    String? transferAuthTo,
    bool clearTransferDates = false,
  }) =>
      AssistantPermissions(
        finalApproveOffDay: finalApproveOffDay ?? this.finalApproveOffDay,
        delegateBreakApprover: delegateBreakApprover ?? this.delegateBreakApprover,
        approveMemberTransfer: approveMemberTransfer ?? this.approveMemberTransfer,
        distributeTargets: distributeTargets ?? this.distributeTargets,
        transferAuthFrom:
            clearTransferDates ? null : (transferAuthFrom ?? this.transferAuthFrom),
        transferAuthTo:
            clearTransferDates ? null : (transferAuthTo ?? this.transferAuthTo),
      );

  @override
  List<Object?> get props => [
        finalApproveOffDay,
        delegateBreakApprover,
        approveMemberTransfer,
        distributeTargets,
        transferAuthFrom,
        transferAuthTo,
      ];
}

/// Profile row stored in `public.users` for every account.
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
    this.discount15Unlocked = false,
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

  /// Whether the Director has unlocked the 15% discount tier for this trainer.
  final bool discount15Unlocked;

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

  factory AppUser.fromRow(Map<String, dynamic> row) =>
      AppUser.fromMap(SbX.str(row, 'id', 'uid'), row);

  factory AppUser.fromMap(String uid, Map<String, dynamic> m) => AppUser(
        uid: uid,
        role: UserRole.fromKey(SbX.optStr(m, 'role')),
        name: SbX.str(m, 'name', null, 'Unknown'),
        email: SbX.optStr(m, 'email'),
        phone: SbX.optStr(m, 'phone'),
        gender: Gender.fromKey(SbX.optStr(m, 'gender')),
        branchId: SbX.optStr(m, 'branchId', 'branch_id'),
        managerId: SbX.optStr(m, 'managerId', 'manager_id'),
        clientId: SbX.optStr(m, 'clientId', 'client_id'),
        trainerId: SbX.optStr(m, 'trainerId', 'trainer_id'),
        active: SbX.boolVal(m, 'active', null, true),
        schedule: WorkSchedule.fromMap(SbX.jsonMap(m, 'schedule')),
        coverTrainerIds: SbX.strList(m, 'coverTrainerIds', 'cover_trainer_ids'),
        offDates: SbX.strList(m, 'offDates', 'off_dates'),
        breakSplits: SbX.intVal(m, 'breakSplits', 'break_splits', 3),
        breakMinutesPerDay:
            SbX.intVal(m, 'breakMinutesPerDay', 'break_minutes_per_day', 60),
        discount15Unlocked: SbX.boolVal(
          m,
          'discount15Unlocked',
          'discount15_unlocked',
        ),
        permissions: AssistantPermissions.fromMap(SbX.jsonMap(m, 'permissions')),
        createdAt: SbX.ts(SbX.pick(m, 'createdAt', 'created_at')),
      );

  Map<String, dynamic> toRow() => {
        'id': uid,
        'role': role.key,
        'name': name,
        'email': email,
        'phone': phone,
        'gender': gender.key,
        'branch_id': branchId,
        'manager_id': managerId,
        'client_id': clientId,
        'trainer_id': trainerId,
        'active': active,
        if (role.isCrew) 'schedule': schedule.toMap(),
        if (role.isCrew) 'cover_trainer_ids': coverTrainerIds,
        if (role.isCrew) 'off_dates': offDates,
        if (role.isCrew) 'break_splits': breakSplits,
        if (role.isCrew) 'break_minutes_per_day': breakMinutesPerDay,
        if (role.isTrainer) 'discount15_unlocked': discount15Unlocked,
        if (role.isAssistant) 'permissions': permissions.toMap(),
        if (createdAt != null) 'created_at': SbX.iso(createdAt),
      };

  /// Whether this crew member is off on [day] (weekly off day or off date).
  bool isOffOn(DateTime day, String dayKey) =>
      !schedule.worksOn(day) || offDates.contains(dayKey);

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
    bool? discount15Unlocked,
    AssistantPermissions? permissions,
  }) =>
      AppUser(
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
        discount15Unlocked: discount15Unlocked ?? this.discount15Unlocked,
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
        discount15Unlocked,
        permissions,
      ];
}
