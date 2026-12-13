import 'dart:ui' show Rect;
import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';

Future<void> exportPng(Uint8List bytes, String filename) async {
  await exportBytes(bytes, filename, 'image/png', title: 'FITORA Fashion DNA');
}

Future<void> exportBytes(
  Uint8List bytes,
  String filename,
  String mime, {
  String title = 'FITORA Magazine',
}) async {
  await SharePlus.instance
      .share(
        ShareParams(
          sharePositionOrigin: const Rect.fromLTWH(1, 1, 1, 1),
          files: [XFile.fromData(bytes, mimeType: mime)],
          fileNameOverrides: [filename],
          title: title,
        ),
      )
      .timeout(const Duration(seconds: 30));
}
