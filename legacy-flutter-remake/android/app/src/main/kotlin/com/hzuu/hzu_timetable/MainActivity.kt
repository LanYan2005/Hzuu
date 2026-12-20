package com.hzuu.hzu_timetable

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * `;jsessionid=` hop 走原生 [SemiPathHttp]（系统 curl），
 * 由 Dart [SemiPathHttp] MethodChannel `hzuu/campus_http` 调用。
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method != "get") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val url = call.argument<String>("url")
            @Suppress("UNCHECKED_CAST")
            val headers = (call.argument<Map<String, Any?>>("headers") ?: emptyMap())
                .mapNotNull { (k, v) ->
                    val value = v?.toString() ?: return@mapNotNull null
                    k to value
                }
                .toMap()
            if (url.isNullOrBlank()) {
                result.error("bad_args", "url required", null)
                return@setMethodCallHandler
            }
            try {
                val response = SemiPathHttp.get(applicationContext, url, headers)
                result.success(
                    mapOf(
                        "status" to response.status,
                        "body" to response.body,
                        "headers" to response.headers,
                        "setCookies" to response.setCookies,
                    ),
                )
            } catch (e: Exception) {
                result.error("curl_failed", e.message, null)
            }
        }
    }

    companion object {
        private const val CHANNEL = "hzuu/campus_http"
    }
}
