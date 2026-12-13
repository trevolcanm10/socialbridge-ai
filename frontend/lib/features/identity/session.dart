import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../core/network/api_client.dart';

class Session extends ChangeNotifier {
  Session(this.client);
  final APIClient client;
  String? _token;
  DateTime? _deadline;
  Timer? _timer;
  String? email;
  bool expired = false;
  bool get signedIn => _token != null;

  Future<void> signIn({
    Map<String, String>? credentials,
    required bool Function() active,
  }) async {
    final result = await client.identity(
      credentials == null ? 'demo' : 'login',
      credentials: credentials,
    );
    if (!active()) return;
    final token = result['access_token'];
    final seconds = result['expires_in'];
    if (token is! String ||
        token.isEmpty ||
        seconds is! int ||
        seconds < 1 ||
        seconds > 86400 ||
        result['token_type'] != 'bearer') {
      throw const IdentityError('Invalid session response.');
    }
    final deadline = DateTime.now().add(Duration(seconds: seconds));
    final profile = await client.identity('me', token: token);
    if (!active()) return;
    final address = profile['email'];
    final demo = credentials == null;
    if (profile['id'] is! String ||
        profile['is_demo'] != demo ||
        (demo ? address != null : address is! String)) {
      throw const IdentityError('Invalid profile response.');
    }
    final remaining = deadline.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      throw const IdentityError('Session expired. Please sign in again.');
    }
    _token = token;
    email = address;
    expired = false;
    _deadline = deadline;
    _timer = Timer(remaining, () => logout(expiredSession: true));
    notifyListeners();
  }

  Future<Object?> request(
    String path, {
    String method = 'GET',
    Map<String, Object>? body,
    Duration? requestTimeout,
  }) async {
    checkExpiry();
    final token = _token;
    if (token == null) throw const ApiError(401);
    try {
      final result = await client.authenticated(
        path,
        token,
        method: method,
        body: body,
        requestTimeout: requestTimeout,
      );
      if (_token != token) throw const ApiError(401);
      return result;
    } on ApiError catch (error) {
      if (error.status == 401 && _token == token) logout(expiredSession: true);
      rethrow;
    }
  }

  void checkExpiry() {
    if (signedIn && !DateTime.now().isBefore(_deadline!)) {
      logout(expiredSession: true);
    }
  }

  void logout({bool expiredSession = false}) {
    _timer?.cancel();
    _token = null;
    _deadline = null;
    email = null;
    expired = expiredSession;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _token = null;
    super.dispose();
  }
}
