import 'dart:ui' show Rect;
import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';

Future<void> exportPng(Uint8List bytes, String filename) async {
  await SharePlus.instance
      .share(
        ShareParams(
          sharePositionOrigin: const Rect.fromLTWH(1, 1, 1, 1),
          files: [XFile.fromData(bytes, mimeType: 'image/png')],
          fileNameOverrides: [filename],
          title: 'FITORA Fashion DNA',
        ),
      )
      .timeout(const Duration(seconds: 30));
}
