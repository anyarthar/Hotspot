# ISP Hotspot App (Flutter)

Android-first Flutter app for an ISP hotspot system. Customers can:

1. Connect to a **hidden SSID** named `Hotspot` (WPA2 or open)
2. Request a **2-minute temporary KPay access window** from the gateway
3. Pay via **KBZPay / WavePay** QR codes and copyable account numbers
4. Open the **captive portal** (`http://192.168.20.1`) inside an in-app WebView

## Project structure

```
lib/
  config/app_config.dart          # SSID, gateway URL, payment accounts
  models/                         # Wi-Fi + KPay state models
  services/wifi_service.dart      # MethodChannel → Android Wifi APIs
  services/kpay_access_service.dart
  providers/                      # Provider state management
  screens/                        # Wi-Fi, Payment, Captive Portal tabs
  widgets/                        # Status banner, countdown, QR, account tiles
android/app/src/main/kotlin/.../MainActivity.kt
                                  # WifiNetworkSpecifier / legacy WifiManager
assets/images/                    # Replace with your real payment QR PNGs
```

## Step-by-step implementation / setup

### 1. Prerequisites

- Flutter 3.32+ (Dart 3.8+)
- Android Studio / SDK (API 23+, recommend API 34)
- A physical Android device (Wi-Fi connect APIs behave poorly on emulators)

### 2. Configure ISP settings

Edit [`lib/config/app_config.dart`](lib/config/app_config.dart):

| Setting | Default | Notes |
|---|---|---|
| `hotspotSsid` | `Hotspot` | Hidden SSID name |
| `hotspotPassphrase` | `''` | Empty = open; set for WPA2-PSK |
| `gatewayBaseUrl` | `http://192.168.20.1` | Captive portal / gateway |
| `kpayRequestPath` | `/kpay-request` | Temporary access endpoint |
| `kbzPayAccountNumber` / `wavePayAccountNumber` | placeholders | Your merchant numbers |
| `ispAccountName` | `ISP Hotspot Payments` | Shown on Payment tab |

Replace placeholder QR images:

- `assets/images/kbzpay_qr.png`
- `assets/images/wavepay_qr.png`

### 3. Gateway contract (`/kpay-request`)

The app sends **POST** (default) or **GET** to `http://192.168.20.1/kpay-request`.

**Success (HTTP 2xx):**

```json
{ "success": true, "durationSeconds": 120 }
```

If the body is empty or non-JSON, the app still starts a **2-minute** countdown.

**Cooldown / reject (HTTP 403 or 429, or JSON):**

```json
{ "success": false, "cooldown": true, "message": "cooldown" }
```

The UI shows:

> You are in Cooldown period. Please wait before trying again.

Use this for your 1-hour / 5-hour server-side cooldown policy.

### 4. Android permissions

Declared in [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml):

- `INTERNET`, `ACCESS_NETWORK_STATE`, `CHANGE_NETWORK_STATE`
- `ACCESS_WIFI_STATE`, `CHANGE_WIFI_STATE`
- `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`
- `NEARBY_WIFI_DEVICES` (Android 13+)
- Cleartext HTTP allowed for `192.168.20.1` via `network_security_config.xml`

Runtime location / nearby-Wi-Fi permissions are requested before connect.

### 5. Hidden SSID connect (native)

[`MainActivity.kt`](android/app/src/main/kotlin/com/isp/hotspot_app/MainActivity.kt):

- **Android 10+:** `WifiNetworkSpecifier` + `ConnectivityManager.requestNetwork`
- Marks the SSID as hidden (`.setIsHiddenSsid(true)`)
- Supports open or WPA2 passphrase
- Binds the process to that network so gateway HTTP works
- **Android 9 and below:** legacy `WifiConfiguration` fallback

Flutter MethodChannel: `com.isp.hotspot_app/wifi`

Methods: `connectHiddenWifi`, `disconnectWifi`, `getWifiStatus`

### 6. Run the app

```bash
flutter pub get
flutter run -d <android-device-id>
```

Release build:

```bash
flutter build apk --release
# or
flutter build appbundle --release
```

### 7. In-app tabs

| Tab | Purpose |
|---|---|
| **Wi-Fi** | Connect/disconnect hidden SSID, request 2-min KPay access, live countdown + status |
| **Payment** | KBZPay / WavePay QR, account name/number, Copy to Clipboard, transfer instructions |
| **Portal** | WebView for `http://192.168.20.1` voucher login / session status |

## iOS notes

Hidden SSID programmatic join is **Android-focused**. iOS Info.plist includes ATS exceptions and location/local-network usage strings so the captive portal WebView and HTTP gateway calls can work when the device is already on the hotspot. Full Hotspot Configuration entitlement would be required for programmatic join on iOS (not included).

## State management

- `WifiProvider` — connection status polling + connect/disconnect
- `KpayAccessProvider` — request lifecycle + 1-second countdown ticker
- Wired with `provider` (`MultiProvider` in `main.dart`)

## Testing

```bash
flutter test
flutter analyze
```

## Troubleshooting

| Symptom | Likely fix |
|---|---|
| Connect fails immediately | Grant Location (and Nearby Wi-Fi on Android 13+); ensure AP is in range |
| System panel asks to join | Expected on Android 10+ with `WifiNetworkSpecifier` — user must approve |
| KPay request times out | Confirm device is bound to hotspot and gateway is at `192.168.20.1` |
| WebView blocked / cleartext | Already enabled in manifest + network security config |
| Cooldown dialog every time | Gateway returning 403/429 or `{ cooldown: true }` — check server policy |
