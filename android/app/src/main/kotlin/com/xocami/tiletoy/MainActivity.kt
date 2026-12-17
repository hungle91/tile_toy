package com.xocami.tiletoy

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The TCF data the UMP form stores in the default shared preferences.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tile_toy/consent")
            .setMethodCallHandler { call, result ->
                if (call.method != "tcf") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val prefs = getSharedPreferences("${packageName}_preferences", Context.MODE_PRIVATE)
                val values = prefs.all
                // The TCF spec says a number; read a string too, so a CMP that
                // stores one is not taken for "GDPR does not apply".
                val gdprApplies = values["IABTCF_gdprApplies"]
                result.success(
                    mapOf(
                        "gdprApplies" to ((gdprApplies as? Int) ?: (gdprApplies as? String)?.toIntOrNull()),
                        "purposeConsents" to (values["IABTCF_PurposeConsents"] as? String),
                    )
                )
            }
    }
}
