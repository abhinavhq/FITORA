enum ProjectKind {
  magazine,
  design,
  designDraft,
  moodboard,
  studio,
  closet,
  signature,
}

class ProjectEntry {
  final ProjectKind kind;
  final String id, title, detail;
  const ProjectEntry(this.kind, this.id, this.title, this.detail);
  String get key => '${kind.name}:$id';
  String get typeLabel => switch (kind) {
    ProjectKind.magazine => 'Magazine',
    ProjectKind.design => 'Garment design',
    ProjectKind.designDraft => 'Design draft',
    ProjectKind.moodboard => 'Moodboard',
    ProjectKind.studio => 'Outfit draft',
    ProjectKind.closet => 'Closet layout',
    ProjectKind.signature => 'Style Signature',
  };
}

/// A read-only projection of actual saved/current records. No timestamps,
/// popularity, synchronization or ownership are inferred by this index.
List<ProjectEntry> searchProjects(
  Iterable<ProjectEntry> projects,
  String query, {
  ProjectKind? kind,
}) {
  final words = query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  final unique = <String, ProjectEntry>{};
  for (final entry in projects) {
    if (kind != null && entry.kind != kind) continue;
    final text = '${entry.title} ${entry.detail} ${entry.typeLabel}'
        .toLowerCase();
    if (words.every(text.contains)) unique[entry.key] = entry;
  }
  return unique.values.toList()..sort((a, b) {
    final title = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return title != 0 ? title : a.key.compareTo(b.key);
  });
}
