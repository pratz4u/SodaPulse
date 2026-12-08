package com.example.smart_soda_dispenser

import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.wifi.WifiManager
import android.os.BatteryManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dispenser/system")
            .setMethodCallHandler { call, result ->
                if (call.method == "getStatus") {
                    try {
                        result.success(readSystemStatus())
                    } catch (error: SecurityException) {
                        result.error("status_unavailable", error.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun readSystemStatus(): Map<String, String> {
        val connectivity = getSystemService(ConnectivityManager::class.java)
        val activeNetwork = connectivity.activeNetwork
        val capabilities = connectivity.getNetworkCapabilities(activeNetwork)
        val transport = when {
            capabilities == null -> "Disconnected"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "Wi-Fi"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "Ethernet"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "Mobile data"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> "VPN"
            else -> "Connected"
        }
        val internet = when {
            capabilities == null -> "Offline"
            capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) -> "Online"
            else -> "Internet access unverified"
        }
        val wifi = applicationContext.getSystemService(WifiManager::class.java)
        val wifiInfo = wifi.connectionInfo
        val wifiStatus = when {
            !wifi.isWifiEnabled -> "Off"
            transport != "Wi-Fi" && (wifiInfo == null || wifiInfo.networkId < 0) -> "On"
            wifiInfo != null && wifiInfo.rssi > -127 -> "Connected · ${wifiInfo.rssi} dBm"
            else -> "Connected"
        }

        val battery = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val isPresent = battery?.getBooleanExtra(BatteryManager.EXTRA_PRESENT, false) == true
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
        val powerSource = when (battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, -1)) {
            BatteryManager.BATTERY_PLUGGED_AC -> "AC power"
            BatteryManager.BATTERY_PLUGGED_USB -> "USB power"
            BatteryManager.BATTERY_PLUGGED_WIRELESS -> "Wireless power"
            0 -> if (isPresent) "On battery" else "Power source unavailable"
            else -> "Power source unavailable"
        }
        val power = if (isPresent && level >= 0 && scale > 0) {
            "$powerSource · ${level * 100 / scale}% battery"
        } else {
            powerSource
        }

        return mapOf("network" to "$transport · $internet", "power" to power, "wifi" to wifiStatus)
    }
}
