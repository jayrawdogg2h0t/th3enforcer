package com.th3enforcer.app

import org.json.JSONArray
import org.json.JSONObject

data class WifiNetwork(
    val ssid: String,
    val bssid: String,
    val signalDbm: Int?,
    val frequencyMhz: Int?,
    val capabilities: String
)

object WifiNetworkParser {
    fun parse(json: String): List<WifiNetwork> {
        val entries = JSONArray(json)
        return (0 until entries.length())
            .mapNotNull { index ->
                val entry = entries.optJSONObject(index) ?: return@mapNotNull null
                val bssid = entry.optString("bssid").trim()
                if (bssid.isEmpty()) return@mapNotNull null
                val ssidValue = entry.opt("ssid")
                val signal = when {
                    entry.has("rssi") -> entry.optInt("rssi")
                    entry.has("level") -> entry.optInt("level")
                    else -> null
                }
                val frequency = entry.optInt("frequency_mhz", 0).takeIf { it > 0 }
                WifiNetwork(
                    ssid = if (ssidValue == null || ssidValue == JSONObject.NULL) {
                        "Hidden network"
                    } else {
                        ssidValue.toString().trim().ifEmpty { "Hidden network" }
                    },
                    bssid = bssid,
                    signalDbm = signal,
                    frequencyMhz = frequency,
                    capabilities = entry.optString("capabilities").trim()
                )
            }
            .distinctBy { it.bssid }
            .sortedByDescending { it.signalDbm ?: Int.MIN_VALUE }
    }
}
