import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Raster pages preserve the actual Flutter layout. This is not tagged/searchable PDF.
Future<Uint8List> magazinePdf(List<Uint8List> pages) async {
  if (pages.isEmpty || pages.length > 6)
    throw ArgumentError('Use 1 to 6 pages');
  final document = pw.Document(
    title: 'FITORA private magazine',
    author: 'FITORA',
  );
  for (final bytes in pages) {
    document.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(540, 756),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.contain),
      ),
    );
  }
  return document.save();
}
