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

  Future<Object?> authenticated(
    String path,
    String token, {
    String method = 'GET',
    Map<String, Object>? body,
    Duration? requestTimeout,
  }) async {
    final request = http.Request(
      method,
      Uri.parse(_baseUrl).resolve('/api/v1/$path'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(requestTimeout ?? timeout);
      if (response.statusCode == 204) return null;
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw ApiError(response.statusCode);
      }
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on TimeoutException {
      throw const ApiError(0);
    } on http.ClientException {
      throw const ApiError(0);
    } on FormatException {
      throw const ApiError(502);
    }
  }

  void close() => _client.close();
}

class IdentityError implements Exception {
  const IdentityError(this.message);
  final String message;
}

class ApiError implements Exception {
  const ApiError(this.status);
  final int status;
  String get message => switch (status) {
    401 => 'Session expired. Please sign in again.',
    404 => 'This item is no longer available.',
    422 => 'Check your selection and message.',
    0 => 'Check your connection and try again.',
    _ => 'Unable to complete your request. Please try again.',
  };
}
