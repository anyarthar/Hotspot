import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:hotspot_app/config/app_config.dart';
import 'package:hotspot_app/models/kpay_access_state.dart';

/// Talks to the hotspot gateway to request temporary payment-window access.
class KpayAccessService {
  KpayAccessService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Requests a temporary internet window for KBZPay / WavePay transfers.
  ///
  /// Success: HTTP 200 (optionally JSON `{ "success": true }`).
  /// Cooldown: HTTP 403 / 429 or JSON `{ "success": false, "cooldown": true }`.
  Future<Duration> requestAccess({
    Uri? url,
    String method = 'POST',
  }) async {
    final target = url ?? Uri.parse(AppConfig.kpayRequestUrl);

    late final http.Response response;
    if (method.toUpperCase() == 'GET') {
      response = await _client
          .get(target)
          .timeout(AppConfig.gatewayTimeout);
    } else {
      response = await _client
          .post(
            target,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(const {'action': 'kpay-request'}),
          )
          .timeout(AppConfig.gatewayTimeout);
    }

    if (_isCooldown(response)) {
      throw const CooldownException();
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final duration = _parseDuration(response) ?? AppConfig.kpayAccessDuration;
      return duration;
    }

    throw Exception(
      'Gateway error (${response.statusCode}): ${response.body}',
    );
  }

  bool _isCooldown(http.Response response) {
    if (response.statusCode == 403 || response.statusCode == 429) {
      return true;
    }

    final body = response.body.trim();
    if (body.isEmpty) return false;

    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final cooldown = decoded['cooldown'] == true ||
            decoded['status']?.toString().toLowerCase() == 'cooldown';
        final rejected = decoded['success'] == false && cooldown;
        final message = decoded['message']?.toString().toLowerCase() ?? '';
        return cooldown ||
            rejected ||
            message.contains('cooldown');
      }
    } catch (_) {
      final lower = body.toLowerCase();
      if (lower.contains('cooldown')) return true;
    }
    return false;
  }

  Duration? _parseDuration(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final seconds = decoded['durationSeconds'] ?? decoded['seconds'];
        if (seconds is num) {
          return Duration(seconds: seconds.toInt());
        }
      }
    } catch (_) {
      // Non-JSON success bodies still grant the default window.
    }
    return null;
  }

  void dispose() {
    _client.close();
  }
}
