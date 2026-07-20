/// Central configuration for the ISP Hotspot application.
/// Update these values to match your gateway and payment accounts.
class AppConfig {
  AppConfig._();

  /// Hidden hotspot SSID (not broadcast).
  static const String hotspotSsid = 'Hotspot';

  /// Optional WPA2 passphrase. Leave empty for an open network.
  static const String hotspotPassphrase = '';

  /// Hotspot gateway base URL (captive portal / MikroTik / custom webserver).
  static const String gatewayBaseUrl = 'http://192.168.20.1';

  /// Endpoint that grants a short temporary internet window for KPay.
  static const String kpayRequestPath = '/kpay-request';

  static String get kpayRequestUrl => '$gatewayBaseUrl$kpayRequestPath';

  /// Duration of temporary payment access after a successful request.
  static const Duration kpayAccessDuration = Duration(minutes: 2);

  /// HTTP timeout for gateway requests.
  static const Duration gatewayTimeout = Duration(seconds: 10);

  // --- Payment account details (replace with your ISP accounts) ---

  static const String ispAccountName = 'ISP Hotspot Payments';

  static const String kbzPayAccountNumber = '09XXXXXXXXX';
  static const String wavePayAccountNumber = '09YYYYYYYYY';

  /// Asset paths for personal QR images.
  /// Replace files under assets/images/ with your real KBZPay / WavePay QR codes.
  static const String kbzPayQrAsset = 'assets/images/kbzpay_qr.png';
  static const String wavePayQrAsset = 'assets/images/wavepay_qr.png';

  static const String paymentInstruction =
      'Please enter your Phone Number or User Code in the KPay Note/Ref field when transferring.';
}
