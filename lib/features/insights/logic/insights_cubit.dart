import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../data/repositories/insights_repository.dart';
import 'insights_state.dart';

/// Loads KPIs + leaderboards. Directors can drill into any branch.
class InsightsCubit extends Cubit<InsightsState> {
  InsightsCubit(this._repository, {required AppUser viewer})
    : _viewer = viewer,
      super(InsightsState(branchId: viewer.role.isDirector ? null : viewer.branchId)) {
    load();
  }

  final InsightsRepository _repository;
  final AppUser _viewer;

  bool get canSwitchBranch => _viewer.role.isDirector;

  Future<void> load() async {
    emit(state.copyWith(status: ViewStatus.loading, error: null));
    final r = await _repository.load(branchId: state.branchId);
    r.when(
      success: (d) => emit(state.copyWith(status: ViewStatus.ready, data: d)),
      failure: (e) => emit(state.copyWith(status: ViewStatus.failure, error: e)),
    );
  }

  Future<void> selectBranch(String? branchId) async {
    if (!canSwitchBranch) return;
    emit(state.copyWith(branchId: branchId));
    await load();
  }
}
