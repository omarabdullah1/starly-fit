import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_x.dart';

/// Gym branch stored in `public.branches`.
class Branch extends Equatable {
  const Branch({
    required this.id,
    required this.name,
    this.address,
    this.managerId,
    this.managerName,
  });

  final String id;
  final String name;
  final String? address;
  final String? managerId;
  final String? managerName;

  factory Branch.fromRow(Map<String, dynamic> m) => Branch(
        id: SbX.str(m, 'id'),
        name: SbX.str(m, 'name', null, 'Branch'),
        address: SbX.optStr(m, 'address'),
        managerId: SbX.optStr(m, 'managerId', 'manager_id'),
        managerName: SbX.optStr(m, 'managerName', 'manager_name'),
      );

  Map<String, dynamic> toRow() => {
        'name': name,
        'address': address,
        'manager_id': managerId,
        'manager_name': managerName,
      };

  @override
  List<Object?> get props => [id, name, address, managerId, managerName];
}
