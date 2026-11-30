package com.wsalahe.sibha

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sibha/native").setMethodCallHandler { call, result ->
            try {
                if (call.method == "batteryOpt") {
                    startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:" + packageName)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success("ok")
                } else if (call.method == "declination") {
                    val g = android.hardware.GeomagneticField(call.argument<Double>("lat")!!.toFloat(), call.argument<Double>("lon")!!.toFloat(), 0f, System.currentTimeMillis())
                    result.success(g.declination.toDouble())
                } else if (call.method == "cacheDir") {
                    result.success(cacheDir.absolutePath)
                } else if (call.method == "openUrl") {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url")!!)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success("ok")
                } else if (call.method == "installApk") {
                    val path = call.argument<String>("path")!!
                    if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
                        startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + packageName)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success("perm")
                    } else {
                        val uri = androidx.core.content.FileProvider.getUriForFile(this, packageName + ".updates", File(path))
                        val i = Intent(Intent.ACTION_VIEW).setDataAndType(uri, "application/vnd.android.package-archive")
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(i)
                        result.success("ok")
                    }
                } else result.notImplemented()
            } catch (e: Exception) {
                result.error("ERR", e.message, null)
            }
        }
    }
}
