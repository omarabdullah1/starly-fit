import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/qr_payload.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/diamond_button.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/qr_scanner_sheet.dart';
import '../../data/models/client.dart';
import '../../logic/clients_cubit.dart';
import '../../logic/clients_state.dart';
import '../widgets/client_tile.dart';

/// Member roster (search + 1:1 / group filter). Trainers and branch crew
/// can register new members.
class ClientsScreen extends StatelessWidget {
  const ClientsScreen({super.key, this.standalone = false});

  final bool standalone;

  @override
  Widget build(BuildContext context) {
    if (!standalone) return const _ClientsView();
    return BlocProvider(
      create: (_) => getIt<ClientsCubit>(param1: getIt<SessionStore>().requireUser),
      child: const HudScaffold(title: 'Members', body: _ClientsView(showTitle: false)),
    );
  }
}

class _ClientsView extends StatelessWidget {
  const _ClientsView({this.showTitle = true});

  final bool showTitle;

  static const _filters = [null, TrainingType.oneToOne, TrainingType.group];

  @override
  Widget build(BuildContext context) {
    final viewer = getIt<SessionStore>().requireUser;
    final canAdd = !viewer.role.isDirector;
    return BlocBuilder<ClientsCubit, ClientsState>(
      builder: (context, state) {
        final cubit = context.read<ClientsCubit>();
        final q = state.query.trim().toLowerCase();
        final list = state.clients.where((c) {
          if (state.typeFilter != null) {
            final matchesType = viewer.role.isTrainer
                ? (c.planFor(viewer.uid)?.trainingType ?? c.trainingType) == state.typeFilter
                : (c.allPlans.isEmpty
                      ? c.trainingType == state.typeFilter
                      : c.allPlans.any((p) => p.trainingType == state.typeFilter));
            if (!matchesType) return false;
          }
          if (q.isEmpty) return true;
          return c.name.toLowerCase().contains(q) || c.phone.contains(q);
        }).toList();
        return Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 10.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showTitle) ...[
                        Row(
                          children: [
                            Text('MEMBERS', style: AppTypography.hudHeadline),
                            SizedBox(width: 10.w),
                            HudCounter(text: '${state.clients.length}'),
                            const Spacer(),
                            if (canAdd)
                              IconButton(
                                tooltip: 'Scan Member QR',
                                onPressed: () async {
                                  final raw = await scanQrCode(
                                    context,
                                    title: 'Scan Member QR',
                                    hint: 'Scan member QR to activate plan or confirm check-in.',
                                  );
                                  if (raw == null || !context.mounted) return;
                                  final cid = QrPayload.parseMemberPass(raw);
                                  if (cid == null) {
                                    showHudSnack(context, 'Invalid member QR code.', error: true);
                                    return;
                                  }
                                  context.push(AppRoutes.clientDetails(cid));
                                },
                                icon: const Icon(
                                  Icons.qr_code_scanner_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                      ],
                      TextField(
                        onChanged: cubit.search,
                        decoration: const InputDecoration(
                          hintText: 'SEARCH NAME OR PHONE',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      HudChipBar(
                        padding: EdgeInsets.zero,
                        options: const ['All', '1 : 1', 'Group'],
                        selected: _filters.indexOf(state.typeFilter),
                        onChanged: (i) => cubit.filter(_filters[i]),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.status.isLoading
                      ? const LoadingView()
                      : state.status == ViewStatus.failure
                      ? ErrorView(message: state.error ?? 'Failed to load')
                      : list.isEmpty
                      ? EmptyState(
                          icon: Icons.person_search_rounded,
                          title: state.clients.isEmpty ? 'No members yet' : 'No match',
                          message: state.clients.isEmpty && canAdd
                              ? 'Register your first member to start tracking progress.'
                              : null,
                          action: state.clients.isEmpty && canAdd ? 'Add member' : null,
                          onAction: () => context.push(AppRoutes.clientNew),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 140.h),
                          itemCount: list.length,
                          separatorBuilder: (_, _) => SizedBox(height: 8.h),
                          itemBuilder: (context, i) => ClientTile(
                            client: list[i],
                            showTrainer: !viewer.role.isTrainer,
                            forTrainerId: viewer.role.isTrainer ? viewer.uid : null,
                            onTap: () => context.push(AppRoutes.clientDetails(list[i].id)),
                          ).hudIn(i),
                        ),
                ),
              ],
            ),
            if (canAdd)
              Positioned(
                right: 28.w,
                bottom: standaloneBottom(context),
                child: DiamondButton(
                  icon: Icons.person_add_alt_1_rounded,
                  tooltip: 'Add member',
                  onPressed: () => context.push(AppRoutes.clientNew),
                ),
              ),
          ],
        );
      },
    );
  }

  double standaloneBottom(BuildContext context) => showTitle ? 110.h : 32.h;
}
