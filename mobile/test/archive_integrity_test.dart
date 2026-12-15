import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitora/core/project_backup.dart';
import 'package:fitora/core/style_signature.dart';

void main() {
  test(
    'version 2 exports contain canonical byte counts and a 64-digit SHA-256 digest',
    () {
      final backup = ProjectBackup.create({
        'signature': const StyleSignature(monogram: 'AY').toJson(),
      });
      final document = jsonDecode(backup.encode());
      expect(document['version'], 2);
      expect(
        document['manifest']['signature']['sha256'],
        matches(RegExp(r'^[a-f0-9]{64}$')),
      );
      expect(
        document['manifest']['signature']['canonical_bytes'],
        utf8.encode(canonicalJson(document['modules']['signature'])).length,
      );
      expect(backup.integrityChecked, isTrue);
    },
  );
  test(
    'changed valid project content fails checksum verification before restoration',
    () {
      final document = jsonDecode(
        ProjectBackup.create({
          'signature': const StyleSignature().toJson(),
        }).encode(),
      );
      document['modules']['signature']['monogram'] = 'BAD';
      expect(
        () => ProjectBackup.decode(jsonEncode(document)),
        throwsFormatException,
      );
    },
  );
  test('missing, additional and invalid manifest entries are rejected', () {
    final source = ProjectBackup.create({
      'signature': const StyleSignature().toJson(),
    }).encode();
    for (final manifest in [
      {},
      {
        'signature': {'sha256': 'bad'},
      },
      {'signature': jsonDecode(source)['manifest']['signature'], 'closet': {}},
    ]) {
      final document = jsonDecode(source);
      document['manifest'] = manifest;
      expect(
        () => ProjectBackup.decode(jsonEncode(document)),
        throwsFormatException,
      );
    }
  });
  test(
    'whitespace and object key order do not change verified canonical content',
    () {
      final original = ProjectBackup.create({
        'signature': const StyleSignature().toJson(),
      });
      final document = jsonDecode(original.encode()) as Map;
      document['modules']['signature'] = Map.fromEntries(
        (document['modules']['signature'] as Map).entries.toList().reversed,
      );
      final reordered = const JsonEncoder.withIndent(
        '  ',
      ).convert(Map.fromEntries(document.entries.toList().reversed));
      expect(ProjectBackup.decode(reordered).modules, original.modules);
    },
  );
  test(
    'legacy version 1 remains readable and re-export upgrades without pretending prior integrity',
    () {
      final old = jsonEncode({
        'format': 'fitora-local-projects',
        'version': 1,
        'created_at': '2026-12-15T00:00:00Z',
        'modules': {'signature': const StyleSignature().toJson()},
      });
      final legacy = ProjectBackup.decode(old);
      expect(legacy.integrityChecked, isFalse);
      final upgraded = ProjectBackup.decode(legacy.encode());
      expect(upgraded.integrityChecked, isTrue);
      expect(upgraded.modules, legacy.modules);
      final forged = jsonDecode(old);
      forged['hash_algorithm'] = 'sha256';
      expect(
        () => ProjectBackup.decode(jsonEncode(forged)),
        throwsFormatException,
      );
    },
  );
}
