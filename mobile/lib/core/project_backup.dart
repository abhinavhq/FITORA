import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'closet.dart';
import 'local_write_queue.dart';
import 'magazine.dart';
import 'style_signature.dart';

const backupLimit = 2000000;
const projectModules = {
  'magazines': 'Magazine editions',
  'closet': 'Closet layout',
  'signature': 'Style Signature',
};
const _suffixes = {
  'magazines': 'magazines.v1',
  'closet': 'closet.v1',
  'signature': 'styleSignature',
};

/// Canonical, bounded documents only. Never copies arbitrary preferences,
/// sessions or arbitrary account preferences. User-authored text remains private
/// content and is intentionally included in explicitly selected project exports.
dynamic validateProject(String module, dynamic value) {
  if (module == 'magazines') {
    if (value is! List || value.length > 10) {
      throw const FormatException('Use up to ten Magazine editions.');
    }
    final editions = value
        .map((e) => MagazineEdition.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    if (editions.map((e) => e.id).toSet().length != editions.length) {
      throw const FormatException('Duplicate Magazine edition.');
    }
    final canonical = editions.map((e) => e.toJson()).toList();
    if (utf8.encode(jsonEncode(canonical)).length > 1500000) {
      throw const FormatException(
        'Magazine library exceeds its storage limit.',
      );
    }
    return canonical;
  }
  if (value is! Map) throw const FormatException('Invalid project document.');
  final json = Map<String, dynamic>.from(value);
  return switch (module) {
    'closet' => ClosetLayout.fromJson(json).toJson(),
    'signature' => StyleSignature.fromJson(json).toJson(),
    _ => throw const FormatException('Unsupported project type.'),
  };
}

class ProjectBackup {
  final Map<String, dynamic> modules;
  final String createdAt;
  final int sourceVersion;
  bool get integrityChecked => sourceVersion == 2;
  ProjectBackup._(this.modules, this.createdAt, this.sourceVersion);
  factory ProjectBackup.create(Map<String, dynamic> modules) =>
      ProjectBackup.decode(
        ProjectBackup._(
          modules,
          DateTime.now().toUtc().toIso8601String(),
          2,
        ).encode(),
      );
  factory ProjectBackup.decode(String text) {
    if (text.length > backupLimit || utf8.encode(text).length > backupLimit) {
      throw const FormatException('Backup exceeds the 2 MB limit.');
    }
    final json = jsonDecode(text);
    if (json is! Map ||
        json.keys.any(
          (k) => !{
            'format',
            'version',
            'created_at',
            'modules',
            'manifest',
            'hash_algorithm',
          }.contains(k),
        ) ||
        json['format'] != 'fitora-local-projects' ||
        json['version'] is! int ||
        ![1, 2].contains(json['version']) ||
        json['created_at'] is! String ||
        DateTime.tryParse(json['created_at']) == null ||
        json['modules'] is! Map ||
        (json['modules'] as Map).isEmpty ||
        (json['modules'] as Map).keys.any(
          (k) => !projectModules.containsKey(k),
        )) {
      throw const FormatException('Unsupported FITORA project backup.');
    }
    final modules = <String, dynamic>{};
    for (final entry in (json['modules'] as Map).entries) {
      modules[entry.key] = validateProject(entry.key, entry.value);
    }
    if (json['version'] == 2) {
      final expected = projectManifest(modules);
      if (json['hash_algorithm'] != 'sha256' ||
          json['manifest'] is! Map ||
          canonicalJson(json['manifest']) != canonicalJson(expected)) {
        throw const FormatException(
          'Backup checksum or manifest mismatch. Nothing has been restored.',
        );
      }
    } else if (json.containsKey('manifest') ||
        json.containsKey('hash_algorithm')) {
      throw const FormatException(
        'Legacy backups cannot claim checksum verification.',
      );
    }
    return ProjectBackup._(
      Map.unmodifiable(modules),
      json['created_at'],
      json['version'],
    );
  }
  String encode() {
    final clean = {
      for (final entry in modules.entries)
        entry.key: validateProject(entry.key, entry.value),
    };
    return canonicalJson({
      'format': 'fitora-local-projects',
      'version': 2,
      'created_at': createdAt,
      'modules': clean,
      'hash_algorithm': 'sha256',
      'manifest': projectManifest(clean),
    });
  }

  String summary(String module) => switch (module) {
    'magazines' =>
      '${(modules[module] as List).length} editions (including saved revisions)',
    'closet' =>
      '${(modules[module]['sections'] as List).length} sections; organization references only',
    'signature' => 'One applied signature; profile emblem selection included',
    _ => throw const FormatException('Unsupported project type.'),
  };
}

/// Stable key ordering; checksums cover canonical validated project content,
/// independent of whitespace/key order. They are not signatures or encryption.
String canonicalJson(dynamic value) {
  dynamic sorted(dynamic v) {
    if (v is Map) {
      final keys = v.keys.cast<String>().toList()..sort();
      return {for (final k in keys) k: sorted(v[k])};
    }
    if (v is List) return v.map(sorted).toList();
    return v;
  }

  return jsonEncode(sorted(value));
}

Map<String, dynamic> projectManifest(Map<String, dynamic> modules) => {
  for (final entry in modules.entries)
    entry.key: () {
      final bytes = utf8.encode(canonicalJson(entry.value));
      return {
        'canonical_bytes': bytes.length,
        'sha256': sha256.convert(bytes).toString(),
      };
    }(),
};

class ProjectBackupStore {
  final SharedPreferences prefs;
  final String scope;
  final String Function() currentScope;
  ProjectBackupStore(this.prefs, this.scope, this.currentScope);
  void checkScope() {
    if (scope != currentScope())
      throw StateError('Workspace changed. Reopen Project Backup.');
  }

  String key(String module) {
    if (!_suffixes.containsKey(module))
      throw const FormatException('Unsupported project type.');
    return 'workspace.$scope.${_suffixes[module]}';
  }

  String? snapshot(String module) {
    checkScope();
    return prefs.getString(key(module));
  }

  Future<ProjectBackup> export(Set<String> selected) =>
      localWrites.run(() async {
        checkScope();
        final modules = <String, dynamic>{};
        for (final module in selected) {
          final raw = snapshot(module);
          if (raw != null) modules[module] = jsonDecode(raw);
        }
        if (modules.isEmpty)
          throw StateError('No saved projects selected. Save a project first.');
        return ProjectBackup.create(modules);
      });

  /// One selected document per action: no multi-key transaction or cloud-sync
  /// claim. Recheck the exact reviewed snapshot inside the shared write queue.
  Future<void> restore(
    ProjectBackup backup,
    String module,
    String? reviewedSnapshot,
  ) => localWrites.run(() async {
    checkScope();
    if (!backup.modules.containsKey(module))
      throw const FormatException('Project missing from backup.');
    if (snapshot(module) != reviewedSnapshot) {
      throw StateError(
        'This project changed after review. Review the backup again.',
      );
    }
    var value = validateProject(module, backup.modules[module]);
    if (module == 'closet') {
      // Invalidate older open closet editors, even when importing an old backup.
      var revision = 0;
      if (reviewedSnapshot != null) {
        try {
          revision = ClosetLayout.fromJson(
            Map<String, dynamic>.from(jsonDecode(reviewedSnapshot)),
          ).revision;
        } catch (_) {
          /* Explicitly reviewed replacement can repair corrupt data. */
        }
      }
      value = {...value as Map<String, dynamic>, 'revision': revision + 1};
    }
    if (!await prefs.setString(key(module), jsonEncode(value))) {
      throw StateError(
        'Restore failed. Device storage did not accept the project.',
      );
    }
    checkScope();
  });
}
