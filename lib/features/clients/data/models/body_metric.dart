import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_x.dart';

/// One dated body-composition / InBody entry in `public.client_metrics`.
class BodyMetric extends Equatable {
  const BodyMetric({
    required this.id,
    required this.date,
    this.clientId = '',
    this.weightKg,
    this.heightCm,
    this.bmi,
    this.bodyFatPct,
    this.bodyFatKg,
    this.muscleMassKg,
    this.bodyWaterKg,
    this.proteinKg,
    this.mineralKg,
    this.visceralFat,
    this.bmr,
    this.waistHipRatio,
    this.inbodyScore,
    this.notes,
    this.enteredBy,
    this.enteredByName,
    this.enteredByRole,
  });

  final String id;
  final String clientId;
  final DateTime date;
  final double? weightKg;
  final double? heightCm;
  final double? bmi;

  /// Percent body fat (PBF).
  final double? bodyFatPct;

  /// Body fat mass.
  final double? bodyFatKg;

  /// Skeletal muscle mass (SMM).
  final double? muscleMassKg;

  /// Total body water.
  final double? bodyWaterKg;
  final double? proteinKg;
  final double? mineralKg;

  /// Visceral fat level (1-20).
  final double? visceralFat;

  /// Basal metabolic rate (kcal).
  final double? bmr;
  final double? waistHipRatio;
  final double? inbodyScore;
  final String? notes;

  final String? enteredBy;
  final String? enteredByName;
  final String? enteredByRole;

  factory BodyMetric.fromRow(Map<String, dynamic> m) => BodyMetric(
        id: SbX.str(m, 'id'),
        clientId: SbX.str(m, 'clientId', 'client_id'),
        date: SbX.ts(SbX.pick(m, 'date')) ?? DateTime.now(),
        weightKg: SbX.optDbl(m, 'weightKg', 'weight_kg'),
        heightCm: SbX.optDbl(m, 'heightCm', 'height_cm'),
        bmi: SbX.optDbl(m, 'bmi'),
        bodyFatPct: SbX.optDbl(m, 'bodyFatPct', 'body_fat_pct'),
        bodyFatKg: SbX.optDbl(m, 'bodyFatKg', 'body_fat_kg'),
        muscleMassKg: SbX.optDbl(m, 'muscleMassKg', 'muscle_mass_kg'),
        bodyWaterKg: SbX.optDbl(m, 'bodyWaterKg', 'body_water_kg'),
        proteinKg: SbX.optDbl(m, 'proteinKg', 'protein_kg'),
        mineralKg: SbX.optDbl(m, 'mineralKg', 'mineral_kg'),
        visceralFat: SbX.optDbl(m, 'visceralFat', 'visceral_fat'),
        bmr: SbX.optDbl(m, 'bmr'),
        waistHipRatio: SbX.optDbl(m, 'waistHipRatio', 'waist_hip_ratio'),
        inbodyScore: SbX.optDbl(m, 'inbodyScore', 'inbody_score'),
        notes: SbX.optStr(m, 'notes'),
        enteredBy: SbX.optStr(m, 'enteredBy', 'entered_by'),
        enteredByName: SbX.optStr(m, 'enteredByName', 'entered_by_name'),
        enteredByRole: SbX.optStr(m, 'enteredByRole', 'entered_by_role'),
      );

  Map<String, dynamic> toRow({String? overrideClientId}) => SbX.compact({
        if ((overrideClientId ?? clientId).isNotEmpty)
          'client_id': overrideClientId ?? clientId,
        'date': SbX.iso(date),
        'weight_kg': weightKg,
        'height_cm': heightCm,
        'bmi': bmi,
        'body_fat_pct': bodyFatPct,
        'body_fat_kg': bodyFatKg,
        'muscle_mass_kg': muscleMassKg,
        'body_water_kg': bodyWaterKg,
        'protein_kg': proteinKg,
        'mineral_kg': mineralKg,
        'visceral_fat': visceralFat,
        'bmr': bmr,
        'waist_hip_ratio': waistHipRatio,
        'inbody_score': inbodyScore,
        'notes': notes,
        'entered_by': enteredBy,
        'entered_by_name': enteredByName,
        'entered_by_role': enteredByRole,
      });

  @override
  List<Object?> get props => [
        id,
        clientId,
        date,
        weightKg,
        heightCm,
        bmi,
        bodyFatPct,
        bodyFatKg,
        muscleMassKg,
        bodyWaterKg,
        proteinKg,
        mineralKg,
        visceralFat,
        bmr,
        waistHipRatio,
        inbodyScore,
        notes,
      ];
}

/// Describes a chartable metric field.
enum MetricField {
  weight('Weight', 'kg', false),
  bmi('BMI', '', false),
  bodyFat('Body Fat', '%', false),
  muscle('Muscle Mass', 'kg', true),
  water('Body Water', 'kg', true),
  visceral('Visceral Fat', 'lvl', false),
  bmr('BMR', 'kcal', true),
  score('InBody Score', 'pts', true);

  const MetricField(this.label, this.unit, this.higherIsBetter);

  final String label;
  final String unit;
  final bool higherIsBetter;

  double? read(BodyMetric m) => switch (this) {
        MetricField.weight => m.weightKg,
        MetricField.bmi => m.bmi,
        MetricField.bodyFat => m.bodyFatPct,
        MetricField.muscle => m.muscleMassKg,
        MetricField.water => m.bodyWaterKg,
        MetricField.visceral => m.visceralFat,
        MetricField.bmr => m.bmr,
        MetricField.score => m.inbodyScore,
      };
}
