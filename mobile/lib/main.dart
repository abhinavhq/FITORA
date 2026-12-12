import 'design/paper_shader.dart';
import 'core/atmosphere.dart';
import 'design/atmosphere_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/api.dart';
import 'core/controller.dart';
import 'design/tokens.dart';
import 'design/motion.dart';
import 'features/account_entry.dart';

final appProvider = Provider<AppController>(
  (ref) => throw StateError('AppController must be initialized'),
);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Playfair Display',
    ], await rootBundle.loadString('assets/fonts/Playfair-OFL.txt'));
    yield LicenseEntryWithLineBreaks([
      'Manrope',
    ], await rootBundle.loadString('assets/fonts/Manrope-OFL.txt'));
  });
  if (configured)
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseKey,
      authOptions: FlutterAuthClientOptions(localStorage: SecureSession()),
    );
  final controller = AppController(await SharedPreferences.getInstance());
  runApp(
    ProviderScope(
      overrides: [appProvider.overrideWithValue(controller)],
      child: const FitoraApp(),
    ),
  );
  if (!controller.guest) await controller.perform(controller.refresh);
}

class FitoraApp extends ConsumerStatefulWidget {
  const FitoraApp({super.key});
  @override
  ConsumerState<FitoraApp> createState() => _FitoraAppState();
}

class _FitoraAppState extends ConsumerState<FitoraApp> {
  late final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => AccountEntry(app: ref.read(appProvider)),
      ),
    ],
  );
  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    return AnimatedBuilder(
      animation: app,
      builder: (context, child) => MaterialApp.router(
        title: 'FITORA — Fashion Without Limits.',
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: AtmosphereTextScaler(
              MediaQuery.textScalerOf(context),
              app.effectiveAtmosphere.textScale,
            ),
          ),
          child: ShaderPreferences(
            enabled: !app.effectiveAtmosphere.lowPower,
            child: MotionPreferences(
              reduced: app.motionReduced,
              ambient: app.ambientEnabled,
              child: AtmosphereLayer(
                scene: app.effectiveAtmosphere.scene,
                animate: app.ambientEnabled,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        themeAnimationDuration: app.motionReduced
            ? Duration.zero
            : const Duration(milliseconds: 240),
        theme: app.effectiveAtmosphere.apply(
          app.palette(Brightness.light).data,
        ),
        darkTheme: app.effectiveAtmosphere.apply(
          app.systemTheme && app.previewTheme == null
              ? palettes[1].data
              : app.palette(Brightness.dark).data,
        ),
        themeMode: app.systemTheme && app.previewTheme == null
            ? ThemeMode.system
            : ThemeMode.light,
      ),
    );
  }
}
