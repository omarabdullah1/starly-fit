import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hud_background.dart';
import '../../../../core/widgets/neon_bottom_nav.dart';
import '../../../booking/logic/member_booking_cubit.dart';
import '../../../booking/ui/screens/member_booking_screen.dart';
import '../../../clients/ui/screens/member_progress_screen.dart';
import '../../../requests/logic/requests_cubit.dart';
import '../../../requests/logic/requests_state.dart';
import '../../../requests/ui/screens/requests_screen.dart';
import '../../logic/member_home_cubit.dart';
import 'member_lobby_screen.dart';
import 'profile_screen.dart';

/// Member home: LOBBY · BOOK · REQUESTS · PROGRESS · PROFILE.
class MemberShell extends StatefulWidget {
  const MemberShell({super.key});

  @override
  State<MemberShell> createState() => _MemberShellState();
}

class _MemberShellState extends State<MemberShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final session = getIt<SessionStore>();
    final member = session.user;
    if (member == null) return const SizedBox.shrink();

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<MemberHomeCubit>(param1: member)),
        BlocProvider(create: (_) => getIt<MemberBookingCubit>(param1: member)),
        BlocProvider(create: (_) => getIt<RequestsCubit>(param1: member)),
      ],
      child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true,
        body: HudBackground(
          child: SafeArea(
            bottom: false,
            child: IndexedStack(
              index: _index,
              children: [
                MemberLobbyScreen(
                  onBook: () => setState(() => _index = 1),
                  onRequests: () => setState(() => _index = 2),
                  onProgress: () => setState(() => _index = 3),
                ),
                const MemberBookingScreen(),
                const RequestsScreen(),
                const MemberProgressScreen(),
                const ProfileScreen(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: BlocBuilder<RequestsCubit, RequestsState>(
          builder: (context, _) => NeonBottomNav(
            index: _index,
            onTap: (i) => setState(() => _index = i),
            items: [
              const NeonNavItem(icon: Icons.grid_view_rounded, label: 'Lobby'),
              const NeonNavItem(icon: Icons.calendar_month_rounded, label: 'Book'),
              NeonNavItem(
                icon: Icons.inbox_rounded,
                label: 'Requests',
                badge: context.read<RequestsCubit>().actionable.length,
              ),
              const NeonNavItem(icon: Icons.insights_rounded, label: 'Progress'),
              const NeonNavItem(icon: Icons.person_rounded, label: 'Profile'),
            ],
          ),
        ),
      ),
    );
  }
}
