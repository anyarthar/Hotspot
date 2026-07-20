import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hotspot_app/config/app_config.dart';
import 'package:hotspot_app/models/wifi_connection_state.dart';
import 'package:hotspot_app/services/wifi_service.dart';
import 'package:permission_handler/permission_handler.dart';

/// Holds live Wi-Fi connection state for the UI.
class WifiProvider extends ChangeNotifier {
  WifiProvider({WifiService? wifiService})
      : _wifiService = wifiService ?? WifiService();

  final WifiService _wifiService;
  WifiConnectionState _state = const WifiConnectionState();
  Timer? _pollTimer;
  bool _busy = false;

  WifiConnectionState get state => _state;
  bool get isBusy => _busy;

  Future<void> initialize() async {
    await refreshStatus();
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      refreshStatus();
    });
  }

  Future<bool> _ensurePermissions() async {
    final location = await Permission.locationWhenInUse.request();
    PermissionStatus? nearby;
    try {
      nearby = await Permission.nearbyWifiDevices.request();
    } catch (_) {
      nearby = null;
    }
    // nearbyWifiDevices may be unavailable on older APIs;
    // location is the critical one for pre-Android 13 Wi-Fi access.
    return location.isGranted ||
        location.isLimited ||
        nearby?.isGranted == true;
  }

  Future<void> connect() async {
    if (_busy) return;
    _busy = true;
    _state = _state.copyWith(
      status: WifiStatus.connecting,
      message: 'Requesting permissions…',
    );
    notifyListeners();

    final allowed = await _ensurePermissions();
    if (!allowed) {
      _state = const WifiConnectionState(
        status: WifiStatus.failed,
        message: 'Location / Nearby Wi-Fi permission is required',
      );
      _busy = false;
      notifyListeners();
      return;
    }

    _state = _state.copyWith(
      status: WifiStatus.connecting,
      ssid: AppConfig.hotspotSsid,
      message: 'Connecting to ${AppConfig.hotspotSsid}…',
    );
    notifyListeners();

    _state = await _wifiService.connectToHiddenHotspot();
    _busy = false;
    notifyListeners();
  }

  Future<void> disconnect() async {
    if (_busy) return;
    _busy = true;
    notifyListeners();
    _state = await _wifiService.disconnect();
    _busy = false;
    notifyListeners();
  }

  Future<void> refreshStatus() async {
    final next = await _wifiService.getStatus();
    // Avoid clobbering an in-progress connect with a stale poll.
    if (_state.status == WifiStatus.connecting) return;
    if (next.status != _state.status ||
        next.ssid != _state.ssid ||
        next.message != _state.message) {
      _state = next;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
