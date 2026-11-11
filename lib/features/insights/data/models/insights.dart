import 'package:equatable/equatable.dart';

import '../../../auth/data/models/user_role.dart';

/// One leaderboard row (trainer or member).
class LeaderboardEntry extends Equatable {
  const LeaderboardEntry({
    required this.id,
    required this.name,
    required this.score,
    this.subtitle,
    this.gender = Gender.male,
    this.fatDelta,
    this.muscleDelta,
    this.weightDelta,
    this.sessions = 0,
    this.members = 0,
  });

  final String id;
  final String name;
  final String? subtitle;
  final Gender gender;

  /// Composite improvement score (higher is better).
  final double score;

  /// Body fat % change since first entry (negative is good).
  final double? fatDelta;

  /// Muscle mass kg change since first entry (positive is good).
  final double? muscleDelta;
  final double? weightDelta;
  final int sessions;

  /// For trainers: number of members.
  final int members;

  @override
  List<Object?> get props => [id, score, fatDelta, muscleDelta, sessions];
}

/// Aggregated KPIs for one branch (or all branches when [branchId] is null).
class BranchInsights extends Equatable {
  const BranchInsights({
    required this.branchId,
    required this.branchName,
    this.trainers = 0,
    this.assistants = 0,
    this.members = 0,
    this.oneToOneMembers = 0,
    this.groupMembers = 0,
    this.sessionsThisWeek = 0,
    this.completedThisMonth = 0,
    this.bookedHoursThisWeek = 0,
    this.breaksToday = 0,
    this.breakMinutesToday = 0,
    this.pendingRequests = 0,
    this.avgFatDelta,
    this.avgMuscleDelta,
    this.trainerBoard = const [],
    this.memberBoard = const [],
    this.branches = const [],
    this.weeklySessions = const [],
  });

  final String? branchId;
  final String branchName;
  final int trainers;
  final int assistants;
  final int members;
  final int oneToOneMembers;
  final int groupMembers;
  final int sessionsThisWeek;
  final int completedThisMonth;
  final int bookedHoursThisWeek;
  final int breaksToday;
  final int breakMinutesToday;
  final int pendingRequests;
  final double? avgFatDelta;
  final double? avgMuscleDelta;
  final List<LeaderboardEntry> trainerBoard;
  final List<LeaderboardEntry> memberBoard;

  /// Per-branch breakdown (director view).
  final List<BranchInsights> branches;

  /// Sessions per day for the current week (Mon..Sun).
  final List<int> weeklySessions;

  @override
  List<Object?> get props => [
    branchId,
    members,
    trainers,
    sessionsThisWeek,
    completedThisMonth,
    pendingRequests,
    trainerBoard,
    memberBoard,
    branches,
  ];
}
