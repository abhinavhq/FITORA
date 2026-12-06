import 'package:flutter/material.dart';
import '../core/controller.dart';

Future<void> inform(BuildContext context, String title, String body) =>
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: SelectableText(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
Future<bool> confirm(BuildContext context, String title, String body) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;
Future<void> saveLookDialog(BuildContext context, AppController app) async {
  final field = TextEditingController(
    text: app.draftName == 'Untitled edit' ? '' : app.draftName,
  );
  final name = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Give your edit a name'),
      content: TextField(
        controller: field,
        maxLength: 80,
        decoration: const InputDecoration(
          labelText: 'Outfit name',
          hintText: 'A Sunday kind of feeling',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (field.text.trim().isNotEmpty)
              Navigator.pop(c, field.text.trim());
          },
          child: const Text('Save outfit'),
        ),
      ],
    ),
  );
  if (name == null) return;
  final success = await app.perform(() => app.saveLook(name));
  if (success && context.mounted)
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          app.guest
              ? 'Saved in your guest workspace.'
              : 'Saved to your wardrobe.',
        ),
      ),
    );
}
