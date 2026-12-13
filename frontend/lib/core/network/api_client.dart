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

  Future<Map<String, dynamic>> identity(
    String action, {
    Map<String, String>? credentials,
    String? token,
  }) async {
    final uri = Uri.parse(_baseUrl).resolve('/api/v1/identity/$action');
    try {
      final response =
          await (action == 'me'
                  ? _client.get(
                      uri,
                      headers: {'Authorization': 'Bearer $token'},
                    )
                  : _client.post(
                      uri,
                      headers: credentials == null
                          ? null
                          : {'Content-Type': 'application/json'},
                      body: credentials == null
                          ? null
                          : jsonEncode(credentials),
                    ))
              .timeout(timeout);
      if (response.statusCode != (action == 'register' ? 201 : 200)) {
        throw IdentityError(switch (response.statusCode) {
          401 =>
            action == 'me'
                ? 'Session expired. Please sign in again.'
                : 'Incorrect email or password.',
          409 => 'Email already registered. Please sign in.',
          422 => 'Check your email and password.',
          503 => 'Sign-in is temporarily unavailable.',
          _ => 'Unable to connect. Please try again.',
        });
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is Map<String, dynamic>) return data;
      throw const FormatException();
    } on TimeoutException {
      throw const IdentityError('Connection timed out. Please try again.');
    } on http.ClientException {
      throw const IdentityError('Check your connection and try again.');
    } on FormatException {
      throw const IdentityError(
        'Unexpected server response. Please try again.',
      );
    }
  }

  void close() => _client.close();
}

class IdentityError implements Exception {
  const IdentityError(this.message);
  final String message;
}
