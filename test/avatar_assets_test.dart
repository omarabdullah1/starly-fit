import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _parseGlbJson(File file) {
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  expect(bytes.lengthInBytes, greaterThan(20));
  // 'glTF' little-endian magic = 0x46546C67, version = 2
  expect(data.getUint32(0, Endian.little), 0x46546C67);
  expect(data.getUint32(4, Endian.little), 2);
  final chunkLen = data.getUint32(12, Endian.little);
  final chunkType = data.getUint32(16, Endian.little);
  expect(chunkType, 0x4E4F534A); // 'JSON'
  final jsonBytes = bytes.sublist(20, 20 + chunkLen);
  return jsonDecode(utf8.decode(jsonBytes)) as Map<String, dynamic>;
}

void main() {
  for (final key in ['male', 'female']) {
    test('assets/avatars/$key.glb is a valid animated full-body glTF 2.0 avatar', () {
      final file = File('assets/avatars/$key.glb');
      expect(file.existsSync(), isTrue);

      final gltf = _parseGlbJson(file);
      final meshes = (gltf['meshes'] as List<dynamic>?) ?? const [];
      final animations = (gltf['animations'] as List<dynamic>?) ?? const [];
      final meshNames = meshes.map((m) => (m as Map<String, dynamic>)['name']).toSet();

      expect(meshNames, containsAll(['Wolf3D_Body', 'Wolf3D_Outfit_Top', 'Wolf3D_Outfit_Bottom']));
      expect(animations, isNotEmpty);
    });
  }
}
