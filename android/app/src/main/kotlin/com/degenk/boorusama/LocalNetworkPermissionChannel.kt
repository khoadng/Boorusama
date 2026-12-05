package com.degenk.boorusama

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.ComponentActivity
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class LocalNetworkPermissionChannel(private val activity: ComponentActivity) {
    private val prefs by lazy { activity.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE) }
    private var pendingResult: MethodChannel.Result? = null

    private val launcher: ActivityResultLauncher<String> =
        activity.registerForActivityResult(ActivityResultContracts.RequestPermission()) {
            val result = pendingResult
            pendingResult = null
            result?.success(status())
        }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(status())
                "request" -> request(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun request(result: MethodChannel.Result) {
        when (val current = status()) {
            STATUS_NOT_ASKED, STATUS_DENIED -> {
                if (pendingResult != null) {
                    result.error("in_progress", "A permission request is already showing", null)
                    return
                }
                prefs.edit().putBoolean(KEY_ASKED, true).apply()
                pendingResult = result
                launcher.launch(PERMISSION)
            }
            else -> result.success(current)
        }
    }

    private fun status(): String {
        val required = Build.VERSION.SDK_INT >= ENFORCED_SDK &&
            activity.applicationInfo.targetSdkVersion >= ENFORCED_SDK

        return when {
            !required -> STATUS_NOT_REQUIRED
            activity.checkSelfPermission(PERMISSION) == PackageManager.PERMISSION_GRANTED -> STATUS_GRANTED
            !prefs.getBoolean(KEY_ASKED, false) -> STATUS_NOT_ASKED
            activity.shouldShowRequestPermissionRationale(PERMISSION) -> STATUS_DENIED
            else -> STATUS_BLOCKED
        }
    }

    companion object {
        private const val CHANNEL_NAME = "local_network_permission"
        private const val PERMISSION = "android.permission.ACCESS_LOCAL_NETWORK"
        private const val ENFORCED_SDK = 37
        private const val PREFS_NAME = "local_network_permission"
        private const val KEY_ASKED = "asked"

        private const val STATUS_NOT_REQUIRED = "notRequired"
        private const val STATUS_GRANTED = "granted"
        private const val STATUS_NOT_ASKED = "notAsked"
        private const val STATUS_DENIED = "denied"
        private const val STATUS_BLOCKED = "blocked"
    }
}
