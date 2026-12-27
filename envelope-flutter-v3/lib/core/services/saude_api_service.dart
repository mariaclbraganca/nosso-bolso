import 'dart:convert';
import 'package:flutter/foundation.dart' show kReleaseMode, kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;
import '../constants.dart';

class SaudeApiService {
  static const String _prodUrl = 'https://nosso-bolso-api.onrender.com';

  static String get baseUrl {
    if (kReleaseMode) return _prodUrl;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return _prodUrl;
    }
    return 'http://localhost:8000';
  }

  static const String _prefix = '/api/v1/saude';

  static Map<String, String> _headers({bool json = false}) {
    final token = supabase.auth.currentSession?.accessToken;
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static const _kDefaultTimeout = Duration(seconds: 30);

  static Future<Map<String, dynamic>> _getMap(
    String path, {
    Map<String, String>? params,
    Duration? timeout,
  }) async {
    final uri = Uri.parse('$baseUrl$_prefix$path')
        .replace(queryParameters: params ?? {});
    final res = await http.get(uri, headers: _headers())
        .timeout(timeout ?? _kDefaultTimeout);
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception('GET $path failed ${res.statusCode}: ${res.body}');
  }

  static Future<Map<String, dynamic>> getHistoricoPeso(
    String membroId,
  ) => _getMap('/peso/$membroId');
}
