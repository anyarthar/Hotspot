import 'package:flutter/services.dart';
import 'package:hotspot_app/config/app_config.dart';
import 'package:hotspot_app/models/wifi_connection_state.dart';

/// Bridges Flutter to Android WifiNetworkSpecifier / WifiManager APIs.
class WifiService {
  WifiService({MethodChannel? channel})
      : _channel = channel ??
            const MethodChannel('com.isp.hotspot_app/wifi');

  final MethodChannel _channel;

  /// Connects to the configured hidden SSID using a network specifier (Android 10+).
  Future<WifiConnectionState> connectToHiddenHotspot({
    String ssid = AppConfig.hotspotSsid,
    String passphrase = AppConfig.hotspotPassphrase,
  }) async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'connectHiddenWifi',
        <String, dynamic>{
          'ssid': ssid,
          'passphrase': passphrase,
          'isHidden': true,
        },
      );

      final map = result?.map((k, v) => MapEntry(k.toString(), v)) ?? {};
      final status = map['status']?.toString() ?? 'failed';
      final message = map['message']?.toString();

      switch (status) {
        case 'connected':
          return WifiConnectionState(
            status: WifiStatus.connected,
            ssid: map['ssid']?.toString() ?? ssid,
            message: message ?? 'Connected to $ssid',
          );
        case 'connecting':
          return WifiConnectionState(
            status: WifiStatus.connecting,
            ssid: ssid,
            message: message,
          );
        case 'unavailable':
          return WifiConnectionState(
            status: WifiStatus.unavailable,
            message: message ?? 'Wi-Fi APIs unavailable on this device',
          );
        default:
          return WifiConnectionState(
            status: WifiStatus.failed,
            message: message ?? 'Failed to connect to $ssid',
          );
      }
    } on PlatformException catch (e) {
      return WifiConnectionState(
        status: WifiStatus.failed,
        message: e.message ?? e.code,
      );
    } on MissingPluginException {
      return const WifiConnectionState(
        status: WifiStatus.unavailable,
        message: 'Native Wi-Fi plugin unavailable (Android only)',
      );
    }
  }

  /// Disconnects the temporary network suggestion / binds back to default.
  Future<WifiConnectionState> disconnect() async {
    try {
      await _channel.invokeMethod<void>('disconnectWifi');
      return const WifiConnectionState(
        status: WifiStatus.disconnected,
        message: 'Disconnected',
      );
    } on PlatformException catch (e) {
      return WifiConnectionState(
        status: WifiStatus.failed,
        message: e.message ?? e.code,
      );
    } on MissingPluginException {
      return const WifiConnectionState(
        status: WifiStatus.disconnected,
        message: 'Native Wi-Fi plugin unavailable',
      );
    }
  }

  /// Polls current connection status from the platform.
  Future<WifiConnectionState> getStatus() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getWifiStatus',
      );
      final map = result?.map((k, v) => MapEntry(k.toString(), v)) ?? {};
      final connected = map['connected'] == true;
      final ssid = map['ssid']?.toString();
      return WifiConnectionState(
        status: connected ? WifiStatus.connected : WifiStatus.disconnected,
        ssid: ssid,
        message: connected ? 'Connected to $ssid' : 'Disconnected',
      );
    } on PlatformException catch (e) {
      return WifiConnectionState(
        status: WifiStatus.failed,
        message: e.message ?? e.code,
      );
    } on MissingPluginException {
      return const WifiConnectionState(
        status: WifiStatus.unavailable,
        message: 'Native Wi-Fi plugin unavailable',
      );
    }
  }
}
