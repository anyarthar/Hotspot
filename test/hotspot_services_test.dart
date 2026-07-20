import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hotspot_app/models/kpay_access_state.dart';
import 'package:hotspot_app/models/wifi_connection_state.dart';
import 'package:hotspot_app/services/kpay_access_service.dart';

void main() {
  group('WifiConnectionState', () {
    test('label maps status correctly', () {
      expect(
        const WifiConnectionState(status: WifiStatus.connected).label,
        'Connected',
      );
      expect(
        const WifiConnectionState(status: WifiStatus.disconnected).label,
        'Disconnected',
      );
    });
  });

  group('KpayAccessState', () {
    test('formats countdown as mm:ss', () {
      const state = KpayAccessState(
        status: KpayRequestStatus.active,
        remaining: Duration(minutes: 2),
      );
      expect(state.countdownLabel, '02:00');
      expect(
        const KpayAccessState(remaining: Duration(seconds: 65)).countdownLabel,
        '01:05',
      );
    });
  });

  group('KpayAccessService', () {
    test('returns duration on HTTP 200', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/kpay-request');
        return http.Response(
          jsonEncode({'success': true, 'durationSeconds': 120}),
          200,
        );
      });

      final service = KpayAccessService(client: client);
      final duration = await service.requestAccess(
        url: Uri.parse('http://192.168.20.1/kpay-request'),
      );
      expect(duration, const Duration(seconds: 120));
    });

    test('throws CooldownException on 403', () async {
      final client = MockClient(
        (_) async => http.Response('cooldown', 403),
      );
      final service = KpayAccessService(client: client);

      expect(
        () => service.requestAccess(
          url: Uri.parse('http://192.168.20.1/kpay-request'),
        ),
        throwsA(isA<CooldownException>()),
      );
    });

    test('throws CooldownException when JSON marks cooldown', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'success': false, 'cooldown': true}),
          200,
        ),
      );
      final service = KpayAccessService(client: client);

      expect(
        () => service.requestAccess(
          url: Uri.parse('http://192.168.20.1/kpay-request'),
        ),
        throwsA(
          isA<CooldownException>().having(
            (e) => e.message,
            'message',
            contains('Cooldown'),
          ),
        ),
      );
    });
  });
}
