package com.lexistep.lexistep

import android.app.Activity
import android.content.Intent
import androidx.core.content.FileProvider
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var exportText: String? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "wordlab/files")
            .setMethodCallHandler { call, result ->
                if (pending != null) {
                    result.error("busy", "A file picker is already open.", null)
                    return@setMethodCallHandler
                }
                try {
                    when (call.method) {
                        "open" -> {
                            pending = result
                            val open = Intent(Intent.ACTION_OPEN_DOCUMENT)
                                .addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("*/*")
                            startActivityForResult(open, 810)
                        }
                        "save" -> {
                            pending = result
                            exportText = requireNotNull(call.argument<String>("text"))
                            val save = Intent(Intent.ACTION_CREATE_DOCUMENT)
                                .addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("application/json")
                                .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                            startActivityForResult(save, 811)
                        }
                        "share" -> {
                            val text = requireNotNull(call.argument<String>("text"))
                            val folder = File(cacheDir, "exports").apply { mkdirs() }
                            val file = File.createTempFile("wordlab-", ".json", folder)
                            file.writeText(text, Charsets.UTF_8)
                            val uri = FileProvider.getUriForFile(this, "$packageName.files", file)
                            val share = Intent(Intent.ACTION_SEND)
                                .setType("application/json")
                                .putExtra(Intent.EXTRA_STREAM, uri)
                                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            startActivity(Intent.createChooser(share, "Share WordLab export"))
                            folder.listFiles()?.filter { it.lastModified() < System.currentTimeMillis() - 86400000 }?.forEach { it.delete() }
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    pending = null
                    exportText = null
                    result.error("file", error.message, null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 810 && requestCode != 811) return
        val result = pending ?: return
        pending = null
        val text = exportText
        exportText = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        Thread {
            try {
                val response = if (requestCode == 810) {
                    val limit = 8 * 1024 * 1024
                    val buffer = ByteArray(8192)
                    val bytes = java.io.ByteArrayOutputStream()
                    requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            require(bytes.size() + count <= limit) { "File exceeds 8 MiB." }
                            bytes.write(buffer, 0, count)
                        }
                    }
                    Charsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(bytes.toByteArray())).toString()
                } else {
                    requireNotNull(contentResolver.openOutputStream(uri, "wt")).use { output ->
                        output.write(requireNotNull(text).toByteArray(Charsets.UTF_8))
                    }
                    true
                }
                runOnUiThread { result.success(response) }
            } catch (error: Exception) {
                runOnUiThread { result.error("file", error.message, null) }
            }
        }.start()
    }
}
