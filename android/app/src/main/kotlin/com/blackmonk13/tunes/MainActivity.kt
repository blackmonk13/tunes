package com.blackmonk13.tunes

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import android.provider.OpenableColumns
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    /** The file another app asked to open, until the Dart side takes it. */
    private var opened: Uri? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // A rebuilt activity, or one reopened from recents, carries the old
        // intent again, which must not start the file over.
        val fromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !fromHistory) take(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        take(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tunes/opened_files")
            .setMethodCallHandler { call, result ->
                if (call.method == "takeOpened") {
                    result.success(opened?.let(::describe))
                    opened = null
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun take(intent: Intent) {
        if (intent.action == Intent.ACTION_VIEW) opened = intent.data
    }

    /** What is known of [uri]: its name, size and, where given, its path. */
    private fun describe(uri: Uri): Map<String, Any?> {
        var name = uri.lastPathSegment
        var size: Long? = null
        var path = if (uri.scheme == "file") uri.path else null

        if (uri.scheme == "content") {
            try {
                contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val nameAt = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        val sizeAt = cursor.getColumnIndex(OpenableColumns.SIZE)
                        val pathAt = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
                        if (nameAt >= 0) name = cursor.getString(nameAt)
                        if (sizeAt >= 0) size = cursor.getLong(sizeAt)
                        if (pathAt >= 0) path = cursor.getString(pathAt)
                    }
                }
            } catch (_: Exception) {
                // Some providers refuse queries. The file can still be played.
            }
        }

        return mapOf("uri" to uri.toString(), "name" to name, "size" to size, "path" to path)
    }
}
