import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide MultipartFile;
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

const apiUrl = String.fromEnvironment('API_URL');
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const configured = apiUrl != '' && supabaseUrl != '' && supabaseKey != '';

class SecureSession extends LocalStorage {
  final storage = const FlutterSecureStorage();
  @override Future<void> initialize() async {}
  @override Future<bool> hasAccessToken() async => await accessToken() != null;
  @override Future<String?> accessToken() => storage.read(key: 'fitora-session');
  @override Future<void> persistSession(String value) => storage.write(key: 'fitora-session', value: value);
  @override Future<void> removePersistedSession() => storage.delete(key: 'fitora-session');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (configured) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey,
      authOptions: FlutterAuthClientOptions(localStorage: SecureSession()));
  }
  runApp(const ProviderScope(child: FitoraApp()));
}

final clientProvider = Provider((ref) {
  final dio = Dio(BaseOptions(baseUrl: '$apiUrl/api/v1', connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 55)));
  dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }));
  return dio;
});
final wardrobeProvider = FutureProvider<List<dynamic>>((ref) async =>
  (await ref.read(clientProvider).get('/wardrobe')).data as List<dynamic>);

final router = GoRouter(routes: [GoRoute(path: '/', builder: (_, state) => const Home())]);

class FitoraApp extends StatelessWidget {
  const FitoraApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp.router(
    title: 'FITORA', debugShowCheckedModeBanner: false, routerConfig: router,
    theme: theme(Brightness.light), darkTheme: theme(Brightness.dark));
  ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ThemeData(useMaterial3: true, brightness: brightness,
      scaffoldBackgroundColor: Color(dark ? 0xFF101010 : 0xFFF8F7F4),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFA8B5A2), brightness: brightness),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))),
      cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.symmetric(vertical: 8)),
      textTheme: const TextTheme(headlineLarge: TextStyle(fontFamily: 'serif', fontSize: 42), headlineMedium: TextStyle(fontFamily: 'serif', fontSize: 30)));
  }
}

