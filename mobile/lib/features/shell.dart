import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../main.dart';
import '../design/garment_art.dart';
import 'today.dart';
import 'auth.dart';
import 'fashion_search.dart';
import 'wardrobe.dart';
import 'studio.dart';
import 'discovery.dart';
import 'profile.dart';
import 'workflows.dart';

class AtelierShell extends ConsumerStatefulWidget {
  const AtelierShell({super.key});
  @override
  ConsumerState<AtelierShell> createState() => _AtelierShellState();
}

class _AtelierShellState extends ConsumerState<AtelierShell> {
  int tab = 0;
  void navigate(int index) {
    HapticFeedback.selectionClick();
    setState(() => tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    return ListenableBuilder(
      listenable: app,
      builder: (context, child) => buildScaffold(context),
    );
  }

  Widget buildScaffold(BuildContext context) {
    final app = ref.read(appProvider), theme = Theme.of(context);
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) navigate(0);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 82,
          titleSpacing: 24,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandMark(size: 31),
                const SizedBox(width: 10),
                Text(
                  'FITORA',
                  style: TextStyle(
                    fontFamily: 'Playfair',
                    fontSize: 24,
                    letterSpacing: 4,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            IconButton(
              tooltip: "Universal fashion search",
              onPressed: () =>
                  openFashionSearch(context, app, () => navigate(2)),
              icon: const Icon(Icons.search),
            ),
            if (app.guest)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Chip(
                  label: const Text(
                    'GUEST',
                    style: TextStyle(fontSize: 10, letterSpacing: 1),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            IconButton(
              tooltip: 'Theme studio',
              onPressed: () => showThemeStudio(context, app),
              icon: const Icon(Icons.palette_outlined),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: app.guest
                  ? TextButton(
                      onPressed: () => showAuth(context, app),
                      child: const Text('Sign in'),
                    )
                  : IconButton(
                      tooltip: 'Your profile',
                      onPressed: () => navigate(4),
                      icon: CircleAvatar(
                        radius: 17,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          app.displayName.isEmpty
                              ? 'f'
                              : app.displayName[0].toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Playfair',
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            children: [
              if (app.busy) const LinearProgressIndicator(minHeight: 2),
              if (app.error != null)
                MaterialBanner(
                  content: Text(app.error!),
                  actions: [
                    TextButton(
                      onPressed: () => app.perform(app.refresh),
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: () {
                        app.error = null;
                        app.preview(app.previewTheme);
                      },
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
              Expanded(
                child: IndexedStack(
                  index: tab,
                  children: [
                    TodayPage(app: app, navigate: navigate),
                    WardrobePage(app: app),
                    StudioPage(app: app),
                    DiscoveryPage(app: app, openStudio: () => navigate(2)),
                    ProfilePage(app: app, openStudio: () => navigate(2)),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(20, 6, 20, 12),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: theme.dividerColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .04),
                  blurRadius: 24,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < 5; i++)
                  Expanded(
                    child: Semantics(
                      selected: tab == i,
                      button: true,
                      label: [
                        'Today',
                        'Wardrobe',
                        'Studio',
                        'Discover',
                        'Profile',
                      ][i],
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => navigate(i),
                        child: AnimatedContainer(
                          duration: app.motionReduced
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: i == 2
                                ? theme.colorScheme.primary
                                : tab == i
                                ? theme.colorScheme.primaryContainer.withValues(
                                    alpha: .45,
                                  )
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                [
                                  Icons.wb_sunny_outlined,
                                  Icons.checkroom_outlined,
                                  Icons.auto_awesome_outlined,
                                  Icons.explore_outlined,
                                  Icons.person_outline,
                                ][i],
                                size: 23,
                                color: i == 2
                                    ? theme.colorScheme.onPrimary
                                    : tab == i
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                [
                                  'Today',
                                  'Wardrobe',
                                  'Studio',
                                  'Discover',
                                  'Profile',
                                ][i],
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: tab == i
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: i == 2
                                      ? theme.colorScheme.onPrimary
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
