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
import '../../logic/member_home_cubit.dart';
import 'member_lobby_screen.dart';
import 'profile_screen.dart';

/// Member home: LOBBY · BOOK · PROGRESS · PROFILE.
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
                MemberLobbyScreen(onBook: () => setState(() => _index = 1)),
                const MemberBookingScreen(),
                const MemberProgressScreen(),
                const ProfileScreen(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: NeonBottomNav(
          index: _index,
          onTap: (i) => setState(() => _index = i),
          items: const [
            NeonNavItem(icon: Icons.grid_view_rounded, label: 'Lobby'),
            NeonNavItem(icon: Icons.calendar_month_rounded, label: 'Book'),
            NeonNavItem(icon: Icons.insights_rounded, label: 'Progress'),
            NeonNavItem(icon: Icons.person_rounded, label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
