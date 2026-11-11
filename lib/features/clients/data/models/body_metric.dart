import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';

/// One dated body-composition / InBody entry at
/// `clients/{clientId}/metrics/{id}`.
class BodyMetric extends Equatable {
  const BodyMetric({
    required this.id,
    required this.date,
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

  factory BodyMetric.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return BodyMetric(
      id: doc.id,
      date: FsX.date(m['date']) ?? DateTime.now(),
      weightKg: FsX.dbl(m['weightKg']),
      heightCm: FsX.dbl(m['heightCm']),
      bmi: FsX.dbl(m['bmi']),
      bodyFatPct: FsX.dbl(m['bodyFatPct']),
      bodyFatKg: FsX.dbl(m['bodyFatKg']),
      muscleMassKg: FsX.dbl(m['muscleMassKg']),
      bodyWaterKg: FsX.dbl(m['bodyWaterKg']),
      proteinKg: FsX.dbl(m['proteinKg']),
      mineralKg: FsX.dbl(m['mineralKg']),
      visceralFat: FsX.dbl(m['visceralFat']),
      bmr: FsX.dbl(m['bmr']),
      waistHipRatio: FsX.dbl(m['waistHipRatio']),
      inbodyScore: FsX.dbl(m['inbodyScore']),
      notes: FsX.strOrNull(m['notes']),
      enteredBy: FsX.strOrNull(m['enteredBy']),
      enteredByName: FsX.strOrNull(m['enteredByName']),
      enteredByRole: FsX.strOrNull(m['enteredByRole']),
    );
  }

  Map<String, dynamic> toMap() => {
    'date': Timestamp.fromDate(date),
    'weightKg': weightKg,
    'heightCm': heightCm,
    'bmi': bmi,
    'bodyFatPct': bodyFatPct,
    'bodyFatKg': bodyFatKg,
    'muscleMassKg': muscleMassKg,
    'bodyWaterKg': bodyWaterKg,
    'proteinKg': proteinKg,
    'mineralKg': mineralKg,
    'visceralFat': visceralFat,
    'bmr': bmr,
    'waistHipRatio': waistHipRatio,
    'inbodyScore': inbodyScore,
    'notes': notes,
    'enteredBy': enteredBy,
    'enteredByName': enteredByName,
    'enteredByRole': enteredByRole,
  };

  @override
  List<Object?> get props => [
    id,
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
