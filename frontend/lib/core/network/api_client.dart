import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class APIClient {
  APIClient({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 5),
  }) : _client = client ?? http.Client(),
       _baseUrl =
           baseUrl ??
           const String.fromEnvironment(
             'API_BASE_URL',
             defaultValue: kIsWeb ? '' : 'http://10.0.2.2:8000',
           );

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;

  Future<bool> getHealth() async {
    try {
      final uri = Uri.parse(_baseUrl).resolve('/api/v1/health');
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) return false;
      final body = jsonDecode(response.body);
      return body is Map && body['status'] == 'ok';
    } on TimeoutException {
      return false;
    } on http.ClientException {
      return false;
    } on FormatException {
      return false;
    }
  }

  void close() => _client.close();
}
