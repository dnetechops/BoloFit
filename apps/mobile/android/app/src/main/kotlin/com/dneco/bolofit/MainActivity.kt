package com.dneco.bolofit

import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// FlutterFragmentActivity is required by the health plugin (Health Connect permission flow).
class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null

    // A lab PDF someone opened or shared with the app, copied into our cache.
    // Held until Dart takes it (after sign-in if needed). Never uploaded.
    private var pending: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "take" -> {
                        result.success(pending)
                        pending = null
                    }
                    else -> result.notImplemented()
                }
            }
        }
        receive(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (receive(intent)) channel?.invokeMethod("opened", null)
    }

    /** "Open with" (VIEW) or "Share" (SEND) of a PDF: copy it so Dart can read a plain file. */
    private fun receive(intent: Intent?): Boolean {
        if (intent == null) return false
        val uri: Uri = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> if (Build.VERSION.SDK_INT >= 33) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }
            else -> null
        } ?: return false
        // Handled once: a recreated activity must not import the same file again.
        intent.action = null

        val type = intent.type ?: contentResolver.getType(uri)
        if (type != null && type != "application/pdf") return false
        val dir = File(cacheDir, "incoming").apply { mkdirs() }
        val out = File(dir, "report-${System.currentTimeMillis()}.pdf")
        return try {
            contentResolver.openInputStream(uri)?.use { input ->
                out.outputStream().use { output -> input.copyTo(output) }
            } ?: return false
            pending?.let { File(it).delete() }
            pending = out.absolutePath
            true
        } catch (e: Exception) {
            out.delete()
            false
        }
    }

    companion object {
        const val CHANNEL = "com.dneco.bolofit/incoming_file"
    }
}
