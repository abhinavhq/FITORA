import 'dart:convert';
import 'stream_transport.dart'
    if (dart.library.js_interop) 'stream_transport_web.dart'
    as transport;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide MultipartFile;

const apiUrl = String.fromEnvironment('API_URL');
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const configured = apiUrl != '' && supabaseUrl != '' && supabaseKey != '';

class SecureSession extends LocalStorage {
  final storage = const FlutterSecureStorage();
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<String?> accessToken() => storage.read(key: 'fitora-session');
  @override
  Future<void> persistSession(String value) =>
      storage.write(key: 'fitora-session', value: value);
  @override
  Future<void> removePersistedSession() =>
      storage.delete(key: 'fitora-session');
}

class FitoraApi {
  final Dio dio;
  FitoraApi()
    : dio = Dio(
        BaseOptions(
          baseUrl: apiUrl.isEmpty
              ? 'https://unconfigured.invalid/api/v1'
              : '$apiUrl/api/v1',
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 55),
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          if (!configured) {
            h.reject(
              DioException(
                requestOptions: o,
                error: 'Private services are not configured',
              ),
            );
            return;
          }
          final token = configured
              ? Supabase.instance.client.auth.currentSession?.accessToken
              : null;
          if (token != null) o.headers['Authorization'] = 'Bearer $token';
          h.next(o);
        },
      ),
    );
  }
  Future<dynamic> get(String path) async => (await dio.get(path)).data;
  Future<dynamic> post(String path, dynamic data) async =>
      (await dio.post(path, data: data)).data;
  Future<dynamic> put(String path, dynamic data) async =>
      (await dio.put(path, data: data)).data;
  Future<dynamic> patch(String path, dynamic data) async =>
      (await dio.patch(path, data: data)).data;
  Future<void> delete(String path, [dynamic data]) async {
    await dio.delete(path, data: data);
  }

  Stream<Map<String, dynamic>> stylistEvents(
    Map<String, dynamic> body,
    CancelToken cancel,
  ) async* {
    if (!configured) throw StateError('Private services are not configured.');
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null) throw StateError('Sign in to use AI Stylist.');
    var ended = false;
    final lines = transport
        .postBytes(dio, '/stylist/stream', body, {
          'Authorization': 'Bearer $token',
        }, cancel)
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      if (line.isEmpty) continue;
      if (line.length > 100000)
        throw StateError('Stylist event exceeded its limit.');
      final event = Map<String, dynamic>.from(jsonDecode(line));
      if (event['type'] == 'done') ended = true;
      yield event;
    }
    if (!ended && !cancel.isCancelled)
      throw StateError('The response ended before completion.');
  }

  static String error(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['detail'] is String) return data['detail'];
      if (e.response?.statusCode == 401)
        return 'Your session expired. Please sign in again.';
      return 'Could not connect. Check your connection and try again.';
    }
    if (e is AuthException) return e.message;
    return e is StateError
        ? e.message
        : 'This action could not finish. Please try again.';
  }
}
