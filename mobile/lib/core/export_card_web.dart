import 'dart:async';
import 'dart:typed_data';
import 'dart:js_interop';

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, JSObject options);
}
@JS('URL.createObjectURL')
external JSString _createUrl(_Blob blob);
@JS('URL.revokeObjectURL')
external void _revokeUrl(JSString url);
@JS('document.createElement')
external _Anchor _createElement(JSString tag);
extension type _Anchor(JSObject _) implements JSObject {
  external set href(JSString value);
  external set download(JSString value);
  external void click();
}

Future<void> exportPng(Uint8List bytes, String filename) async {
  await exportBytes(bytes, filename, 'image/png');
}

Future<void> exportBytes(
  Uint8List bytes,
  String filename,
  String mime, {
  String title = 'FITORA Magazine',
}) async {
  final blob = _Blob(
    <JSAny>[bytes.toJS].toJS,
    {'type': mime}.jsify() as JSObject,
  );
  final url = _createUrl(blob);
  final anchor = _createElement('a'.toJS)
    ..href = url
    ..download = filename.toJS;
  anchor.click();
  Timer(const Duration(seconds: 30), () => _revokeUrl(url));
}
