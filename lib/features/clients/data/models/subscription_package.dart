import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';
import 'client.dart';

/// Allowed session package counts.
const List<int> kPackageSessions = [1, 4, 8, 12, 24];

/// Allowed trainer discount percentages (15% is locked until Director approves).
const List<int> kDiscountTiers = [0, 5, 10, 15];

enum PaymentMethod {
  cash('cash', 'Cash'),
  instapay('instapay', 'InstaPay'),
  starlyPass('starly_pass', 'Starly Pass');

  const PaymentMethod(this.key, this.label);

  final String key;
  final String label;

  bool get isAvailable => this != PaymentMethod.starlyPass;

  static PaymentMethod fromKey(String? key) =>
      PaymentMethod.values.firstWhere((m) => m.key == key, orElse: () => PaymentMethod.cash);
}

/// Director-managed pricing & InstaPay payment settings stored at `settings/app_config`.
class GymAppConfig extends Equatable {
  const GymAppConfig({
    this.instapayLink = '',
    this.instapayAccountName = '',
    this.oneToOnePrices = defaultOneToOnePrices,
    this.groupPrices = defaultGroupPrices,
  });

  static const Map<int, double> defaultOneToOnePrices = {
    1: 350,
    4: 1300,
    8: 2400,
    12: 3300,
    24: 6000,
  };

  static const Map<int, double> defaultGroupPrices = {
    1: 200,
    4: 750,
    8: 1400,
    12: 1950,
    24: 3500,
  };

  final String instapayLink;
  final String instapayAccountName;
  final Map<int, double> oneToOnePrices;
  final Map<int, double> groupPrices;

  double priceFor(int sessions, TrainingType type) {
    final map = type == TrainingType.group ? groupPrices : oneToOnePrices;
    return map[sessions] ??
        (type == TrainingType.group ? defaultGroupPrices[sessions] : defaultOneToOnePrices[sessions]) ??
        0;
  }

  static double discounted(double price, int discountPct) {
    final pct = discountPct.clamp(0, 15);
    return double.parse((price * (1 - pct / 100)).toStringAsFixed(2));
  }

  factory GymAppConfig.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      GymAppConfig.fromMap(doc.data() ?? const {});

  factory GymAppConfig.fromMap(Map<String, dynamic> m) {
    Map<int, double> parsePrices(dynamic raw, Map<int, double> fallback) {
      final map = Map<int, double>.from(fallback);
      if (raw is Map) {
        for (final entry in raw.entries) {
          final k = int.tryParse(entry.key.toString());
          final v = FsX.dbl(entry.value);
          if (k != null && v != null) map[k] = v;
        }
      }
      return map;
    }

    return GymAppConfig(
      instapayLink: FsX.str(m['instapayLink']),
      instapayAccountName: FsX.str(m['instapayAccountName']),
      oneToOnePrices: parsePrices(m['oneToOnePrices'], defaultOneToOnePrices),
      groupPrices: parsePrices(m['groupPrices'], defaultGroupPrices),
    );
  }

  Map<String, dynamic> toMap() => {
    'instapayLink': instapayLink.trim(),
    'instapayAccountName': instapayAccountName.trim(),
    'oneToOnePrices': {for (final e in oneToOnePrices.entries) '${e.key}': e.value},
    'groupPrices': {for (final e in groupPrices.entries) '${e.key}': e.value},
    'updatedAt': FieldValue.serverTimestamp(),
  };

  GymAppConfig copyWith({
    String? instapayLink,
    String? instapayAccountName,
    Map<int, double>? oneToOnePrices,
    Map<int, double>? groupPrices,
  }) => GymAppConfig(
    instapayLink: instapayLink ?? this.instapayLink,
    instapayAccountName: instapayAccountName ?? this.instapayAccountName,
    oneToOnePrices: oneToOnePrices ?? this.oneToOnePrices,
    groupPrices: groupPrices ?? this.groupPrices,
  );

  @override
  List<Object?> get props => [instapayLink, instapayAccountName, oneToOnePrices, groupPrices];
}
