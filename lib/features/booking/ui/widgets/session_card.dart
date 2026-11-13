import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/models/client_note.dart';
import '../../../clients/data/repositories/clients_repository.dart';
import '../../data/models/training_session.dart';

/// Trainer view of one hour: members, attendance and per-session notes.
class SessionCard extends StatelessWidget {
  const SessionCard({
    super.key,
    required this.session,
    required this.onComplete,
    required this.onRemove,
    this.busy = false,
  });

  final TrainingSession session;
  final void Function(List<String> attended) onComplete;
  final void Function(String clientId) onRemove;
  final bool busy;

  bool get _done => session.status == SessionStatus.completed;

  @override
  Widget build(BuildContext context) {
    final isGroup = session.type == TrainingType.group;
    final started = !session.startAt.isAfter(DateTime.now());
    return HudCard(
      highlighted:
          !_done &&
          started &&
          session.startAt.add(const Duration(hours: 1)).isAfter(DateTime.now()),
      accent: _done ? AppColors.success : (isGroup ? AppColors.violet : AppColors.primary),
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 14.w, 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(DateX.hourRange(session.hour).toUpperCase(), style: AppTypography.hudTitle),
              const Spacer(),
              if (session.originalTrainerId != null) ...[
                const HudBadge(text: 'Cover', color: AppColors.warning),
                SizedBox(width: 6.w),
              ],
              if (session.isPending) ...[
                const HudBadge(
                  text: 'Pending',
                  color: AppColors.warning,
                  icon: Icons.hourglass_top_rounded,
                ),
                SizedBox(width: 6.w),
              ],
              HudBadge(
                text: isGroup ? 'Group ${session.clientIds.length}/${session.capacity}' : '1:1',
                color: isGroup ? AppColors.violet : AppColors.primary,
              ),
              if (_done) ...[
                SizedBox(width: 6.w),
                const HudBadge(text: 'Done', color: AppColors.success, icon: Icons.check_rounded),
              ],
            ],
          ),
          SizedBox(height: 10.h),
          for (final id in session.clientIds)
            _MemberRow(
              name:
                  '${session.clientNames[id] ?? 'Member'}'
                  '${session.pendingClientIds.contains(id) ? ' · awaiting approval' : ''}',
              attended: session.attendedIds.contains(id),
              onOpen: () => context.push(AppRoutes.clientDetails(id)),
              onNote: () => _addNote(context, id),
              onRemove: _done || started || session.pendingClientIds.contains(id)
                  ? null
                  : () => _confirmRemove(context, id),
            ),
          if (session.isPending)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(
                "Off-day cover held for the member. Waiting for the manager's final approval.",
                style: AppTypography.caption.copyWith(color: AppColors.warning),
              ),
            )
          else if (!_done) ...[
            SizedBox(height: 8.h),
            NeonButton(
              label: started ? 'Complete session' : 'Complete (early)',
              icon: Icons.task_alt_rounded,
              height: 40.h,
              loading: busy,
              variant: started ? NeonVariant.primary : NeonVariant.ghost,
              onPressed: () => _attendance(context),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, String id) async {
    final ok = await confirmHud(
      context,
      title: 'Remove member',
      message: 'Remove ${session.clientNames[id] ?? 'this member'} from this hour?',
      confirm: 'Remove',
      danger: true,
    );
    if (ok) onRemove(id);
  }

  Future<void> _attendance(BuildContext context) async {
    final selected = {...session.clientIds};
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 28.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ATTENDANCE', style: AppTypography.hudHeadline),
              Text(
                'Members who showed up earn +${Client.xpPerSession} XP',
                style: AppTypography.caption,
              ),
              SizedBox(height: 12.h),
              for (final id in session.clientIds)
                CheckboxListTile(
                  value: selected.contains(id),
                  onChanged: (v) =>
                      setSheet(() => v == true ? selected.add(id) : selected.remove(id)),
                  title: Text(session.clientNames[id] ?? 'Member', style: AppTypography.body),
                  activeColor: AppColors.primary,
                  checkColor: AppColors.onPrimary,
                  contentPadding: EdgeInsets.zero,
                ),
              SizedBox(height: 14.h),
              NeonButton(
                label: 'Confirm',
                onPressed: () => Navigator.pop(context, selected.toList()),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null) onComplete(result);
  }

  Future<void> _addNote(BuildContext context, String clientId) async {
    final ctrl = TextEditingController();
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20.w,
          20.h,
          20.w,
          MediaQuery.viewInsetsOf(context).bottom + 28.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SESSION NOTE', style: AppTypography.hudHeadline),
            Text(
              '${session.clientNames[clientId] ?? 'Member'} · ${session.label}',
              style: AppTypography.caption,
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Performance, form, energy, injuries, next focus...',
              ),
            ),
            SizedBox(height: 16.h),
            NeonButton(
              label: 'Save note',
              icon: Icons.edit_note_rounded,
              onPressed: () => Navigator.pop(context, ctrl.text),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (text == null || text.trim().isEmpty) return;
    final author = getIt<SessionStore>().requireUser;
    final r = await getIt<ClientsRepository>().addNote(
      clientId,
      ClientNote(
        id: '',
        text: text.trim(),
        authorId: author.uid,
        authorName: author.name,
        createdAt: DateTime.now(),
        sessionId: session.id,
        sessionLabel: session.label,
      ),
    );
    if (!context.mounted) return;
    r.when(
      success: (_) => showHudSnack(context, 'Note saved'),
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.attended,
    required this.onOpen,
    required this.onNote,
    this.onRemove,
  });

  final String name;
  final bool attended;
  final VoidCallback onOpen;
  final VoidCallback onNote;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((p) => p.isEmpty ? '' : p[0].toUpperCase())
        .join();
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Row(
        children: [
          InitialsAvatar(initials: initials, size: 32.r, online: attended),
          SizedBox(width: 10.w),
          Expanded(
            child: InkWell(
              onTap: onOpen,
              child: Text(name, style: AppTypography.bodyMedium),
            ),
          ),
          IconButton(
            tooltip: 'Add note',
            visualDensity: VisualDensity.compact,
            onPressed: onNote,
            icon: const Icon(Icons.edit_note_rounded, color: AppColors.primary),
          ),
          if (onRemove != null)
            IconButton(
              tooltip: 'Remove',
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
              icon: const Icon(
                Icons.person_remove_alt_1_rounded,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}