class Home extends ConsumerStatefulWidget {
  const Home({super.key});
  @override ConsumerState<Home> createState() => _HomeState();
}
class _HomeState extends ConsumerState<Home> {
  int tab = 0;
  bool busy = false;
  String? error;
  List<dynamic> generated = [];
  List<dynamic> saved = [];
  final email = TextEditingController(), password = TextEditingController();
  bool get signedIn => configured && Supabase.instance.client.auth.currentSession != null;
  @override void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try { await action(); } catch (e) {
      if (mounted) setState(() => error = e is DioException ? '${e.response?.data is Map ? e.response?.data['detail'] : 'Connection failed. Please retry.'}' : e is AuthException ? e.message : 'This action failed. Please retry.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> message(String title, String body) => showDialog<void>(context: context, builder: (c) => AlertDialog(title: Text(title), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))]));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('F I T O R A', style: TextStyle(fontFamily: 'serif', letterSpacing: 3)), actions: [IconButton(tooltip: 'About FITORA', icon: const Icon(Icons.info_outline), onPressed: () => message('Dress better. Discover your style.', 'Your wardrobe is the starting point. Add pieces you own, then discover new combinations.'))]),
    body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: ListView(padding: const EdgeInsets.all(24), children: [
      if (busy) const LinearProgressIndicator(),
      if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      if (!configured) ...[heading('Your style,\nbeautifully considered.'), const Text('Configure API_URL, SUPABASE_URL and SUPABASE_ANON_KEY to connect your private wardrobe.'), const SizedBox(height: 24), const Text('No sample inventory is being presented as your clothing.')]
      else if (!signedIn) ...auth()
      else ...content(),
    ])))),
    bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (value) => setState(() => tab = value), destinations: const [
      NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), label: 'Today'), NavigationDestination(icon: Icon(Icons.checkroom), label: 'Wardrobe'),
      NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Create'), NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Discover'), NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile')]),
  );
  Widget heading(String title) => Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Text(title, style: Theme.of(context).textTheme.headlineLarge));
  Widget button(String title, VoidCallback action, [IconData icon = Icons.arrow_forward]) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: FilledButton.icon(onPressed: busy ? null : action, icon: Icon(icon), label: Padding(padding: const EdgeInsets.all(14), child: Text(title))));
  List<Widget> auth() => [heading('A little intention.\nA better outfit.'), const Text('Sign in to build your private wardrobe.'), const SizedBox(height: 24),
    TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')), const SizedBox(height: 12),
    TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
    button('Sign in', () => run(() async { await Supabase.instance.client.auth.signInWithPassword(email: email.text.trim(), password: password.text); ref.invalidate(wardrobeProvider); })),
    button('Create account', () => run(() async { await Supabase.instance.client.auth.signUp(email: email.text.trim(), password: password.text); if (mounted) await message('Check your email', 'Confirm your address before signing in.'); })),
    TextButton(onPressed: () => message('A sample styling principle', 'Try a neutral shirt with relaxed trousers and clean sneakers. This is a general example, not a recommendation from your wardrobe.'), child: const Text('Explore a styling tip first'))];
  List<Widget> content() {
    if (tab == 1) return [heading('Your wardrobe.'), const Text('Good style starts with what you own.'), button('Add a piece', addClothing, Icons.add), ref.watch(wardrobeProvider).when(
      loading: () => const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())),
      error: (_, stack) => button('Could not load wardrobe. Retry', () => ref.invalidate(wardrobeProvider)),
      data: (items) => items.isEmpty ? const Padding(padding: EdgeInsets.all(32), child: Text('A fresh start. Add your first top, bottom or pair of shoes.')) : Column(children: items.map((item) => Card(child: ListTile(leading: const Icon(Icons.checkroom), title: Text(item['name']), subtitle: Text('${item['color']} · ${item['category']}'), trailing: IconButton(tooltip: 'Delete piece', icon: const Icon(Icons.delete_outline), onPressed: () => run(() async { await ref.read(clientProvider).delete('/wardrobe/${item['id']}'); ref.invalidate(wardrobeProvider); }))))).toList()))];
    if (tab == 2) return [heading('Make it yours.'), const Text('Thoughtful combinations, from your own wardrobe.'),
      button('Generate an everyday outfit', () => run(() async { await ref.read(wardrobeProvider.future); final response = await ref.read(clientProvider).post('/outfits/generate', data: {'occasion': 'casual'}); setState(() => generated = response.data['outfits']); if (generated.isEmpty) await message('A few essentials first', response.data['message']); })),
      button('AI Fit Check', () => photo(true), Icons.auto_awesome_outlined), button('Recognize a clothing photo', () => photo(false), Icons.camera_alt_outlined), button('Add clothing manually', addClothing, Icons.add),
      ...generated.map((outfit) => Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(outfit['name'], style: Theme.of(context).textTheme.headlineMedium), Text(outfit['explanation']),
        ...((outfit['item_ids'] as List).map((id) { final matches = ref.read(wardrobeProvider).asData?.value.where((i) => i['id'] == id); return Text(matches != null && matches.isNotEmpty ? matches.first['name'] : 'Wardrobe piece $id'); })),
        button('Replace a piece', () => replacePiece(outfit), Icons.swap_horiz), button('Save outfit', () => run(() async { await ref.read(clientProvider).post('/outfits', data: {'name': outfit['name'], 'item_ids': outfit['item_ids']}); await message('Saved', 'Your outfit is now in saved outfits.'); }))]))))];
    if (tab == 3) return [heading('Discover your next chapter.'), const Text('Aesthetic discovery is planned after the core wardrobe beta. Your preferences can already guide your style profile.'), button('Edit style preferences', onboarding)];
    if (tab == 4) return [heading('Made for you.'), button('Edit style preferences', onboarding), button('Load saved outfits', () => run(() async { final response = await ref.read(clientProvider).get('/outfits'); setState(() => saved = response.data); })), ...saved.map((o) => Card(child: ListTile(title: Text(o['name']), subtitle: Text('${(o['outfit_items'] as List).length} pieces')))),
      button('Privacy & availability', () => message('Your data', 'Photos are private. External AI receives a photograph only after you consent. Account deletion, export, image history and subscriptions are pending; do not use this prerelease with sensitive data.')),
      button('Sign out', () => run(() async { await Supabase.instance.client.auth.signOut(); ref.invalidate(wardrobeProvider); generated = []; saved = []; }))];
    return [const Text('THE EVERYDAY EDIT', style: TextStyle(letterSpacing: 3)), heading('Less guessing.\nMore you.'), const Text('Rediscover the possibilities already in your wardrobe.'), const SizedBox(height: 24),
      Container(padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: Theme.of(context).colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.checkroom, size: 64), const SizedBox(height: 24), Text('Your next great outfit\nstarts here.', style: Theme.of(context).textTheme.headlineMedium), button('Open your wardrobe', () => setState(() => tab = 1))])),
      button('Find a fresh combination', () { ref.invalidate(wardrobeProvider); setState(() => tab = 2); }), TextButton(onPressed: onboarding, child: const Text('Tell us what feels like you'))];
  }
  Future<void> replacePiece(dynamic outfit) async {
    final inventory = ref.read(wardrobeProvider).asData?.value ?? [];
    final ids = List<String>.from(outfit['item_ids']);
    if (inventory.isEmpty) return;
    await showDialog<void>(context: context, builder: (c) => AlertDialog(
      title: const Text('Replace a piece'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (var index = 0; index < ids.length; index++)
          ...inventory.where((item) => item['id'] == ids[index]).map((current) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: DropdownButtonFormField<String>(initialValue: ids[index],
              decoration: InputDecoration(labelText: current['category']),
              items: inventory.where((item) => item['category'] == current['category'] && (item['id'] == ids[index] || !ids.contains(item['id'])))
                .map((item) => DropdownMenuItem<String>(value: item['id'], child: Text(item['name']))).toList(),
              onChanged: (value) { if (value != null) ids[index] = value; }),
          )),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        FilledButton(onPressed: () { setState(() => outfit['item_ids'] = ids); Navigator.pop(c); }, child: const Text('Use combination'))],
    ));
  }
  Future<void> onboarding() async {
    final selected = <String>{};
    await showDialog<void>(context: context, builder: (c) => StatefulBuilder(builder: (c, update) => AlertDialog(title: const Text('What feels like you?'), content: Wrap(spacing: 8, children: ['Minimalism', 'Streetwear', 'Quiet Luxury', 'Vintage', 'Smart Casual', 'Workwear'].map((s) => FilterChip(label: Text(s), selected: selected.contains(s), onSelected: (v) => update(() { v ? selected.add(s) : selected.remove(s); }))).toList()), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Skip')), FilledButton(onPressed: () { Navigator.pop(c); run(() async { await ref.read(clientProvider).put('/profile', data: {'aesthetics': selected.toList()}); }); }, child: const Text('Save preferences'))])));
  }
  Future<void> addClothing({Map<String, dynamic>? attributes}) async {
    final name = TextEditingController(), category = TextEditingController(text: attributes?['category'] ?? 'shirt'), color = TextEditingController(text: attributes?['color'] ?? '');
    await showDialog<void>(context: context, builder: (c) => AlertDialog(title: const Text('Add your piece'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [if (attributes != null) Text('AI suggestion · confidence ${attributes['confidence']}\nReview and correct before saving.'), TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')), const SizedBox(height: 12), TextField(controller: category, decoration: const InputDecoration(labelText: 'Category (shirt, jeans, sneakers…)')), const SizedBox(height: 12), TextField(controller: color, decoration: const InputDecoration(labelText: 'Color'))])), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')), FilledButton(onPressed: () { if (name.text.trim().isEmpty || color.text.trim().isEmpty || category.text.trim().isEmpty) return; final data = {'name': name.text.trim(), 'category': category.text.trim().toLowerCase(), 'color': color.text.trim(), 'image_path': attributes?['image_path']}; Navigator.pop(c); run(() async { await ref.read(clientProvider).post('/wardrobe', data: data); ref.invalidate(wardrobeProvider); }); }, child: const Text('Save'))]));
    // Dialog route disposal can finish after the returned future completes.
  }
  Future<void> photo(bool fit) async {
    final consent = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('Allow external AI analysis?'), content: const Text('The selected photo will be stored privately and sent to the configured AI provider for this analysis. Avoid including identifying details. Feedback is subjective styling guidance. Analysis uses one daily request.'), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Choose photo'))]));
    if (consent != true) return;
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (file == null) return;
    Map<String, dynamic>? recognition;
    await run(() async {
      final client = ref.read(clientProvider);
      final image = await client.post('/images', data: FormData.fromMap({'file': await MultipartFile.fromFile(file.path)}));
      final response = await client.post(fit ? '/fit-check' : '/analyze', data: {'image_path': image.data['image_path'], 'consent': true});
      if (fit) { if (mounted) await message('Your Fit Check', 'What works\n${(response.data['works_well'] as List).join('\n')}\n\nTry next\n${(response.data['improvements'] as List).join('\n')}\n\n${response.data['uncertainty']}'); }
      else { recognition = {...Map<String, dynamic>.from(response.data), 'image_path': image.data['image_path']}; }
    });
    if (recognition != null && mounted) await addClothing(attributes: recognition);
  }
}
