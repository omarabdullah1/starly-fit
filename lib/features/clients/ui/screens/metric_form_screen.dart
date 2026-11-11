import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../data/models/body_metric.dart';
import '../../data/models/client.dart';
import '../../logic/client_form_cubit.dart';
import '../../logic/client_form_state.dart';

/// Add or edit a dated InBody / body-composition entry. Used by members
/// (self check-ins) and crew.
class MetricFormScreen extends StatelessWidget {
  const MetricFormScreen({super.key, required this.clientId, this.initial, this.latest});

  final String clientId;

  /// Entry to edit; null = new entry.
  final BodyMetric? initial;

  /// Member snapshot used to prefill height on new entries.
  final Client? latest;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ClientFormCubit>(),
      child: _MetricFormView(clientId: clientId, initial: initial, latest: latest),
    );
  }
}

class _MetricFormView extends StatefulWidget {
  const _MetricFormView({required this.clientId, this.initial, this.latest});

  final String clientId;
  final BodyMetric? initial;
  final Client? latest;

  @override
  State<_MetricFormView> createState() => _MetricFormViewState();
}

class _MetricFormViewState extends State<_MetricFormView> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date = widget.initial?.date ?? DateTime.now();
  late final Map<String, TextEditingController> _c;

  static const _fields = <(String key, String label, double min, double max)>[
    ('weightKg', 'Weight (kg)', 25, 300),
    ('heightCm', 'Height (cm)', 100, 250),
    ('bodyFatPct', 'Body fat (%)', 2, 70),
    ('bodyFatKg', 'Fat mass (kg)', 1, 200),
    ('muscleMassKg', 'Skeletal muscle (kg)', 5, 120),
    ('bodyWaterKg', 'Body water (kg)', 10, 120),
    ('proteinKg', 'Protein (kg)', 1, 40),
    ('mineralKg', 'Minerals (kg)', 0.5, 15),
    ('visceralFat', 'Visceral fat (lvl)', 1, 30),
    ('bmr', 'BMR (kcal)', 600, 5000),
    ('waistHipRatio', 'Waist-hip ratio', 0.5, 1.5),
    ('inbodyScore', 'InBody score', 0, 120),
  ];

  @override
  void initState() {
    super.initState();
    final m = widget.initial;
    final values = <String, double?>{
      'weightKg': m?.weightKg,
      'heightCm': m?.heightCm ?? widget.latest?.heightCm,
      'bodyFatPct': m?.bodyFatPct,
      'bodyFatKg': m?.bodyFatKg,
      'muscleMassKg': m?.muscleMassKg,
      'bodyWaterKg': m?.bodyWaterKg,
      'proteinKg': m?.proteinKg,
      'mineralKg': m?.mineralKg,
      'visceralFat': m?.visceralFat,
      'bmr': m?.bmr,
      'waistHipRatio': m?.waistHipRatio,
      'inbodyScore': m?.inbodyScore,
    };
    _c = {
      for (final f in _fields)
        f.$1:
            TextEditingController(
              text: values[f.$1] == null ? '' : BodyMath.fmt(values[f.$1], digits: 2),
            )..addListener(() {
              if (f.$1 == 'weightKg' || f.$1 == 'heightCm') setState(() {});
            }),
      'notes': TextEditingController(text: m?.notes),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  double? _v(String k) => double.tryParse(_c[k]!.text.trim());

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final hasAny = _fields.any((f) => _v(f.$1) != null);
    if (!hasAny) {
      showHudSnack(context, 'Enter at least one value', error: true);
      return;
    }
    final metric = BodyMetric(
      id: widget.initial?.id ?? '',
      date: _date,
      weightKg: _v('weightKg'),
      heightCm: _v('heightCm'),
      bmi: BodyMath.bmi(weightKg: _v('weightKg'), heightCm: _v('heightCm')),
      bodyFatPct: _v('bodyFatPct'),
      bodyFatKg: _v('bodyFatKg'),
      muscleMassKg: _v('muscleMassKg'),
      bodyWaterKg: _v('bodyWaterKg'),
      proteinKg: _v('proteinKg'),
      mineralKg: _v('mineralKg'),
      visceralFat: _v('visceralFat'),
      bmr: _v('bmr'),
      waistHipRatio: _v('waistHipRatio'),
      inbodyScore: _v('inbodyScore'),
      notes: _c['notes']!.text.trim().isEmpty ? null : _c['notes']!.text.trim(),
      enteredBy: widget.initial?.enteredBy,
      enteredByName: widget.initial?.enteredByName,
      enteredByRole: widget.initial?.enteredByRole,
    );
    context.read<ClientFormCubit>().saveMetric(
      widget.clientId,
      metric,
      getIt<SessionStore>().requireUser,
      isNew: widget.initial == null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bmi = BodyMath.bmi(weightKg: _v('weightKg'), heightCm: _v('heightCm'));
    return BlocListener<ClientFormCubit, ClientFormState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == ViewStatus.failure) {
          showHudSnack(context, state.error ?? 'Failed', error: true);
        } else if (state.status == ViewStatus.success) {
          showHudSnack(
            context,
            widget.initial == null ? 'Entry saved · +${Client.xpPerMetric} XP' : 'Entry updated',
          );
          context.pop();
        }
      },
      child: HudScaffold(
        title: widget.initial == null ? 'New Check-in' : 'Edit Entry',
        body: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 40.h),
            children: [
              HudField(
                label: 'Date',
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) setState(() => _date = d);
                  },
                  icon: const Icon(Icons.event_rounded),
                  label: Text(DateX.pretty(_date)),
                ),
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
                    Text('AUTO BMI', style: AppTypography.hudLabel),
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
              Text('INBODY DATA · fill what you have', style: AppTypography.hudLabel),
              SizedBox(height: 10.h),
              for (var i = 0; i < _fields.length; i += 2)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _field(_fields[i])),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: i + 1 < _fields.length ? _field(_fields[i + 1]) : const SizedBox(),
                    ),
                  ],
                ),
              HudField(
                label: 'Notes',
                child: TextFormField(controller: _c['notes'], maxLines: 3),
              ),
              SizedBox(height: 8.h),
              BlocBuilder<ClientFormCubit, ClientFormState>(
                builder: (context, state) => NeonButton(
                  label: 'Save entry',
                  icon: Icons.save_rounded,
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

  Widget _field((String, String, double, double) f) => HudField(
    label: f.$2,
    child: TextFormField(
      controller: _c[f.$1],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (v) => Validators.number(v, field: f.$2, min: f.$3, max: f.$4, optional: true),
    ),
  );
}
