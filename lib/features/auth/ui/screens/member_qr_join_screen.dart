import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import '../../../../core/di/injection.dart';
import '../../../../core/supabase/supabase_tables.dart';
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
import '../../../clients/data/models/client.dart';
import '../../data/models/app_user.dart';
import '../../data/models/user_role.dart';
import '../../logic/auth_cubit.dart';
import '../../logic/auth_state.dart';

/// Self-registration flow for a member scanning their coach's QR code.
class MemberQrJoinScreen extends StatelessWidget {
  const MemberQrJoinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>.value(
      value: getIt<AuthCubit>(),
      child: const _MemberQrJoinView(),
    );
  }
}

class _MemberQrJoinView extends StatefulWidget {
  const _MemberQrJoinView();

  @override
  State<_MemberQrJoinView> createState() => _MemberQrJoinViewState();
}

class _MemberQrJoinViewState extends State<_MemberQrJoinView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _goal = TextEditingController();

  Gender _gender = Gender.male;
  TrainingType _trainingType = TrainingType.oneToOne;
  bool _obscure = true;

  String? _trainerId;
  String? _branchId;
  String? _trainerName;
  bool _loadingCoach = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _password,
      _confirmPassword,
      _age,
      _height,
      _weight,
      _goal,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _scanCoachQr() async {
    final raw = await scanQrCode(
      context,
      title: 'Scan Coach QR',
      hint: 'Scan the QR code displayed on your coach\'s phone.',
    );
    if (raw == null || !mounted) return;
    final parsed = QrPayload.parseCoachJoin(raw);
    if (parsed == null) {
      showHudSnack(context, 'Invalid Coach QR code.', error: true);
      return;
    }
    setState(() {
      _trainerId = parsed.trainerId;
      _branchId = parsed.branchId;
      _trainerName = parsed.trainerName;
      _loadingCoach = parsed.trainerName == null;
    });
    if (parsed.trainerName != null) return;
    try {
      final row = await Supabase.instance.client
          .from(SupabaseTables.users)
          .select()
          .eq('id', parsed.trainerId)
          .maybeSingle();
      if (!mounted) return;
      if (row != null) {
        final coach = AppUser.fromRow(row);
        setState(() {
          _trainerName = coach.name;
          _branchId = _branchId?.isNotEmpty == true ? _branchId : coach.branchId;
          _loadingCoach = false;
        });
      } else {
        setState(() {
          _trainerName = null;
          _loadingCoach = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingCoach = false);
    }
  }

  void _submit() {
    if (_trainerId == null) {
      showHudSnack(context, 'Scan your coach\'s QR code first.', error: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().registerMemberViaQr(
      trainerId: _trainerId!,
      branchId: _branchId ?? '',
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      password: _password.text,
      gender: _gender,
      age: int.tryParse(_age.text.trim()),
      heightCm: double.tryParse(_height.text.trim()),
      weightKg: double.tryParse(_weight.text.trim()),
      goal: _goal.text.trim(),
      trainingType: _trainingType,
    );
  }

  @override
  Widget build(BuildContext context) {
    return HudScaffold(
      title: 'Join via Coach QR',
      body: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, state) {
          if (state.status == ViewStatus.failure && state.error != null) {
            showHudSnack(context, state.error!, error: true);
          }
        },
        builder: (context, state) {
          return Form(
            key: _formKey,
            child: ListView(
              padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 40.h),
              children: [
                HudCard(
                  highlighted: _trainerId != null,
                  onTap: _scanCoachQr,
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
                          _trainerId == null ? Icons.qr_code_scanner_rounded : Icons.verified_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _trainerId == null ? 'STEP 1 · SCAN COACH QR' : 'COACH LINKED',
                              style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              _loadingCoach
                                  ? 'Loading coach...'
                                  : _trainerId == null
                                  ? 'Tap here to scan your trainer\'s QR code'
                                  : 'Coach: ${_trainerName ?? _trainerId}',
                              style: AppTypography.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        _trainerId == null ? Icons.camera_alt_rounded : Icons.refresh_rounded,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
                const SectionHeader(title: 'Account & Personal Info'),
                HudField(
                  label: 'Full Name',
                  child: TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    validator: (v) => Validators.required(v, field: 'Name'),
                  ),
                ),
                HudField(
                  label: 'Phone Number (used to sign in)',
                  child: TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
                    decoration: const InputDecoration(
                      hintText: '01xxxxxxxxx',
                      prefixIcon: Icon(Icons.phone_iphone_rounded),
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
                Row(
                  children: [
                    Expanded(
                      child: HudField(
                        label: 'Age',
                        child: TextFormField(
                          controller: _age,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (v) =>
                              Validators.number(v, field: 'Age', min: 10, max: 100, optional: true),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: HudField(
                        label: 'Gender',
                        child: HudToggle(
                          options: const ['Male', 'Female'],
                          selected: _gender == Gender.male ? 0 : 1,
                          onChanged: (i) =>
                              setState(() => _gender = i == 0 ? Gender.male : Gender.female),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: HudField(
                        label: 'Height (cm)',
                        child: TextFormField(
                          controller: _height,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (v) => Validators.number(
                            v,
                            field: 'Height',
                            min: 100,
                            max: 250,
                            optional: true,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: HudField(
                        label: 'Weight (kg)',
                        child: TextFormField(
                          controller: _weight,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (v) => Validators.number(
                            v,
                            field: 'Weight',
                            min: 25,
                            max: 300,
                            optional: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                HudField(
                  label: 'Training Preference',
                  child: HudToggle(
                    options: const ['One to one', 'Group'],
                    selected: _trainingType == TrainingType.oneToOne ? 0 : 1,
                    onChanged: (i) => setState(
                      () => _trainingType = i == 0 ? TrainingType.oneToOne : TrainingType.group,
                    ),
                  ),
                ),
                HudField(
                  label: 'Goal (optional)',
                  child: TextFormField(
                    controller: _goal,
                    decoration: const InputDecoration(hintText: 'e.g. Fat loss, muscle gain'),
                  ),
                ),
                SizedBox(height: 12.h),
                NeonButton(
                  label: 'Submit Join Request',
                  icon: Icons.how_to_reg_rounded,
                  loading: state.status.isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
