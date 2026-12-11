import 'dart:convert';
import 'dart:js_interop';
import 'package:dio/dio.dart';

@JS('fetch')
external JSPromise<_Response> _fetch(JSString url, JSObject options);
@JS('AbortController')
extension type _Abort._(JSObject _) implements JSObject {
  external factory _Abort();
  external JSObject get signal;
  external void abort();
}
extension type _Response(JSObject _) implements JSObject {
  external int get status;
  external _Body? get body;
}
extension type _Body(JSObject _) implements JSObject {
  external _Reader getReader();
}
extension type _Reader(JSObject _) implements JSObject {
  external JSPromise<_Chunk> read();
}
extension type _Chunk(JSObject _) implements JSObject {
  external bool get done;
  external JSUint8Array? get value;
}

// Fetch ReadableStream is necessary: browser XHR/Dio buffers the complete response.
Stream<List<int>> postBytes(
  Dio dio,
  String path,
  Map<String, dynamic> data,
  Map<String, String> headers,
  CancelToken cancel,
) async* {
  final abort = _Abort();
  var closed = false;
  cancel.whenCancel.then((_) {
    if (!closed) abort.abort();
  });
  try {
    final options =
        {
              'method': 'POST',
              'headers': {'Content-Type': 'application/json', ...headers},
              'body': jsonEncode(data),
            }.jsify()
            as JSObject;
    // A typed object preserves AbortSignal instead of serializing it as JSON.
    final init = _Options(options)..signal = abort.signal;
    final response = await _fetch(
      '${dio.options.baseUrl}$path'.toJS,
      init,
    ).toDart.timeout(const Duration(seconds: 20));
    if (response.status < 200 || response.status >= 300) {
      throw StateError(switch (response.status) {
        401 => 'Your session expired. Please sign in again.',
        429 => 'Stylist is busy or quota is exhausted. Please try again later.',
        422 => 'Review consent and message limits before retrying.',
        503 =>
          'AI Stylist is unavailable. Your conversation has not been answered.',
        _ => 'The stylist request failed. Please try again.',
      });
    }
    final reader = response.body?.getReader();
    if (reader == null)
      throw StateError('Streaming is unavailable in this browser.');
    while (!cancel.isCancelled) {
      final chunk = await reader.read().toDart.timeout(
        const Duration(seconds: 85),
      );
      if (chunk.done) break;
      if (chunk.value != null) yield chunk.value!.toDart;
    }
  } finally {
    closed = true;
    abort.abort();
  }
}

extension type _Options(JSObject _) implements JSObject {
  external set signal(JSObject value);
}
