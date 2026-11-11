import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../data/models/insights.dart';

part 'insights_state.freezed.dart';

@freezed
abstract class InsightsState with _$InsightsState {
  const factory InsightsState({
    @Default(ViewStatus.initial) ViewStatus status,
    BranchInsights? data,

    /// Director drill-down (null = all branches).
    String? branchId,
    String? error,
  }) = _InsightsState;
}
