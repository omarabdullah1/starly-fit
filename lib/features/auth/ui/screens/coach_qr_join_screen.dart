import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/qr_payload.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../../core/widgets/qr_scanner_sheet.dart';
import '../../data/models/app_user.dart';
import '../../data/models/user_role.dart';
import '../../logic/auth_cubit.dart';
import '../../logic/auth_state.dart';

/// Self-registration flow for a new coach scanning their Manager or Director's
/// Branch Join QR code. Account stays pending until Manager approval.
class CoachQrJoinScreen extends StatelessWidget {
  const CoachQrJoinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>.value(
      value: getIt<AuthCubit>(),
      child: const _CoachQrJoinView(),
    );
  }
}

class _CoachQrJoinView extends StatefulWidget {
  const _CoachQrJoinView();

  @override
  State<_CoachQrJoinView> createState() => _CoachQrJoinViewState();
}

class _CoachQrJoinViewState extends State<_CoachQrJoinView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _phone = TextEditingController();

  Gender _gender = Gender.male;
  ShiftType _shift = ShiftType.morning;
  bool _obscure = true;

  String? _branchId;
  String? _inviterId;
  String? _branchName;
  String? _inviterName;

  @override
  void dispose() {
    for (final c in [_name, _identifier, _password, _confirmPassword, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _scanBranchQr() async {
    final raw = await scanQrCode(
      context,
      title: 'Scan Branch QR',
      hint: 'Scan the Coach Join QR code shown by your Fitness Manager or PT Director.',
    );
    if (raw == null || !mounted) return;
    final parsed = QrPayload.parseCrewJoin(raw);
    if (parsed == null) {
      showHudSnack(context, 'Invalid Coach Join QR code.', error: true);
      return;
    }
    setState(() {
      _branchId = parsed.branchId;
      _inviterId = parsed.inviterId;
      _branchName = parsed.branchName;
      _inviterName = parsed.inviterName;
    });
  }

  Future<void> _submit() async {
    if (_branchId == null) {
      showHudSnack(context, 'Scan the Branch Join QR code first.', error: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final schedule = WorkSchedule(
      shiftType: _shift,
      startHour: _shift.minHour,
      endHour: _shift.maxHour,
    );
    final error = await context.read<AuthCubit>().registerCoachViaQr(
      branchId: _branchId!,
      inviterId: _inviterId ?? '',
      name: _name.text.trim(),
      identifier: _identifier.text.trim(),
      password: _password.text,
      gender: _gender,
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      schedule: schedule,
    );
    if (!mounted) return;
    if (error != null) {
      showHudSnack(context, error, error: true);
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('APPLICATION SENT', style: AppTypography.hudTitle),
        content: Text(
          'Your coach account has been submitted to ${_branchName ?? 'the branch'}. '
          'Your Fitness Manager or PT Director will review your details and activate your account.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return HudScaffold(
      title: 'Join as Coach',
      body: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 40.h),
                  children: [
                    HudCard(
                      highlighted: _branchId != null,
                      onTap: _scanBranchQr,
                      child: Row(
                        children: [
                          Container(
                            width: 46.r,
                            height: 46.r,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(10.r),
                              border: Border.all(color: AppColors.primary),
                            ),
                            child: Icon(
                              _branchId == null
                                  ? Icons.qr_code_scanner_rounded
                                  : Icons.verified_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _branchId == null
                                      ? 'STEP 1 · SCAN BRANCH QR'
                                      : 'BRANCH LINKED',
                                  style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  _branchId == null
                                      ? 'Tap to scan your Manager / Director QR'
                                      : '${_branchName ?? _branchId}'
                                          '${_inviterName != null ? ' · via $_inviterName' : ''}',
                                  style: AppTypography.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            _branchId == null ? Icons.camera_alt_rounded : Icons.refresh_rounded,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    const SectionHeader(title: 'Coach Details'),
                    HudField(
                      label: 'Full Name',
                      child: TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        validator: (v) => Validators.required(v, field: 'Name'),
                      ),
                    ),
                    HudField(
                      label: 'Username or Email (login)',
                      child: TextFormField(
                        controller: _identifier,
                        keyboardType: TextInputType.text,
                        validator: Validators.crewIdentifier,
                        decoration: const InputDecoration(
                          hintText: 'e.g. ahmed_pt or coach@gym.com',
                          prefixIcon: Icon(Icons.alternate_email_rounded),
                        ),
                      ),
                    ),
                    HudField(
                      label: 'Password',
                      child: TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        validator: Validators.password,
                        decoration: InputDecoration(
                          hintText: 'At least 6 characters',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                    ),
                    HudField(
                      label: 'Confirm Password',
                      child: TextFormField(
                        controller: _confirmPassword,
                        obscureText: _obscure,
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Confirm your password';
                          if (v != _password.text) return 'Passwords do not match';
                          return null;
                        },
                        decoration: const InputDecoration(
                          hintText: 'Re-enter password',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                      ),
                    ),
                    HudField(
                      label: 'Phone (optional)',
                      child: TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          hintText: '01xxxxxxxxx',
                          prefixIcon: Icon(Icons.phone_iphone_rounded),
                        ),
                      ),
                    ),
                    HudField(
                      label: 'Gender',
                      child: HudToggle(
                        options: const ['Male', 'Female'],
                        selected: _gender == Gender.male ? 0 : 1,
                        onChanged: (i) =>
                            setState(() => _gender = i == 0 ? Gender.male : Gender.female),
                      ),
                    ),
                    HudField(
                      label: 'Preferred Shift',
                      child: HudToggle(
                        options: ShiftType.values.map((s) => s.label).toList(),
                        selected: ShiftType.values.indexOf(_shift),
                        onChanged: (i) => setState(() => _shift = ShiftType.values[i]),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    NeonButton(
                      label: 'Submit Coach Application',
                      icon: Icons.how_to_reg_rounded,
                      loading: state.status.isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
