package com.isp.hotspot_app

import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.wifi.WifiConfiguration
import android.net.wifi.WifiManager
import android.net.wifi.WifiNetworkSpecifier
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Native Wi-Fi bridge for hidden SSID "Hotspot".
 *
 * Android 10+ (API 29+): WifiNetworkSpecifier + NetworkCallback
 * Android 9 and below: legacy WifiConfiguration (deprecated but still used)
 */
class MainActivity : FlutterActivity() {
    private val channelName = "com.isp.hotspot_app/wifi"

    private var connectivityManager: ConnectivityManager? = null
    private var wifiManager: WifiManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var boundNetwork: Network? = null
    private var lastSsid: String? = null
    private var connected = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        connectivityManager =
            getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        wifiManager =
            applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "connectHiddenWifi" -> {
                        val ssid = call.argument<String>("ssid") ?: "Hotspot"
                        val passphrase = call.argument<String>("passphrase") ?: ""
                        val isHidden = call.argument<Boolean>("isHidden") ?: true
                        connectHiddenWifi(ssid, passphrase, isHidden, result)
                    }
                    "disconnectWifi" -> {
                        disconnectWifi()
                        result.success(null)
                    }
                    "getWifiStatus" -> {
                        result.success(
                            mapOf(
                                "connected" to isCurrentlyConnected(),
                                "ssid" to resolveCurrentSsid(),
                            ),
                        )
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun connectHiddenWifi(
        ssid: String,
        passphrase: String,
        isHidden: Boolean,
        result: MethodChannel.Result,
    ) {
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_WIFI)) {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "message" to "Device has no Wi-Fi hardware",
                ),
            )
            return
        }

        val wm = wifiManager
        if (wm == null) {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "message" to "WifiManager unavailable",
                ),
            )
            return
        }

        if (!wm.isWifiEnabled) {
            @Suppress("DEPRECATION")
            wm.isWifiEnabled = true
        }

        // Tear down any previous specifier binding first.
        disconnectWifi()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            connectWithNetworkSpecifier(ssid, passphrase, isHidden, result)
        } else {
            connectWithLegacyApi(ssid, passphrase, isHidden, result)
        }
    }

    private fun connectWithNetworkSpecifier(
        ssid: String,
        passphrase: String,
        isHidden: Boolean,
        result: MethodChannel.Result,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "message" to "WifiNetworkSpecifier requires Android 10+",
                ),
            )
            return
        }

        val specifierBuilder = WifiNetworkSpecifier.Builder()
            .setSsid(ssid)
            .setIsHiddenSsid(isHidden)

        if (passphrase.isNotEmpty()) {
            specifierBuilder.setWpa2Passphrase(passphrase)
        }

        val request = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .setNetworkSpecifier(specifierBuilder.build())
            .build()

        var replied = false
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                boundNetwork = network
                connected = true
                lastSsid = ssid
                // Bind process so captive portal / gateway traffic uses this network.
                connectivityManager?.bindProcessToNetwork(network)
                if (!replied) {
                    replied = true
                    result.success(
                        mapOf(
                            "status" to "connected",
                            "ssid" to ssid,
                            "message" to "Connected to $ssid",
                        ),
                    )
                }
            }

            override fun onUnavailable() {
                connected = false
                if (!replied) {
                    replied = true
                    result.success(
                        mapOf(
                            "status" to "failed",
                            "message" to
                                "Unable to connect to hidden SSID \"$ssid\". " +
                                "Confirm the AP is nearby and credentials are correct.",
                        ),
                    )
                }
            }

            override fun onLost(network: Network) {
                if (network == boundNetwork) {
                    connected = false
                    boundNetwork = null
                    connectivityManager?.bindProcessToNetwork(null)
                }
            }
        }

        networkCallback = callback
        connectivityManager?.requestNetwork(request, callback)
    }

    @Suppress("DEPRECATION")
    private fun connectWithLegacyApi(
        ssid: String,
        passphrase: String,
        isHidden: Boolean,
        result: MethodChannel.Result,
    ) {
        val wm = wifiManager ?: run {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "message" to "WifiManager unavailable",
                ),
            )
            return
        }

        val config = WifiConfiguration().apply {
            SSID = "\"$ssid\""
            hiddenSSID = isHidden
            if (passphrase.isEmpty()) {
                allowedKeyManagement.set(WifiConfiguration.KeyMgmt.NONE)
            } else {
                preSharedKey = "\"$passphrase\""
                allowedKeyManagement.set(WifiConfiguration.KeyMgmt.WPA_PSK)
            }
        }

        val netId = wm.addNetwork(config)
        if (netId == -1) {
            result.success(
                mapOf(
                    "status" to "failed",
                    "message" to "addNetwork failed for $ssid",
                ),
            )
            return
        }

        wm.disconnect()
        val enabled = wm.enableNetwork(netId, true)
        wm.reconnect()

        connected = enabled
        lastSsid = if (enabled) ssid else null
        result.success(
            mapOf(
                "status" to if (enabled) "connected" else "failed",
                "ssid" to ssid,
                "message" to
                    if (enabled) {
                        "Connected to $ssid (legacy API)"
                    } else {
                        "enableNetwork failed for $ssid"
                    },
            ),
        )
    }

    private fun disconnectWifi() {
        networkCallback?.let { cb ->
            try {
                connectivityManager?.unregisterNetworkCallback(cb)
            } catch (_: Exception) {
                // Already unregistered.
            }
        }
        networkCallback = null
        connectivityManager?.bindProcessToNetwork(null)
        boundNetwork = null
        connected = false
        lastSsid = null
    }

    private fun isCurrentlyConnected(): Boolean {
        if (connected && boundNetwork != null) return true

        val cm = connectivityManager ?: return false
        val network = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(network) ?: return false
        if (!caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) return false

        val current = resolveCurrentSsid()?.trim('"')
        return current != null &&
            current.equals(lastSsid ?: "Hotspot", ignoreCase = true)
    }

    @Suppress("DEPRECATION")
    private fun resolveCurrentSsid(): String? {
        lastSsid?.let { return it }
        val info = wifiManager?.connectionInfo ?: return null
        val ssid = info.ssid ?: return null
        if (ssid == WifiManager.UNKNOWN_SSID || ssid == "<unknown ssid>") {
            return null
        }
        return ssid.trim('"')
    }

    override fun onDestroy() {
        disconnectWifi()
        super.onDestroy()
    }
}
