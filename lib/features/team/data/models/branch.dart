import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';

/// Gym branch at `branches/{id}`.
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

  factory Branch.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return Branch(
      id: doc.id,
      name: FsX.str(m['name'], 'Branch'),
      address: FsX.strOrNull(m['address']),
      managerId: FsX.strOrNull(m['managerId']),
      managerName: FsX.strOrNull(m['managerName']),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'address': address,
    'managerId': managerId,
    'managerName': managerName,
  };

  @override
  List<Object?> get props => [id, name, address, managerId, managerName];
}
