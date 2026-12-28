package com.ardcorp.aavaas.aavaas_ai

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.ardcorp.aavaas/native"
    private val REQ_PICK_IMAGE = 7021
    private var pendingImageResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getFilesDir" -> {
                    result.success(applicationContext.filesDir.absolutePath)
                }
                "shareText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val title = call.argument<String>("title") ?: "Aavaas AI · ARD Corp"
                    val sendIntent = Intent().apply {
                        action = Intent.ACTION_SEND
                        putExtra(Intent.EXTRA_TEXT, text)
                        type = "text/plain"
                    }
                    startActivity(Intent.createChooser(sendIntent, title))
                    result.success(true)
                }
                "pickImage" -> {
                    pendingImageResult = result
                    val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                        type = "image/*"
                        addCategory(Intent.CATEGORY_OPENABLE)
                    }
                    startActivityForResult(Intent.createChooser(intent, "Upload House Sketch / JPG"), REQ_PICK_IMAGE)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_PICK_IMAGE) {
            val cb = pendingImageResult
            pendingImageResult = null
            if (cb == null) return
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                cb.success(null)
                return
            }
            try {
                val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                if (bytes == null) {
                    cb.success(null)
                } else {
                    cb.success(mapOf("bytes" to bytes, "name" to (uri.lastPathSegment ?: "sketch.jpg")))
                }
            } catch (e: Exception) {
                cb.error("READ_ERR", e.message, null)
            }
        }
    }
}
