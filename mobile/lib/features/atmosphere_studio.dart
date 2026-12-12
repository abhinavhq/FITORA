import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/controller.dart';
import '../core/atmosphere.dart';
import '../core/api.dart';
import '../design/components.dart';

Future<void> openAtmosphereStudio(
  BuildContext context,
  AppController app,
) async {
  try {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AtmosphereStudioPage(app: app)),
    );
  } finally {
    app.previewAtmosphere(null);
  }
}

class AtmosphereStudioPage extends StatefulWidget {
  final AppController app;
  const AtmosphereStudioPage({super.key, required this.app});
  @override
  State<AtmosphereStudioPage> createState() => _AtmosphereStudioPageState();
}

class _AtmosphereStudioPageState extends State<AtmosphereStudioPage> {
  late AtmosphereSettings draft;
  final presetName = TextEditingController(),
      importText = TextEditingController();
  List<Map<String, dynamic>> presets = [];
  String? error, notice;
  bool busy = false;
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    draft = app.atmosphere;
    try {
      final raw = app.prefs.getString('atmospherePresets');
      if (raw != null) {
        for (final entry in jsonDecode(raw) as List) {
          final settings = AtmosphereSettings.fromJson(
            Map<String, dynamic>.from(entry['settings']),
          );
          if (entry['name'] is String && (entry['name'] as String).length <= 60)
            presets.add({'name': entry['name'], 'settings': settings.toJson()});
        }
      }
    } catch (_) {
      error = 'Some saved presets could not be restored.';
    }
  }

  @override
  void dispose() {
    presetName.dispose();
    importText.dispose();
    super.dispose();
  }

  void preview(AtmosphereSettings value) {
    setState(() {
      draft = value;
      error = null;
      notice = 'Live preview · Apply to keep these settings.';
    });
    app.previewAtmosphere(value);
  }

  Future<void> act(Future<void> Function() work) async {
    setState(() => busy = true);
    try {
      await work();
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is FormatException ? e.message : FitoraApi.error(e),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Atmosphere Studio'),
      actions: [
        IconButton(
          tooltip: 'Apply atmosphere settings',
          onPressed: busy
              ? null
              : () => act(() async {
                  await app.setAtmosphere(draft);
                  if (mounted)
                    setState(
                      () =>
                          notice = 'Atmosphere settings saved on this device.',
                    );
                }),
          icon: const Icon(Icons.check),
        ),
      ],
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Eyebrow('YOUR SPACE. YOUR PACE.'),
            const SizedBox(height: 12),
            Text(
              'Make room\nfor your own mood.',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 14),
            const Text(
              'A live, reversible preview of typography, ambient overlays and Today shortcuts. Existing theme palettes stay separate and remain available. These controls do not change 3D rendering quality or add sound.',
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => act(() async {
                          await app.setAtmosphere(draft);
                          if (mounted)
                            setState(
                              () => notice =
                                  'Atmosphere settings saved on this device.',
                            );
                        }),
                  child: const Text('Apply atmosphere'),
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () {
                          app.previewAtmosphere(null);
                          Navigator.pop(context);
                        },
                  child: const Text('Cancel preview'),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => preview(const AtmosphereSettings()),
                  child: const Text('Preview defaults'),
                ),
              ],
            ),
            if (notice != null) Text(notice!),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (busy) const LinearProgressIndicator(),
            const SizedBox(height: 18),
            const SectionTitle('Typography'),
            Wrap(
              spacing: 8,
              children: [
                for (final type in {
                  'original': 'Original editorial',
                  'modern': 'Modern text / Manrope',
                  'literary': 'Literary text / Playfair',
                }.entries)
                  ChoiceChip(
                    label: Text(type.value),
                    selected: draft.typography == type.key,
                    onSelected: busy
                        ? null
                        : (_) => preview(draft.copy(typography: type.key)),
                  ),
              ],
            ),
            Text('Additional text size · ${(draft.textScale * 100).round()}%'),
            Slider(
              value: draft.textScale,
              min: 1,
              max: 1.3,
              divisions: 6,
              label: '${(draft.textScale * 100).round()}%',
              onChanged: busy ? null : (v) => preview(draft.copy(textScale: v)),
            ),
            const Text(
              'Multiplies the operating system’s text scaling without reducing it. Larger accessibility text can still scroll.',
            ),
            const SectionTitle('Ambient scenes'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final scene in [
                  'none',
                  'rain',
                  'snow',
                  'petals',
                  'fireflies',
                ])
                  ChoiceChip(
                    label: Text(scene),
                    selected: draft.scene == scene,
                    onSelected: busy
                        ? null
                        : (_) => preview(draft.copy(scene: scene)),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Low power atmosphere'),
              subtitle: const Text(
                'Stops ambient loops throughout the app; scene accents become static. Reduced motion continues to take priority.',
              ),
              value: draft.lowPower,
              onChanged: busy ? null : (v) => preview(draft.copy(lowPower: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Navigation haptics'),
              subtitle: const Text(
                'Controls feedback when switching primary dock tabs on supported devices.',
              ),
              value: draft.haptics,
              onChanged: busy ? null : (v) => preview(draft.copy(haptics: v)),
            ),
            const SectionTitle('Your Today shortcuts'),
            const Text(
              'Enable only what you use. Drag the selected shortcuts to choose their order.',
            ),
            for (final entry in featureNames.entries)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(entry.value),
                value: draft.shortcuts.contains(entry.key),
                onChanged: busy
                    ? null
                    : (v) => preview(
                        draft.copy(
                          shortcuts: v == true
                              ? [...draft.shortcuts, entry.key]
                              : draft.shortcuts
                                    .where((s) => s != entry.key)
                                    .toList(),
                        ),
                      ),
              ),
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              onReorder: (oldIndex, newIndex) {
                if (busy) return;
                final order = List<String>.of(draft.shortcuts);
                if (newIndex > oldIndex) newIndex--;
                final value = order.removeAt(oldIndex);
                order.insert(newIndex, value);
                preview(draft.copy(shortcuts: order));
              },
              children: [
                for (final key in draft.shortcuts)
                  ListTile(
                    key: ValueKey(key),
                    title: Text(featureNames[key]!),
                    leading: const Icon(Icons.drag_indicator),
                  ),
              ],
            ),
            const SectionTitle('Personal presets'),
            TextField(
              controller: presetName,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Preset name'),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => act(() async {
                      final name = presetName.text.trim();
                      if (name.isEmpty)
                        throw StateError('Name this preset first.');
                      if (presets.length >= 10)
                        throw StateError(
                          'Remove an old preset first (10 maximum).',
                        );
                      final next = [
                        ...presets,
                        {'name': name, 'settings': draft.toJson()},
                      ];
                      await app.prefs.setString(
                        'atmospherePresets',
                        jsonEncode(next),
                      );
                      setState(() => presets = next);
                    }),
              child: const Text('Save preview as preset'),
            ),
            for (var i = 0; i < presets.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(presets[i]['name']),
                onTap: () => preview(
                  AtmosphereSettings.fromJson(
                    Map<String, dynamic>.from(presets[i]['settings']),
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'Remove atmosphere preset',
                  onPressed: busy
                      ? null
                      : () => act(() async {
                          final next = List<Map<String, dynamic>>.of(presets)
                            ..removeAt(i);
                          await app.prefs.setString(
                            'atmospherePresets',
                            jsonEncode(next),
                          );
                          setState(() => presets = next);
                        }),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            const SectionTitle('Import / export settings'),
            const Text(
              'Versioned settings JSON contains only supported visual settings and shortcut names. It does not contain account data, credentials, wardrobe content or remote media.',
            ),
            TextButton.icon(
              onPressed: () => act(() async {
                await Clipboard.setData(
                  ClipboardData(
                    text: const JsonEncoder.withIndent(
                      '  ',
                    ).convert(draft.toJson()),
                  ),
                );
                if (mounted) setState(() => notice = 'Settings JSON copied.');
              }),
              icon: const Icon(Icons.copy),
              label: const Text('Copy settings JSON'),
            ),
            TextField(
              controller: importText,
              minLines: 3,
              maxLines: 8,
              maxLength: 3000,
              decoration: const InputDecoration(
                labelText: 'Paste settings JSON',
              ),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => act(() async {
                      final decoded = jsonDecode(importText.text);
                      if (decoded is! Map<String, dynamic>)
                        throw const FormatException('Paste a settings object.');
                      preview(AtmosphereSettings.fromJson(decoded));
                    }),
              child: const Text('Validate and preview import'),
            ),
          ],
        ),
      ),
    ),
  );
}
