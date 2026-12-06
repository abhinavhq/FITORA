import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/controller.dart';
import '../design/components.dart';
import 'dialogs.dart';
import 'garment_actions.dart';

Future<void> analyzePhoto(
  BuildContext context,
  AppController app, {
  bool fit = false,
}) async {
  if (app.guest) {
    await inform(
      context,
      fit ? 'A real second opinion' : 'Recognize your clothing',
      'AI photo analysis is available after signing into a configured private account. Guest mode never sends photographs to an AI service or simulates a response. You can still add sample pieces manually and explore Studio.',
    );
    return;
  }
  final consent = await confirm(
    context,
    'Allow external photo analysis?',
    'Your selected photograph will be stored privately and transmitted to the configured AI provider for this request. Avoid identifying details. Feedback evaluates clothing and styling, not your body. This uses one daily request. The working photo is removed after a Fit Check, or if clothing review is canceled.',
  );
  if (!consent || !context.mounted) return;
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take a photograph'),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
        ],
      ),
    ),
  );
  if (source == null) return;
  String? path;
  Uint8List? preview;
  Map<String, dynamic>? result;
  var keep = false;
  try {
    final success = await app.perform(() async {
      final photo = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (photo == null) return;
      preview = await photo.readAsBytes();
      if (preview!.length > 8 * 1024 * 1024)
        throw StateError('Choose a photograph smaller than 8 MB.');
      final uploaded = await app.api.post(
        '/images',
        FormData.fromMap({
          'file': MultipartFile.fromBytes(preview!, filename: 'clothing.jpg'),
        }),
      );
      path = uploaded['image_path'];
      result = Map<String, dynamic>.from(
        await app.api.post(fit ? '/fit-check' : '/analyze', {
          'image_path': path,
          'consent': true,
        }),
      );
    });
    if (!success || result == null || !context.mounted) return;
    if (fit) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (c) => Scaffold(
            appBar: AppBar(title: const Text('Your Fit Check')),
            body: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Image.memory(
                    preview!,
                    height: 330,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 24),
                const Eyebrow('CLOTHING, CONSIDERED'),
                const SectionTitle('What’s working'),
                ...(result!['works_well'] as List).map(
                  (s) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(s),
                  ),
                ),
                const SectionTitle('Try a fresh perspective'),
                ...(result!['improvements'] as List).map(
                  (s) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: Text(s),
                  ),
                ),
                const SizedBox(height: 16),
                Text(result!['uncertainty']),
                const SizedBox(height: 12),
                const Text(
                  'Subjective styling guidance. Your original working photograph is deleted when you leave this result. Text feedback remains in your private history until deleted.',
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      keep = await editGarment(
        context,
        app,
        recognized: {...result!, 'image_path': path},
      );
    }
  } finally {
    if (path != null && !keep) {
      try {
        await app.api.delete('/images', {'image_path': path, 'consent': false});
      } catch (_) {
        final pending = app.prefs.getStringList(app.key('pendingImages')) ?? [];
        if (!pending.contains(path)) {
          pending.add(path!);
          await app.prefs.setStringList(app.key('pendingImages'), pending);
        }
        app.error =
            'Analysis ended, but the working photo could not be deleted. Open Privacy to retry image deletion.';
        app.preview(app.previewTheme);
      }
    }
  }
}
