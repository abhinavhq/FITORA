import 'stylist.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../design/cozy_illustrations.dart';
import '../design/garment_art.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import '../main.dart';
import 'auth.dart';
import 'discovery.dart';
import 'fashion_search.dart';
import 'notifications.dart';
import 'profile.dart';
import 'studio.dart';
import 'today.dart';
import 'wardrobe.dart';
import 'workflows.dart';

class AtelierShell extends ConsumerStatefulWidget {
  const AtelierShell({super.key});
  @override
  ConsumerState<AtelierShell> createState() => _AtelierShellState();
}

class _AtelierShellState extends ConsumerState<AtelierShell>
    with SingleTickerProviderStateMixin {
  late final tabAnimation = AnimationController(
    vsync: this,
    duration: MotionTokens.medium,
    value: 1,
  );
  bool scrolled = false;
  int tab = 0;

  @override
  void dispose() {
    tabAnimation.dispose();
    super.dispose();
  }

  void navigate(int index) {
    if (index == tab) return;
    if (ref.read(appProvider).effectiveAtmosphere.haptics)
      HapticFeedback.selectionClick();
    if (ref.read(appProvider).motionReduced) {
      tabAnimation.value = 1;
    } else {
      tabAnimation.forward(from: .35);
    }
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
    final app = ref.read(appProvider);
    final theme = Theme.of(context);
    final reduced = app.motionReduced;
    final isDark = theme.brightness == Brightness.dark;
    final narrow = MediaQuery.sizeOf(context).width < 480;

    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) navigate(0);
      },
      child: Scaffold(
        extendBody: true,
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 88),
          child: FloatingActionButton.small(
            tooltip: 'Talk to FITORA Stylist',
            onPressed: () => openStylist(context, app, () => navigate(2)),
            child: const Icon(Icons.auto_awesome_outlined),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(78),
          child: AnimatedContainer(
            duration: reduced ? Duration.zero : MotionTokens.medium,
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor.withValues(
                alpha: scrolled ? .94 : .82,
              ),
              boxShadow: scrolled
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? .28 : .06,
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: AppBar(
              backgroundColor: Colors.transparent,
              toolbarHeight: 78,
              titleSpacing: narrow ? 12 : 24,
              title: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BrandMark(size: narrow ? 25 : 30),
                    SizedBox(width: narrow ? 7 : 10),
                    Text(
                      'FITORA',
                      style: TextStyle(
                        fontFamily: 'Playfair',
                        fontSize: narrow ? 19 : 23,
                        letterSpacing: narrow ? 2.4 : 3.6,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Universal fashion search',
                  padding: narrow ? EdgeInsets.zero : null,
                  constraints: narrow
                      ? const BoxConstraints(minWidth: 36, minHeight: 36)
                      : null,
                  visualDensity: narrow ? VisualDensity.compact : null,
                  onPressed: () =>
                      openFashionSearch(context, app, () => navigate(2)),
                  icon: const Icon(Icons.search),
                ),
                IconButton(
                  tooltip: 'Notifications center',
                  padding: narrow ? EdgeInsets.zero : null,
                  constraints: narrow
                      ? const BoxConstraints(minWidth: 36, minHeight: 36)
                      : null,
                  visualDensity: narrow ? VisualDensity.compact : null,
                  onPressed: () => openNotificationsCenter(context, app),
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.notifications_none_rounded),
                      if (app.unreadNotifications > 0)
                        Positioned(
                          right: -1,
                          top: -1,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.scaffoldBackgroundColor,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (app.guest)
                  Padding(
                    padding: EdgeInsets.only(right: narrow ? 2 : 8),
                    child: Chip(
                      padding: narrow
                          ? const EdgeInsets.symmetric(horizontal: 4)
                          : null,
                      label: const Text(
                        'GUEST',
                        style: TextStyle(fontSize: 10, letterSpacing: 1),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                IconButton(
                  tooltip: 'Theme studio',
                  padding: narrow ? EdgeInsets.zero : null,
                  constraints: narrow
                      ? const BoxConstraints(minWidth: 36, minHeight: 36)
                      : null,
                  visualDensity: narrow ? VisualDensity.compact : null,
                  onPressed: () => showThemeStudio(context, app),
                  icon: const Icon(Icons.palette_outlined),
                ),
                Padding(
                  padding: EdgeInsets.only(right: narrow ? 6 : 16),
                  child: app.guest
                      ? TextButton(
                          style: narrow
                              ? TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: const Size(44, 40),
                                )
                              : null,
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
          ),
        ),
        body: CozyBackdrop(
          showDust: false,
          child: SafeArea(
            top: false,
            bottom: false,
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                final next = n.metrics.pixels > 8;
                if (next != scrolled) setState(() => scrolled = next);
                return false;
              },
              child: Column(
                children: [
                  if (app.busy) const LinearProgressIndicator(minHeight: 2),
                  AnimatedSwitcher(
                    duration: reduced ? Duration.zero : MotionTokens.medium,
                    child: app.offlineMode
                        ? _OfflineBanner(
                            key: const ValueKey('offline-banner'),
                            onDismiss: () => app.setOfflineMode(false),
                          )
                        : const SizedBox.shrink(),
                  ),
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
                    child: FadeTransition(
                      opacity: reduced
                          ? const AlwaysStoppedAnimation<double>(1)
                          : tabAnimation,
                      child: IndexedStack(
                        index: tab,
                        children: [
                          TodayPage(app: app, navigate: navigate),
                          WardrobePage(app: app),
                          StudioPage(app: app),
                          DiscoveryPage(
                            app: app,
                            openStudio: () => navigate(2),
                          ),
                          ProfilePage(app: app, openStudio: () => navigate(2)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(CozyRadius.xl),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(
                      alpha: isDark ? .84 : .88,
                    ),
                    borderRadius: BorderRadius.circular(CozyRadius.xl),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: .12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? .34 : .08,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final slotWidth = constraints.maxWidth / 5;
                      return Stack(
                        children: [
                          // Morphing pill indicator behind active tab (excluding raised Studio pill).
                          AnimatedPositioned(
                            duration: reduced
                                ? Duration.zero
                                : MotionTokens.medium,
                            curve: MotionTokens.easeOutBack,
                            left: tab * slotWidth + 2,
                            top: 1,
                            bottom: 1,
                            width: slotWidth - 4,
                            child: AnimatedOpacity(
                              duration: reduced
                                  ? Duration.zero
                                  : MotionTokens.fast,
                              opacity: tab == 2 ? 0 : 1,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer
                                      .withValues(alpha: .65),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < 5; i++)
                                Expanded(
                                  child: Semantics(
                                    selected: tab == i,
                                    button: true,
                                    label: const [
                                      'Today',
                                      'Wardrobe',
                                      'Studio',
                                      'Discover',
                                      'Profile',
                                    ][i],
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () => navigate(i),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        decoration: i == 2
                                            ? BoxDecoration(
                                                color:
                                                    theme.colorScheme.primary,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              )
                                            : null,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            AnimatedScale(
                                              scale: tab == i ? 1.14 : 1,
                                              duration: reduced
                                                  ? Duration.zero
                                                  : MotionTokens.medium,
                                              curve: MotionTokens.easeOutBack,
                                              child: Icon(
                                                const [
                                                  Icons.wb_sunny_outlined,
                                                  Icons.checkroom_outlined,
                                                  Icons.auto_awesome_outlined,
                                                  Icons.explore_outlined,
                                                  Icons.person_outline,
                                                ][i],
                                                size: 22,
                                                color: i == 2
                                                    ? theme
                                                          .colorScheme
                                                          .onPrimary
                                                    : tab == i
                                                    ? theme.colorScheme.primary
                                                    : theme
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              const [
                                                'Today',
                                                'Wardrobe',
                                                'Studio',
                                                'Discover',
                                                'Profile',
                                              ][i],
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: tab == i
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: i == 2
                                                    ? theme
                                                          .colorScheme
                                                          .onPrimary
                                                    : theme
                                                          .colorScheme
                                                          .onSurface,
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
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  final VoidCallback onDismiss;
  const _OfflineBanner({super.key, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 6, 20, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CozyLoader(kind: CozyLoaderKind.cup, size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Offline quiet mode · Your local wardrobe, Studio drafts, and moodboards work offline.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          TextButton(onPressed: onDismiss, child: const Text('Resume')),
        ],
      ),
    );
  }
}
