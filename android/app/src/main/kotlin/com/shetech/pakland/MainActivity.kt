package com.shetech.pakland

import android.app.UiModeManager
import android.content.Context
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.os.Bundle
import android.annotation.TargetApi
import android.net.Uri
import android.net.http.SslError
import android.os.Build
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.webkit.SslErrorHandler
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    private val CHANNEL = "com.example.washmen/webview"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Detect if device is a TV and set orientation
        val uiModeManager = getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
        if (uiModeManager.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION) {
            requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        } else {
            requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "configureWebView" -> {
                    configureWebViewSettings()
                    result.success("WebView configured successfully")
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun configureWebViewSettings() {
        println("Native WebView configuration executed.")
    }

    // ✅ Custom WebViewClient with safer SSL handling for testing
    class CustomWebViewClient : WebViewClient() {
        private val allowedHosts = listOf(
            "demo-ipg.ctdev.comtrust.ae",
            "10.0.2.2",
            "localhost"
        )

        override fun onReceivedSslError(view: WebView?, handler: SslErrorHandler?, error: SslError?) {
            val host = error?.url?.let { Uri.parse(it).host } ?: ""
            if (allowedHosts.any { host.contains(it, ignoreCase = true) }) {
                handler?.proceed()
            } else {
                handler?.cancel()
            }
        }

        @TargetApi(Build.VERSION_CODES.N)
        override fun onReceivedError(view: WebView?, request: WebResourceRequest?, error: WebResourceError?) {
            super.onReceivedError(view, request, error)
        }

        override fun shouldOverrideUrlLoading(view: WebView?, url: String?): Boolean {
            return false
        }
    }
}
