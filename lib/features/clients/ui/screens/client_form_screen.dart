import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../data/models/client.dart';
import '../../logic/client_form_cubit.dart';
import '../../logic/client_form_state.dart';

/// Register or edit a member: identity, body data, 1:1 / group, trainer.
class ClientFormScreen extends StatelessWidget {
  const ClientFormScreen({super.key, this.initial});

  final Client? initial;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ClientFormCubit>(),
      child: _ClientFormView(initial: initial),
    );
  }
}

class _ClientFormView extends StatefulWidget {
  const _ClientFormView({this.initial});

  final Client? initial;

  @override
  State<_ClientFormView> createState() => _ClientFormViewState();
}

class _ClientFormViewState extends State<_ClientFormView> {
  final _formKey = GlobalKey<FormState>();
  final AppUser _actor = getIt<SessionStore>().requireUser;

  late final _name = TextEditingController(text: widget.initial?.name);
  late final _phone = TextEditingController(text: widget.initial?.phone);
  late final _age = TextEditingController(text: widget.initial?.age?.toString());
  late final _height = TextEditingController(text: _num(widget.initial?.heightCm));
  late final _weight = TextEditingController(text: _num(widget.initial?.weightKg));
  late final _fat = TextEditingController(text: _num(widget.initial?.bodyFatPct));
  late final _muscle = TextEditingController(text: _num(widget.initial?.muscleMassKg));
  late final _goal = TextEditingController(text: widget.initial?.goal);
  late final _medical = TextEditingController(text: widget.initial?.medicalNotes);

  late Gender _gender = widget.initial?.gender ?? Gender.male;
  late TrainingType _type = widget.initial?.trainingType ?? TrainingType.oneToOne;
  AppUser? _trainer;
  List<AppUser> _trainers = const [];

  bool get _isNew => widget.initial == null;

  static String? _num(double? v) => v == null ? null : BodyMath.fmt(v);

  @override
  void initState() {
    super.initState();
    for (final c in [_height, _weight]) {
      c.addListener(() => setState(() {}));
    }
    if (_actor.role.isTrainer) {
      _trainer = _actor;
    } else {
      _loadTrainers();
    }
  }

