import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../core/controller.dart';
import '../core/models.dart';
import '../design/components.dart';
import '../design/garment_art.dart';
import 'auth.dart';
import 'style_finder.dart';
import 'creative_lab.dart';
import 'workflows.dart';

class ProfilePage extends StatelessWidget {
  final AppController app;
  final VoidCallback openStudio;
  const ProfilePage({super.key, required this.app, required this.openStudio});
  @override
  Widget build(BuildContext context) {
    final palette = app.palette(Theme.of(context).brightness);
    return ListView(
      key: const PageStorageKey('profile-scroll'),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      children: [
        const Eyebrow('YOUR VERY OWN ATELIER'),
        const SizedBox(height: 20),
        Row(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: palette.soft,
              child: const BrandMark(size: 36),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.displayName.isEmpty
                        ? 'Hello, individual.'
                        : app.displayName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(
                    app.guest
                        ? 'Guest workspace · saved on this device'
                        : 'Your private fashion workspace',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Find My Style'),
          subtitle: Text(
            app.styleChoices == null
                ? 'Discover preferences through visual choices'
                : app.styleChoices!.enabled
                ? app.styleChoices!.scores
                      .take(3)
                      .map((s) => '${s.name} ${s.percentage}')
                      .join(' · ')
                : 'Personalization disabled',
          ),
          trailing: const Icon(Icons.north_east),
          onTap: () => openStyleFinder(context, app),
        ),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            _stat(
              context,
              '${app.wardrobe.where((g) => !g.archived).length}',
              app.guest ? 'sample pieces' : 'wardrobe pieces',
            ),
            _stat(context, '${app.saved.length}', 'saved outfits'),
            _stat(
              context,
              '${app.wardrobe.where((g) => g.favorite).length}',
              'favorite pieces',
            ),
          ],
        ),
        SectionTitle(
          'Your Style DNA',
          action: 'Edit ↗',
          onTap: () => showOnboarding(context, app),
        ),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.soft,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('AN EVOLVING POINT OF VIEW'),
              const SizedBox(height: 16),
              Text(
                app.aesthetics.isEmpty
                    ? 'Not a label.\nA possibility.'
                    : app.aesthetics.take(3).join('\n'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: app.colors
                    .map(
                      (s) => Tooltip(
                        message: s,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: garmentColor(s),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.muted.withValues(alpha: .3),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              const Text(
                'Based on your own selections. No inferred personality labels or invented style percentages.',
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => showOnboarding(context, app),
                child: const Text('Shape my style profile →'),
              ),
            ],
          ),
        ),
        const SectionTitle('Your wardrobe, at a glance'),
        for (final group in [
          'Tops',
          'Bottoms',
          'Layers',
          'Shoes',
          'Accessories',
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(width: 96, child: Text(group)),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: app.wardrobe.isEmpty
                          ? 0
                          : app.wardrobe.where((g) => g.group == group).length /
                                app.wardrobe.length,
                      backgroundColor: palette.soft,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Text('${app.wardrobe.where((g) => g.group == group).length}'),
              ],
            ),
          ),
        Text(
          'Counts include archived pieces. ${app.guest ? 'Sample workspace data.' : 'Calculated from loaded wardrobe items.'}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Your creative collections'),
          subtitle: Text(
            '${app.creative.boards.length} moodboards · ${app.creative.fusions.length} aesthetic fusions',
          ),
          trailing: const Icon(Icons.north_east),
          onTap: () => openCreativeLab(context, app, openStudio, section: 2),
        ),
        const SectionTitle('Saved for another day'),
        if (app.saved.isEmpty)
          EmptyState(
            title: 'Your next favorite is waiting.',
            body: 'Create a look in Studio and save it here.',
            action: 'Open Studio',
            onTap: openStudio,
            icon: Icons.bookmark_border,
          ),
        ...app.saved.map(
          (look) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Material(
              clipBehavior: Clip.antiAlias,
              color: palette.surface,
              borderRadius: BorderRadius.circular(24),
              child: Column(
                children: [
                  SizedBox(
                    height: 240,
                    child: LookComposition(
                      app.wardrobe
                          .where((g) => look.itemIds.contains(g.id))
                          .toList(),
                      background: palette.soft,
                    ),
                  ),
                  ListTile(
                    title: Text(look.name),
                    subtitle: Text('${look.itemIds.length} pieces'),
                    onTap: () {
                      app.arrange(
                        look.itemIds
                            .where((id) => app.wardrobe.any((g) => g.id == id))
                            .toList(),
                      );
                      app.draftName = look.name;
                      app.changed();
                      openStudio();
                    },
                    trailing: IconButton(
                      tooltip: 'Delete saved outfit',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await confirm(
                          context,
                          'Delete this saved look?',
                          'Your individual clothing pieces will be kept.',
                        ))
                          await app.perform(() => app.deleteLook(look));
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SectionTitle('Make yourself at home'),
        _setting(
          Icons.palette_outlined,
          'Theme studio',
          palette.name,
          () => showThemeStudio(context, app),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Reduced motion'),
          subtitle: const Text('Keep transitions calm and immediate.'),
          value: app.reduceMotion,
          onChanged: app.motion,
        ),
        _setting(
          Icons.tune,
          'Style preferences',
          'Edit your colors, occasions and fits',
          () => showOnboarding(context, app),
        ),
        _setting(
          Icons.lock_outline,
          'Privacy & your data',
          'Export, working images and availability',
          () => privacy(context),
        ),
        if (!app.guest)
          _setting(
            Icons.history,
            'Fit Check history',
            'Review or delete your styling feedback',
            () => fitHistory(context),
          ),
        _setting(
          Icons.widgets_outlined,
          'Design gallery',
          'Review FITORA components',
          () => gallery(context),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () async {
            if (app.guest) {
              await showAuth(context, app);
            } else {
              await app.perform(app.signOut);
            }
          },
          child: Text(app.guest ? 'Sign in or create an account' : 'Sign out'),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'FITORA 3.0 · Fashion, reimagined around you.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _stat(BuildContext context, String value, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineMedium),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
  Widget _setting(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback action,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: action,
  );
  Future<void> privacy(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your style. Your data.',
                style: Theme.of(c).textTheme.headlineLarge,
              ),
              const SizedBox(height: 16),
              Text(
                app.guest
                    ? 'Guest data stays on this device. There are no AI calls or external photo uploads in guest mode.'
                    : 'Your wardrobe uses private storage. AI photographs are sent externally only after consent. Working Fit Check photos are deleted after viewing; text feedback can be deleted from history.',
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => app.perform(() async {
                  final data = app.guest
                      ? {
                          'sample_workspace': true,
                          'wardrobe': app.wardrobe
                              .map((g) => g.toJson())
                              .toList(),
                          'saved': app.saved.map((o) => o.toJson()).toList(),
                          'draft': app.draft,
                          'style_finder': app.styleChoices?.toJson(),
                          'creative': app.creative.toJson(),
                        }
                      : await app.api.get('/privacy/export');
                  await SharePlus.instance.share(
                    ShareParams(
                      files: [
                        XFile.fromData(
                          utf8.encode(
                            const JsonEncoder.withIndent('  ').convert(data),
                          ),
                          mimeType: 'application/json',
                        ),
                      ],
                      fileNameOverrides: ['FITORA-data.json'],
                    ),
                  );
                }),
                icon: const Icon(Icons.download_outlined),
                label: const Text('Export my data'),
              ),
              if (app.guest)
                TextButton(
                  onPressed: () async {
                    final allowed = await confirm(
                      c,
                      'Reset this guest workspace?',
                      'Your local sample edits, drafts, preferences and saved outfits will be removed.',
                    );
                    if (!allowed) return;
                    for (final key
                        in app.prefs
                            .getKeys()
                            .where((k) => k.startsWith('workspace.guest.'))
                            .toList()) {
                      await app.prefs.remove(key);
                    }
                    app.restoreWorkspace();
                    app.preview(null);
                    if (c.mounted) Navigator.pop(c);
                  },
                  child: const Text('Reset guest workspace'),
                ),
              if (!app.guest &&
                  (app.prefs.getStringList(app.key('pendingImages')) ?? [])
                      .isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => app.perform(() async {
                    final pending = List<String>.from(
                      app.prefs.getStringList(app.key('pendingImages')) ?? [],
                    );
                    for (final path in List<String>.from(pending)) {
                      await app.api.delete('/images', {
                        'image_path': path,
                        'consent': false,
                      });
                      pending.remove(path);
                      await app.prefs.setStringList(
                        app.key('pendingImages'),
                        pending,
                      );
                    }
                    if (c.mounted) Navigator.pop(c);
                  }),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry working photo deletion'),
                ),
              const SizedBox(height: 20),
              const Text(
                'Private account deletion and retention enforcement are still pending release verification. This prerelease should not be used with sensitive personal photographs.',
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> fitHistory(BuildContext context) async {
    List<dynamic> history = [];
    if (!await app.perform(() async {
          history = await app.api.get('/fit-check');
        }) ||
        !context.mounted)
      return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => SizedBox(
          height: MediaQuery.sizeOf(c).height * .7,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Your styling notes',
                style: Theme.of(c).textTheme.headlineMedium,
              ),
              if (history.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Your first Fit Check will appear here.'),
                ),
              ...history.map(
                (h) => ListTile(
                  title: Text((h['feedback']['works_well'] as List).join(' ')),
                  subtitle: Text(
                    (h['feedback']['improvements'] as List).join(' '),
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete Fit Check',
                    onPressed: () async {
                      final success = await app.perform(
                        () => app.api.delete('/fit-check/${h['id']}'),
                      );
                      if (success) update(() => history.remove(h));
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> gallery(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (c) => Scaffold(
        appBar: AppBar(title: const Text('Design gallery')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const BrandMark(size: 64),
            const SectionTitle('Fashion in Motion'),
            const Eyebrow('EDITORIAL / COMPONENT SYSTEM'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => inform(
                c,
                'Primary action',
                'This component uses the active theme tokens.',
              ),
              child: const Text('Primary action'),
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 8,
              children: [
                Chip(label: Text('Selected aesthetic')),
                Chip(label: Text('AI-generated sample photo')),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(height: 220, child: GarmentArt(sampleWardrobe.first)),
            EmptyState(
              title: 'Room for possibility.',
              body: 'Useful empty states guide the next action.',
              action: 'Review theme studio',
              onTap: () => showThemeStudio(c, app),
            ),
          ],
        ),
      ),
    ),
  );
}
