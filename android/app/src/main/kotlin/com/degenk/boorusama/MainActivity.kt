package com.degenk.boorusama

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity: FlutterFragmentActivity() {
    private val localNetworkPermission = LocalNetworkPermissionChannel(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        localNetworkPermission.register(messenger)
        MediaScannerChannel(applicationContext, messenger).register()
        CacheDocumentsChannel(this, messenger).register()
        WebViewCookieChannel(messenger).register()
    }
}
