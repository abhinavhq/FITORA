import 'package:dio/dio.dart';

Stream<List<int>> postBytes(
  Dio dio,
  String path,
  Map<String, dynamic> data,
  Map<String, String> headers,
  CancelToken cancel,
) async* {
  final response = await dio.post<ResponseBody>(
    path,
    data: data,
    cancelToken: cancel,
    options: Options(
      responseType: ResponseType.stream,
      headers: headers,
      receiveTimeout: const Duration(seconds: 85),
    ),
  );
  final body = response.data;
  if (body == null) throw StateError('The stylist returned no response.');
  await for (final chunk in body.stream) {
    yield chunk;
  }
}
