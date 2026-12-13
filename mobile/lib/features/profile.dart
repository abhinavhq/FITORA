import 'create_hub.dart';
import 'everyday.dart';
import 'style_signature.dart';
import '../design/style_signature.dart';
import 'fashion_dna.dart';
import 'planner.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../core/controller.dart';
import '../core/cozy_state.dart';
import '../core/models.dart';
import '../design/components.dart';
import '../design/cozy_illustrations.dart';
import '../design/garment_art.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import 'activity_achievements.dart';
import 'auth.dart';
import 'creative_lab.dart';
import 'notifications.dart';
import 'settings.dart';
import 'style_finder.dart';
import 'workflows.dart';

class ProfilePage extends StatelessWidget {
  final AppController app;
  final VoidCallback openStudio;
  const ProfilePage({super.key, required this.app, required this.openStudio});

  Future<void> _pickAvatar(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose your atelier emblem.',
                style: Theme.of(c).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () { Navigator.pop(c); openStyleSignature(context, app); },
                icon: const Icon(Icons.draw_outlined),
                label: const Text('Design a Style Signature'),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final option in cozyAvatars)
                    MotionPress(
                      child: ChoiceChip(
                        avatar: Icon(option.icon, size: 18),
                        label: Text(option.label),
                        selected: !app.styleSignature.useAsEmblem && app.avatarId == option.id,
                        onSelected: (_) async {
                          await app.setAvatar(option.id);
                          if (c.mounted) {
                            Navigator.pop(c);
                            showCozyToast(
                              context,
                              'Emblem updated to ${option.label}.',
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarBadge(BuildContext context, AtelierTheme palette) {
    if (app.styleSignature.useAsEmblem) return ClipOval(child: SignatureArt(app.styleSignature, size: 64));
    final option = cozyAvatars.firstWhere(
      (a) => a.id == app.avatarId,
      orElse: () => cozyAvatars.first,
    );
    if (option.id == 'mark') return const BrandMark(size: 36);
    if (option.id == 'initial') {
      return Text(
        app.displayName.isEmpty ? 'f' : app.displayName[0].toUpperCase(),
        style: Theme.of(context).textTheme.headlineMedium,
      );
    }
    return Icon(option.icon, size: 30, color: palette.accent);
  }

  @override
  Widget build(BuildContext context) {
    final palette = app.palette(Theme.of(context).brightness);
    return ListView(
      key: const PageStorageKey('profile-scroll'),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 112),
      children: [
        const Eyebrow('YOUR VERY OWN ATELIER'),
        const SizedBox(height: 20),
        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.draw_outlined),
          title: const Text('Style Signature'), subtitle: const Text('Your local emblem · original geometry, PNG and SVG'),
          onTap: () => openStyleSignature(context, app)),
        CozyStaggerReveal(
          index: 0,
          child: Row(
            children: [
              MotionPress(
                child: InkWell(
                  borderRadius: BorderRadius.circular(40),
                  onTap: () => _pickAvatar(context),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: palette.soft,
                        child: _avatarBadge(context, palette),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 13,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
        ),
        const SizedBox(height: 20),
        CozyStaggerReveal(
          index: 1,
          child: ListTile(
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
        ),
        CozyStaggerReveal(
          index: 2,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _stat(
                context,
                app.wardrobe.where((g) => !g.archived).length,
                app.guest ? 'sample pieces' : 'wardrobe pieces',
              ),
              _stat(context, app.saved.length, 'saved outfits'),
              _stat(
                context,
                app.wardrobe.where((g) => g.favorite).length,
                'favorite pieces',
              ),
              _stat(context, app.streakDays, 'day ritual'),
            ],
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.fingerprint),
          title: const Text('Fashion DNA'),
          subtitle: const Text(
            'Explainable preferences, wardrobe evidence and style moments',
          ),
          trailing: const Icon(Icons.north_east),
          onTap: () => openFashionDna(context, app),
        ),
        SectionTitle(
          'Your Style DNA',
          action: 'Edit ↗',
          onTap: () => showOnboarding(context, app),
        ),
        CozyStaggerReveal(
          index: 3,
          child: CozyGlassCard(
            padding: const EdgeInsets.all(24),
            borderRadius: CozyRadius.xl,
            tint: palette.soft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('AN EVOLVING POINT OF VIEW'),
                const SizedBox(height: 14),
                Text(
                  app.aesthetics.isEmpty
                      ? 'Not a label.\nA possibility.'
                      : app.aesthetics.take(3).join('\n'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 14),
                const Text(
                  'Based on your own selections. No inferred personality labels or invented style percentages.',
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => showOnboarding(context, app),
                  child: const Text('Shape my style profile →'),
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('Your wardrobe, at a glance'),
        for (final group in const [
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
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: 0,
                        end: app.wardrobe.isEmpty
                            ? 0
                            : app.wardrobe
                                      .where((g) => g.group == group)
                                      .length /
                                  app.wardrobe.length,
                      ),
                      duration: app.motionReduced
                          ? Duration.zero
                          : MotionTokens.delight,
                      curve: MotionTokens.easeOutCubic,
                      builder: (context, v, _) => LinearProgressIndicator(
                        minHeight: 8,
                        value: v,
                        backgroundColor: palette.soft,
                      ),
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
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Rituals, badges & activity'),
          subtitle: Text(
            '${app.unlockedAchievements.length} of ${cozyAchievements.length} badges · ${app.activityFeed.length} recent moments',
          ),
          trailing: const Icon(Icons.north_east),
          onTap: () => openActivityAndStreaks(context, app),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Planner & wear insights'),
          subtitle: Text(
            '${app.lifestyle.plans.length} plans · ${app.lifestyle.wears.length} explicit wear logs',
          ),
          trailing: const Icon(Icons.north_east),
          onTap: () => openPlanner(context, app),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.draw_outlined),
          title: const Text('Create hub & design collections'),
          onTap: () => openCreateHub(context, app, openStudio),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.inventory_2_outlined),
          title: const Text('Everyday wardrobe'),
          subtitle: const Text(
            'Capsules, laundry, wishlist, journal and recaps',
          ),
          onTap: () => openEveryday(context, app, openStudio),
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
            child: MotionPress(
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
                              .where(
                                (id) => app.wardrobe.any((g) => g.id == id),
                              )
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
                          )) {
                            await app.perform(() => app.deleteLook(look));
                          }
                        },
                      ),
                    ),
                  ],
                ),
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
        _setting(
          Icons.settings_outlined,
          'Atmosphere & settings',
          'Day/night switcher, ambient motion & offline mode',
          () => openCozySettings(context, app),
        ),
        _setting(
          Icons.notifications_none_rounded,
          'Notifications center',
          '${app.unreadNotifications} unread atelier notes',
          () => openNotificationsCenter(context, app),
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
          'Review FITORA components & motion tokens',
          () => gallery(context),
        ),
        const SizedBox(height: 20),
        MotionPress(
          child: FilledButton(
            onPressed: () async {
              if (app.guest) {
                await showAuth(context, app);
              } else {
                await app.perform(app.signOut);
              }
            },
            child: Text(
              app.guest ? 'Sign in or create an account' : 'Sign out',
            ),
          ),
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

  Widget _stat(BuildContext context, int value, String label) => CozyGlassCard(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    borderRadius: 20,
    child: CozyAnimatedStat(value: value, label: label),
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
                          'lifestyle': app.lifestyle.toJson(),
                          'intelligence': app.intelligence.toJson(),
                          'atelier': app.atelier.toJson(),
                        }
                      : await app.api.get('/privacy/export');
                  await SharePlus.instance.share(
                    ShareParams(
                      sharePositionOrigin: const Rect.fromLTWH(1, 1, 1, 1),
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
        !context.mounted) {
      return;
    }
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
    CozyPageRoute<void>(
      builder: (c) => Scaffold(
        appBar: AppBar(title: const Text('Design gallery')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const BrandMark(size: 64),
            const SectionTitle('Fashion in Motion'),
            const Eyebrow('COZY EDITORIAL / MOTION TOKENS'),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                CozyLoader(kind: CozyLoaderKind.cup, label: 'Steaming cup'),
                CozyLoader(kind: CozyLoaderKind.candle, label: 'Candlelight'),
                CozyLoader(kind: CozyLoaderKind.plant, label: 'Growing plant'),
              ],
            ),
            const SizedBox(height: 16),
            const CozySkeletonShimmer(height: 52),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => inform(
                c,
                'Primary action',
                'This component uses the active theme tokens and 150/250/400/600ms motion scale.',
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
