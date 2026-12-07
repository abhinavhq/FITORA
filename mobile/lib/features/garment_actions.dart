import '../core/fashion_catalog.dart';
import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/models.dart';
import '../design/garment_art.dart';
import '../design/components.dart';
import 'dialogs.dart';

Future<bool> editGarment(
  BuildContext context,
  AppController app, {
  Garment? existing,
  Map<String, dynamic>? recognized,
}) async {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(text: existing?.name ?? ''),
      category = TextEditingController(
        text: existing?.category ?? recognized?['category'] ?? 'shirt',
      ),
      color = TextEditingController(
        text: existing?.color ?? recognized?['color'] ?? '',
      );
  var formality = existing?.formality ?? 2;
  final payload = await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(
      builder: (c, update) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          MediaQuery.viewInsetsOf(c).bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null
                      ? 'A new wardrobe favorite.'
                      : 'The details make it yours.',
                  style: Theme.of(c).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                if (recognized != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'AI suggestion · confidence ${((recognized['confidence'] as num) * 100).round()}%\nReview and correct every attribute before saving.\n${recognized['notes'] ?? ''}',
                    ),
                  ),
                for (final field in [(name, 'Name'), (color, 'Color')])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextFormField(
                      controller: field.$1,
                      maxLength: field.$2 == 'Name' ? 100 : 50,
                      validator: (s) => s == null || s.trim().isEmpty
                          ? 'Please enter ${field.$2.toLowerCase()}.'
                          : null,
                      decoration: InputDecoration(labelText: field.$2),
                    ),
                  ),
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: category.text),
                  optionsBuilder: (value) => FashionCatalog.categories
                      .where((s) => s.contains(value.text.toLowerCase()))
                      .take(8),
                  onSelected: (s) => category.text = s,
                  fieldViewBuilder: (c, controller, focus, onSubmit) =>
                      TextFormField(
                        controller: controller,
                        focusNode: focus,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          helperText:
                              'Choose a suggestion or enter your own category.',
                        ),
                        onChanged: (s) => category.text = s,
                        validator: (s) => s == null || s.trim().isEmpty
                            ? 'Please enter a category.'
                            : null,
                      ),
                ),
                const Text('Occasion formality'),
                Slider(
                  value: formality.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: [
                    '',
                    'Very casual',
                    'Casual',
                    'Smart casual',
                    'Work',
                    'Formal',
                  ][formality],
                  onChanged: (v) => update(() => formality = v.round()),
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (form.currentState!.validate())
                        Navigator.pop(c, {
                          'name': name.text.trim(),
                          'category': category.text.trim().toLowerCase(),
                          'color': color.text.trim().toLowerCase(),
                          'formality': formality,
                        });
                    },
                    child: const Text('Save piece'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  if (payload == null) return false;
  final item = Garment(
    id: existing?.id ?? 'guest-${DateTime.now().microsecondsSinceEpoch}',
    name: payload['name'],
    category: payload['category'],
    color: payload['color'],
    imagePath: existing?.imagePath ?? recognized?['image_path'],
    imageUrl: existing?.imageUrl,
    formality: payload['formality'],
    favorite: existing?.favorite ?? false,
    archived: existing?.archived ?? false,
  );
  return app.perform(() => app.saveGarment(item, editing: existing != null));
}

Future<void> showGarment(
  BuildContext context,
  AppController app,
  Garment garment,
) async {
  if (!app.guest && garment.imagePath != null) {
    final success = await app.perform(() async {
      final image = await app.api.post('/images/signed-url', {
        'image_path': garment.imagePath,
        'consent': false,
      });
      final index = app.wardrobe.indexWhere((g) => g.id == garment.id);
      if (index >= 0) {
        garment = garment.copy(imageUrl: image['url']);
        app.wardrobe[index] = garment;
      }
    });
    if (!success || !context.mounted) return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (c) => Scaffold(
        appBar: AppBar(title: const Text('The details')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Container(
              height: 350,
              decoration: BoxDecoration(
                color: app.palette(Theme.of(c).brightness).soft,
                borderRadius: BorderRadius.circular(32),
              ),
              child: Hero(
                tag: 'garment-${garment.id}',
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: GarmentArt(garment),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Eyebrow('${garment.color} / ${garment.category}'),
            const SizedBox(height: 12),
            Text(garment.name, style: Theme.of(c).textTheme.headlineLarge),
            const SizedBox(height: 14),
            Text(
              garment.imagePath == null
                  ? samplePhoto(garment) != null
                        ? 'AI-generated sample photograph · inspiration, not an owned item.'
                        : 'Illustration · Add a photograph in your private wardrobe to see your actual piece.'
                  : 'Your clothing photograph · privately stored',
            ),
            const SectionTitle('Make it part of something'),
            const Text(
              'Balance this piece with a different texture or a quieter color. Explore combinations in the Studio and decide what feels right to you.',
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                app.addPiece(garment);
                Navigator.pop(c);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Added to your Studio canvas. Open Studio to arrange it.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add to Studio'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.pop(c);
                await editGarment(context, app, existing: garment);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit details'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(c);
                await app.perform(
                  () => app.saveGarment(
                    garment.copy(archived: !garment.archived),
                    editing: true,
                  ),
                );
              },
              child: Text(
                garment.archived ? 'Restore to wardrobe' : 'Archive piece',
              ),
            ),
            TextButton(
              onPressed: () async {
                final allowed = await confirm(
                  c,
                  'Delete this piece?',
                  'This removes it from your wardrobe and deletes its associated photograph.',
                );
                if (!allowed || !c.mounted) return;
                Navigator.pop(c);
                await app.perform(() => app.deleteGarment(garment));
              },
              child: const Text('Delete piece'),
            ),
          ],
        ),
      ),
    ),
  );
}
