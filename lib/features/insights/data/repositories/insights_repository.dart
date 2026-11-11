import '../../../../core/utils/result.dart';
import '../models/insights.dart';

/// Contract for branch / organization analytics.
abstract interface class InsightsRepository {
  /// KPIs + leaderboards for [branchId]; `null` aggregates every branch and
  /// includes a per-branch breakdown.
  Future<Result<BranchInsights>> load({String? branchId});
}
