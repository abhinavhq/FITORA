import 'dart:convert';
import 'style_signature.dart';
import 'local_write_queue.dart';
import 'package:shared_preferences/shared_preferences.dart';

const magazineLayouts = ['Cover', 'Editorial', 'Contact sheet'];
const magazinePalettes = ['Terra', 'Ink', 'Sage'];

class MagazinePage {
  final String id, heading, body, layout, palette;
  final List<String> itemIds;
  final StyleSignature? signature;
  const MagazinePage({
    required this.id,
    this.heading = 'A point of view',
    this.body = '',
    this.layout = 'Cover',
    this.palette = 'Terra',
    this.itemIds = const [],
    this.signature,
  });
  MagazinePage copy({
    String? heading,
    String? body,
    String? layout,
    String? palette,
    List<String>? itemIds,
    StyleSignature? signature,
    bool clearSignature = false,
  }) => MagazinePage(
    id: id,
    heading: heading ?? this.heading,
    body: body ?? this.body,
    layout: layout ?? this.layout,
    palette: palette ?? this.palette,
    itemIds: List.unmodifiable(itemIds ?? this.itemIds),
    signature: clearSignature ? null : signature ?? this.signature,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'heading': heading,
    'body': body,
    'layout': layout,
    'palette': palette,
    'item_ids': itemIds,
    if (signature != null) 'signature': signature!.toJson(),
  };
  factory MagazinePage.fromJson(Map<String, dynamic> j) {
    if (j['id'] is! String ||
        (j['id'] as String).length > 80 ||
        j['heading'] is! String ||
        (j['heading'] as String).length > 100 ||
        j['body'] is! String ||
        (j['body'] as String).length > 600 ||
        !magazineLayouts.contains(j['layout']) ||
        !magazinePalettes.contains(j['palette']) ||
        j['item_ids'] is! List ||
        (j['item_ids'] as List).length > 4 ||
        (j['item_ids'] as List).any((id) => id is! String || id.length > 80) ||
        (j['item_ids'] as List).toSet().length !=
            (j['item_ids'] as List).length) {
      throw const FormatException('Invalid magazine page');
    }
    return MagazinePage(
      id: j['id'],
      heading: j['heading'],
      body: j['body'],
      layout: j['layout'],
      palette: j['palette'],
      itemIds: List.unmodifiable(List<String>.from(j['item_ids'])),
      signature: j['signature'] == null
          ? null
          : StyleSignature.fromJson(Map<String, dynamic>.from(j['signature'])),
    );
  }
}

class MagazineRevision {
  final String title, savedAt;
  final List<MagazinePage> pages;
  const MagazineRevision(this.title, this.savedAt, this.pages);
  Map<String, dynamic> toJson() => {
    'title': title,
    'saved_at': savedAt,
    'pages': pages.map((p) => p.toJson()).toList(),
  };
}

class MagazineEdition {
  final String id, title;
  final List<MagazinePage> pages;
  final List<MagazineRevision> revisions;
  const MagazineEdition({
    required this.id,
    this.title = 'My personal edit',
    required this.pages,
    this.revisions = const [],
  });
  MagazineEdition copy({
    String? title,
    List<MagazinePage>? pages,
    List<MagazineRevision>? revisions,
  }) => MagazineEdition(
    id: id,
    title: title ?? this.title,
    pages: List.unmodifiable(pages ?? this.pages),
    revisions: List.unmodifiable(revisions ?? this.revisions),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'pages': pages.map((p) => p.toJson()).toList(),
    'revisions': revisions.map((r) => r.toJson()).toList(),
  };
  factory MagazineEdition.fromJson(Map<String, dynamic> j) {
    List<MagazinePage> parsePages(dynamic value) {
      if (value is! List || value.isEmpty || value.length > 6)
        throw const FormatException('Use 1 to 6 pages');
      final pages = value
          .map((p) => MagazinePage.fromJson(Map<String, dynamic>.from(p)))
          .toList();
      if (pages.map((p) => p.id).toSet().length != pages.length)
        throw const FormatException('Duplicate page');
      return List.unmodifiable(pages);
    }

    if (j['id'] is! String ||
        (j['id'] as String).length > 80 ||
        j['title'] is! String ||
        (j['title'] as String).length > 80 ||
        j['revisions'] is! List ||
        (j['revisions'] as List).length > 6) {
      throw const FormatException('Invalid edition');
    }
    final revisions = <MagazineRevision>[];
    for (final row in j['revisions']) {
      if (row['title'] is! String ||
          row['title'].length > 80 ||
          row['saved_at'] is! String ||
          DateTime.tryParse(row['saved_at']) == null)
        throw const FormatException('Invalid revision');
      revisions.add(
        MagazineRevision(
          row['title'],
          row['saved_at'],
          parsePages(row['pages']),
        ),
      );
    }
    return MagazineEdition(
      id: j['id'],
      title: j['title'],
      pages: parsePages(j['pages']),
      revisions: List.unmodifiable(revisions),
    );
  }
}

/// Local-only, workspace-scoped drafts. No signed URLs or image bytes are stored.
/// Serializes read/modify/write across library/editor instances.
class MagazineStore {
  final SharedPreferences prefs;
  final String scope;
  final String Function() currentScope;
  String? _observed;
  bool _loaded = false;
  MagazineStore(this.prefs, this.scope, this.currentScope);
  String get key => 'workspace.$scope.magazines.v1';
  void checkScope() {
    if (scope != currentScope())
      throw StateError('Workspace changed. Reopen Magazine.');
  }

  List<MagazineEdition> load() {
    checkScope();
    final raw = prefs.getString(key);
    _observed = raw;
    _loaded = true;
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List || decoded.length > 10)
      throw const FormatException('Invalid magazine library');
    return decoded
        .map((j) => MagazineEdition.fromJson(Map<String, dynamic>.from(j)))
        .toList();
  }

  Future<void> save(MagazineEdition edition) => _update(edition, null);
  Future<void> remove(String id) => _update(null, id);
  Future<void> _update(MagazineEdition? edition, String? removeId) {
    return localWrites.run(() async {
      checkScope();
      if (_loaded && prefs.getString(key) != _observed) {
        throw StateError(
          'Magazine changed in another editor or restore. Reopen the library before saving.',
        );
      }
      final library = load();
      if (edition != null) {
        MagazineEdition.fromJson(edition.toJson());
        library.removeWhere((e) => e.id == edition.id);
        library.insert(0, edition);
      } else {
        library.removeWhere((e) => e.id == removeId);
      }
      if (library.length > 10)
        throw StateError(
          'Keep up to 10 editions. Remove an older draft first.',
        );
      final encoded = jsonEncode(library.map((e) => e.toJson()).toList());
      if (utf8.encode(encoded).length > 1500000)
        throw StateError('Magazine library storage limit reached.');
      if (!await prefs.setString(key, encoded))
        throw StateError('Draft could not be saved on this device.');
      _observed = encoded;
    });
  }
}
