/// Wi-Fi connection lifecycle for the hidden hotspot SSID.
enum WifiStatus {
  disconnected,
  connecting,
  connected,
  failed,
  unavailable,
}

class WifiConnectionState {
  const WifiConnectionState({
    this.status = WifiStatus.disconnected,
    this.ssid,
    this.message,
  });

  final WifiStatus status;
  final String? ssid;
  final String? message;

  bool get isConnected => status == WifiStatus.connected;

  WifiConnectionState copyWith({
    WifiStatus? status,
    String? ssid,
    String? message,
  }) {
    return WifiConnectionState(
      status: status ?? this.status,
      ssid: ssid ?? this.ssid,
      message: message,
    );
  }

  String get label {
    switch (status) {
      case WifiStatus.connected:
        return 'Connected';
      case WifiStatus.connecting:
        return 'Connecting…';
      case WifiStatus.failed:
        return 'Connection Failed';
      case WifiStatus.unavailable:
        return 'Wi-Fi Unavailable';
      case WifiStatus.disconnected:
        return 'Disconnected';
    }
  }
}