  Future<void> _loadTrainers() async {
    final crew = await getIt<TeamRepository>().fetchCrew(
      branchId: _actor.role.isDirector ? null : _actor.branchId,
    );
    if (!mounted) return;
    final trainers = crew.where((u) => u.role.isTrainer).toList();
    setState(() {
      _trainers = trainers;
      final currentId = widget.initial?.trainerId;
      _trainer = trainers.where((t) => t.uid == currentId).firstOrNull;
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _age, _height, _weight, _fat, _muscle, _goal, _medical]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _d(TextEditingController c) => double.tryParse(c.text.trim());

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final trainer = _trainer;
    if (trainer == null) {
      showHudSnack(context, 'Assign a trainer', error: true);
      return;
    }
    final base = widget.initial;
    final client = Client(
      id: base?.id ?? '',
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      trainerId: trainer.uid,
      trainerName: trainer.name,
      branchId: trainer.branchId ?? _actor.branchId ?? '',
      age: int.tryParse(_age.text.trim()),
      gender: _gender,
      heightCm: _d(_height),
      weightKg: _d(_weight),
      bodyFatPct: _d(_fat),
      muscleMassKg: _d(_muscle),
      trainingType: _type,
      goal: _goal.text.trim().isEmpty ? null : _goal.text.trim(),
      medicalNotes: _medical.text.trim().isEmpty ? null : _medical.text.trim(),
      authUid: base?.authUid,
      subscriptionStatus: base?.subscriptionStatus ?? SubscriptionStatus.pendingActivation,
      packageSessions: base?.packageSessions ?? 0,
      remainingSessions: base?.remainingSessions ?? 0,
    );
    context.read<ClientFormCubit>().saveClient(client, _actor, isNew: _isNew);
  }

  @override
  Widget build(BuildContext context) {
    final bmi = BodyMath.bmi(weightKg: _d(_weight), heightCm: _d(_height));
    final phoneLocked = widget.initial?.hasAccount ?? false;

    return BlocListener<ClientFormCubit, ClientFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == ViewStatus.failure) {
          showHudSnack(context, state.error ?? 'Failed', error: true);
        } else if (state.status == ViewStatus.success) {
          showHudSnack(context, _isNew ? 'Member registered' : 'Member updated');
          if (_isNew && state.savedId != null) {
            context.pushReplacement(AppRoutes.clientDetails(state.savedId!));
          } else {
            context.pop();
          }
        }
      },
      child: HudScaffold(
        title: _isNew ? 'New Member' : 'Edit Member',
        body: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 40.h),
            children: [
              const SectionHeader(title: 'Identity'),
              HudField(
                label: 'Full name',
                child: TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => Validators.required(v, field: 'Name'),
                ),
              ),
              HudField(
                label: phoneLocked ? 'Phone (login — locked)' : 'Phone (used for login)',
                child: TextFormField(
                  controller: _phone,
                  enabled: !phoneLocked,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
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
                        validator: (v) => Validators.number(v, field: 'Age', min: 10, max: 100),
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
              const SectionHeader(title: 'Body'),
              Row(
                children: [
                  Expanded(child: _numField('Height (cm)', _height, min: 100, max: 250)),
                  SizedBox(width: 12.w),
                  Expanded(child: _numField('Weight (kg)', _weight, min: 25, max: 300)),
                ],
              ),
              Container(
                margin: EdgeInsets.only(bottom: 14.h),
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppColors.primaryMuted),
                ),
                child: Row(
                  children: [
                    Text('BMI', style: AppTypography.hudLabel),
                    SizedBox(width: 10.w),
                    Text(
                      BodyMath.fmt(bmi),
                      style: AppTypography.number.copyWith(fontSize: 20, color: AppColors.primary),
                    ),
                    const Spacer(),
                    Text(BodyMath.bmiCategory(bmi), style: AppTypography.label),
                  ],
                ),
              ),
              if (_isNew)
                Row(
                  children: [
                    Expanded(child: _numField('Body fat %', _fat, min: 2, max: 70, optional: true)),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _numField('Muscle (kg)', _muscle, min: 5, max: 120, optional: true),
                    ),
                  ],
                ),
              const SectionHeader(title: 'Training'),
              HudField(
                label: 'Type',
                child: HudToggle(
                  options: const ['One to one', 'Group'],
                  selected: _type == TrainingType.oneToOne ? 0 : 1,
                  onChanged: (i) =>
                      setState(() => _type = i == 0 ? TrainingType.oneToOne : TrainingType.group),
                ),
              ),
              if (!_actor.role.isTrainer)
                HudField(
                  label: 'Trainer',
                  child: DropdownButtonFormField<String>(
                    initialValue: _trainer?.uid,
                    dropdownColor: AppColors.surfaceHigh,
                    hint: Text(_trainers.isEmpty ? 'Loading trainers…' : 'Assign trainer'),
                    items: [
                      for (final t in _trainers)
                        DropdownMenuItem(value: t.uid, child: Text(t.name)),
                    ],
                    onChanged: (id) =>
                        setState(() => _trainer = _trainers.firstWhere((t) => t.uid == id)),
                  ),
                ),
              HudField(
                label: 'Goal',
                child: TextFormField(
                  controller: _goal,
                  decoration: const InputDecoration(hintText: 'e.g. lose 8 kg fat, build strength'),
                ),
              ),
              HudField(
                label: 'Medical notes / injuries',
                child: TextFormField(controller: _medical, maxLines: 3),
              ),
              SizedBox(height: 10.h),
              BlocBuilder<ClientFormCubit, ClientFormState>(
                builder: (context, state) => NeonButton(
                  label: _isNew ? 'Register member' : 'Save changes',
                  icon: Icons.check_rounded,
                  loading: state.status.isSubmitting,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numField(
    String label,
    TextEditingController c, {
    double? min,
    double? max,
    bool optional = false,
  }) => HudField(
    label: label,
    child: TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (v) => Validators.number(v, field: label, min: min, max: max, optional: optional),
    ),
  );
}
