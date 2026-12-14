import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../logic/team_cubit.dart';
import '../../logic/team_state.dart';

/// Create a crew login (role below the creator's).
class CrewFormScreen extends StatelessWidget {
  const CrewFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<TeamCubit>(param1: getIt<SessionStore>().requireUser),
      child: const _CrewFormView(),
    );
  }
}

class _CrewFormView extends StatefulWidget {
  const _CrewFormView();

  @override
  State<_CrewFormView> createState() => _CrewFormViewState();
}

class _CrewFormViewState extends State<_CrewFormView> {
  final _formKey = GlobalKey<FormState>();
  final AppUser _me = getIt<SessionStore>().requireUser;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  Gender _gender = Gender.male;
  late UserRole _role = _roles.last;
  String? _branchId;

  List<UserRole> get _roles => [
    UserRole.fitnessManager,
    UserRole.assistant,
    UserRole.trainer,
  ].where((r) => r.rank < _me.role.rank).toList();

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_me.role.isDirector && _branchId == null) {
      showHudSnack(context, 'Select a branch', error: true);
      return;
    }
    final ok = await context.read<TeamCubit>().createCrew(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      role: _role,
      gender: _gender,
      phone: _phone.text.trim().isEmpty ? null : _phone.text,
      branchId: _branchId,
    );
    if (!mounted) return;
    final state = context.read<TeamCubit>().state;
    showHudSnack(context, state.message ?? '', error: !ok);
    if (ok) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return HudScaffold(
      title: 'New Crew',
      body: BlocBuilder<TeamCubit, TeamState>(
        builder: (context, state) => Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 40.h),
            children: [
              HudField(
                label: 'Role',
                child: HudToggle(
                  options: _roles.map((r) => r.label).toList(),
                  selected: _roles.indexOf(_role),
                  onChanged: (i) => setState(() => _role = _roles[i]),
                ),
              ),
              if (_me.role.isDirector)
                HudField(
                  label: 'Branch',
                  child: DropdownButtonFormField<String>(
                    initialValue: _branchId,
                    dropdownColor: AppColors.surfaceHigh,
                    hint: Text(state.branches.isEmpty ? 'Create a branch first' : 'Select branch'),
                    items: [
                      for (final b in state.branches)
                        DropdownMenuItem(value: b.id, child: Text(b.name)),
                    ],
                    onChanged: (v) => setState(() => _branchId = v),
                  ),
                ),
              HudField(
                label: 'Full name',
                child: TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => Validators.required(v, field: 'Name'),
                ),
              ),
              HudField(
                label: 'Username or Email (login)',
                child: TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.text,
                  validator: Validators.crewIdentifier,
                  decoration: const InputDecoration(hintText: 'username or coach@gym.com'),
                ),
              ),
              HudField(
                label: 'Temporary password',
                child: TextFormField(
                  controller: _password,
                  validator: Validators.password,
                  decoration: const InputDecoration(
                    helperText: 'Share it securely; they can reset it from the login screen.',
                  ),
                ),
              ),
              HudField(
                label: 'Phone (optional)',
                child: TextFormField(controller: _phone, keyboardType: TextInputType.phone),
              ),
              HudField(
                label: 'Gender (avatar)',
                child: HudToggle(
                  options: const ['Male', 'Female'],
                  selected: _gender == Gender.male ? 0 : 1,
                  onChanged: (i) => setState(() => _gender = i == 0 ? Gender.male : Gender.female),
                ),
              ),
              SizedBox(height: 12.h),
              NeonButton(
                label: 'Create account',
                icon: Icons.person_add_alt_1_rounded,
                loading: state.submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
