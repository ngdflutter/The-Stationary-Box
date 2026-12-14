package com.pss.patelstationarymart

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Opens Android's own share menu (WhatsApp, Messages, Gmail...).
        // Replaces the old social_share plugin, which no longer works.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "thestationerybox/share")
            .setMethodCallHandler { call, result ->
                if (call.method != "shareText") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val text = call.argument<String>("text")
                if (text.isNullOrBlank()) {
                    result.error("empty", "Nothing to share", null)
                    return@setMethodCallHandler
                }
                try {
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, text)
                        call.argument<String>("subject")?.let {
                            putExtra(Intent.EXTRA_SUBJECT, it)
                        }
                    }
                    startActivity(Intent.createChooser(send, "Share via"))
                    result.success(true)
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
    }
}
