package com.cotasperu.iptv

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.StatFs
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Descarga películas fuera del proceso de Flutter.
 * La URL queda solo en el archivo privado de la app y no se devuelve al canal.
 */
class CotasDownloadService : Service() {
    private val worker = Executors.newSingleThreadExecutor()
    private val pumping = AtomicBoolean(false)
    private val wake = Object()
    @Volatile private var haltKey: String? = null
    @Volatile private var haltMode: String? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        showForeground("COTAS TV", "Preparando descarga", indeterminate = true)
        when (intent?.action) {
            ACTION_PAUSE -> halt(intent.getStringExtra(EXTRA_KEY), "pause")
            ACTION_CANCEL -> halt(intent.getStringExtra(EXTRA_KEY), "cancel")
            ACTION_RESUME, ACTION_RETRY, ACTION_ENQUEUE -> Unit
        }
        ensurePump()
        return START_STICKY
    }

    override fun onDestroy() {
        worker.shutdownNow()
        super.onDestroy()
    }

    private fun halt(key: String?, mode: String) {
        if (key.isNullOrEmpty()) {
            return
        }
        haltKey = key
        haltMode = mode
        if (mode == "pause") {
            CotasDownloadJobs.update(this, key) { it.put("state", "paused") }
        } else {
            CotasDownloadJobs.remove(this, key, deletePartial = true)
        }
        synchronized(wake) { wake.notifyAll() }
    }

    private fun ensurePump() {
        if (!pumping.compareAndSet(false, true)) {
            synchronized(wake) { wake.notifyAll() }
            return
        }
        worker.execute {
            try {
                while (!Thread.currentThread().isInterrupted) {
                    val job = CotasDownloadJobs.nextRunnable(this)
                    if (job == null) {
                        if (!CotasDownloadJobs.hasPending(this)) {
                            break
                        }
                        showForeground("COTAS TV", "Esperando conexión", indeterminate = true)
                        synchronized(wake) {
                            try {
                                wake.wait(15_000)
                            } catch (_: InterruptedException) {
                                break
                            }
                        }
                        continue
                    }
                    transfer(job)
                }
            } finally {
                pumping.set(false)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    stopForeground(STOP_FOREGROUND_DETACH)
                } else {
                    @Suppress("DEPRECATION")
                    stopForeground(false)
                }
                stopSelf()
            }
        }
    }

    private fun transfer(job: JSONObject) {
        val key = job.getString("key")
        val url = job.optString("url")
        val directory = job.optString("directory")
        val relative = job.optString("relativePath")
        val title = job.optString("title", "Película")
        if (url.isEmpty() || directory.isEmpty() || !safeRelative(relative)) {
            CotasDownloadJobs.update(this, key) { it.put("state", "failed") }
            return
        }
        val folder = File(directory)
        val partial = File(folder, "$relative.part")
        val done = File(folder, relative)
        partial.parentFile?.mkdirs()
        var offset = if (partial.exists()) partial.length() else 0L
        showForeground(title, "Descargando", indeterminate = offset == 0L)
        var connection: HttpURLConnection? = null
        try {
            val free = freeBytes(folder)
            if (free != null && free < 8L * 1024L * 1024L) {
                CotasDownloadJobs.update(this, key) { it.put("state", "failed") }
                partial.delete()
                return
            }
            connection = open(url, job.optJSONObject("headers"), offset)
            val code = connection.responseCode
            if (code !in 200..299) {
                CotasDownloadJobs.update(this, key) { it.put("state", "failed") }
                return
            }
            if (code == 200 && offset > 0L) {
                offset = 0L
                partial.delete()
            }
            val remaining = connection.contentLengthLong
            val total = when {
                remaining > 0 && code == 206 -> offset + remaining
                remaining > 0 -> remaining
                else -> -1L
            }
            if (total > 0 && free != null && free < total - offset + 8L * 1024L * 1024L) {
                CotasDownloadJobs.update(this, key) { it.put("state", "failed") }
                return
            }
            val type = connection.contentType?.lowercase() ?: ""
            if (type.contains("mpegurl")) {
                partial.delete()
                CotasDownloadJobs.update(this, key) { it.put("state", "failed") }
                return
            }
            connection.inputStream.use { input ->
                FileOutputStream(partial, offset > 0L && code == 206).use { output ->
                    val buffer = ByteArray(16 * 1024)
                    var received = offset
                    var checkedHead = offset > 0L
                    while (true) {
                        if (haltKey == key) {
                            val mode = haltMode
                            haltKey = null
                            haltMode = null
                            if (mode == "cancel") {
                                partial.delete()
                            }
                            return
                        }
                        val read = input.read(buffer)
                        if (read < 0) {
                            break
                        }
                        if (!checkedHead) {
                            val head = String(buffer, 0, minOf(read, 16), Charsets.ISO_8859_1)
                            if (head.trimStart().startsWith("#EXTM3U")) {
                                partial.delete()
                                CotasDownloadJobs.update(this, key) { it.put("state", "failed") }
                                return
                            }
                            checkedHead = true
                        }
                        output.write(buffer, 0, read)
                        received += read
                        if (received == total || received % (256 * 1024) < read) {
                            val percent = if (total > 0) ((received * 100) / total).toInt() else -1
                            CotasDownloadJobs.update(this, key) {
                                it.put("state", "running")
                                it.put("bytes", received)
                                if (total > 0) it.put("totalBytes", total)
                            }
                            showForeground(
                                title,
                                if (percent >= 0) "$percent%" else "Descargando",
                                indeterminate = percent < 0,
                                progress = percent,
                            )
                        }
                    }
                    output.fd.sync()
                    val size = partial.length()
                    if (size <= 0L || (total > 0 && size != total)) {
                        retryLater(key, size)
                        return
                    }
                    if (done.exists()) {
                        done.delete()
                    }
                    if (!partial.renameTo(done)) {
                        partial.copyTo(done, overwrite = true)
                        partial.delete()
                    }
                    CotasDownloadJobs.update(this, key) {
                        it.put("state", "completed")
                        it.put("bytes", size)
                        if (total > 0) it.put("totalBytes", total)
                        it.remove("url")
                        it.remove("headers")
                    }
                    showDone(title)
                }
            }
        } catch (_: Exception) {
            retryLater(key, partial.length())
        } finally {
            connection?.disconnect()
        }
    }

    private fun retryLater(key: String, bytes: Long) {
        val attempts = CotasDownloadJobs.attempts(this, key)
        CotasDownloadJobs.update(this, key) {
            it.put("bytes", bytes)
            if (attempts >= 4) {
                it.put("state", "failed")
            } else {
                it.put("state", "pending")
                it.put("attempts", attempts + 1)
            }
        }
        if (attempts < 4) {
            try {
                Thread.sleep(3_000)
            } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
            }
        }
    }

    private fun open(raw: String, headers: JSONObject?, offset: Long): HttpURLConnection {
        val connection = (URL(raw).openConnection() as HttpURLConnection).apply {
            instanceFollowRedirects = true
            connectTimeout = 20_000
            readTimeout = 30_000
            setRequestProperty("Accept", "*/*")
            if (offset > 0L) {
                setRequestProperty("Range", "bytes=$offset-")
            }
        }
        if (headers != null) {
            val names = headers.keys()
            while (names.hasNext()) {
                val name = names.next()
                connection.setRequestProperty(name, headers.optString(name))
            }
        }
        return connection
    }

    private fun freeBytes(folder: File): Long? {
        return try {
            StatFs(folder.absolutePath).availableBytes
        } catch (_: Throwable) {
            null
        }
    }

    private fun showForeground(
        title: String,
        text: String,
        indeterminate: Boolean,
        progress: Int = 0,
    ) {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "Descargas", NotificationManager.IMPORTANCE_LOW),
            )
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        builder
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(title)
            .setContentText(text)
            .setOngoing(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder.setOnlyAlertOnce(true)
        }
        if (progress >= 0 && !indeterminate) {
            builder.setProgress(100, progress.coerceIn(0, 100), false)
        } else {
            builder.setProgress(0, 0, indeterminate)
        }
        val notification = builder.build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun showDone(title: String) {
        val manager = getSystemService(NotificationManager::class.java)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        manager.notify(
            NOTIFICATION_ID + 1,
            builder
                .setSmallIcon(android.R.drawable.stat_sys_download_done)
                .setContentTitle(title)
                .setContentText("Descarga completa")
                .setAutoCancel(true)
                .build(),
        )
    }

    companion object {
        private const val CHANNEL_ID = "cotas_downloads"
        private const val NOTIFICATION_ID = 7101
        private const val EXTRA_KEY = "key"
        const val ACTION_ENQUEUE = "com.cotasperu.iptv.download.ENQUEUE"
        const val ACTION_PAUSE = "com.cotasperu.iptv.download.PAUSE"
        const val ACTION_RESUME = "com.cotasperu.iptv.download.RESUME"
        const val ACTION_CANCEL = "com.cotasperu.iptv.download.CANCEL"
        const val ACTION_RETRY = "com.cotasperu.iptv.download.RETRY"

        fun enqueue(context: Context, args: Map<*, *>): Boolean {
            val key = args["key"] as? String ?: return false
            val url = args["url"] as? String ?: return false
            val directory = args["directory"] as? String ?: return false
            val relative = args["relativePath"] as? String ?: return false
            val title = args["title"] as? String ?: "Película"
            if (!safeRelative(relative) || !(url.startsWith("https://") || url.startsWith("http://"))) {
                return false
            }
            val headers = JSONObject()
            val rawHeaders = args["headers"] as? Map<*, *>
            rawHeaders?.forEach { (name, value) ->
                if (name is String && value is String) {
                    headers.put(name, value)
                }
            }
            val saved = CotasDownloadJobs.enqueue(
                context,
                key = key,
                url = url,
                directory = directory,
                relativePath = relative,
                title = title,
                headers = headers,
            )
            if (!saved) {
                return false
            }
            start(context, ACTION_ENQUEUE)
            return true
        }

        fun command(context: Context, action: String, key: String?) {
            if (key.isNullOrEmpty()) {
                return
            }
            when (action) {
                ACTION_PAUSE -> Unit
                ACTION_RESUME, ACTION_RETRY -> {
                    CotasDownloadJobs.update(context, key) { it.put("state", "pending") }
                }
                ACTION_CANCEL -> CotasDownloadJobs.remove(context, key, deletePartial = true)
            }
            val intent = Intent(context, CotasDownloadService::class.java).setAction(action)
            intent.putExtra(EXTRA_KEY, key)
            start(context, action, intent)
        }

        fun resumeIncomplete(context: Context) {
            if (CotasDownloadJobs.hasRunnable(context)) {
                start(context, ACTION_RESUME)
            }
        }

        private fun start(context: Context, action: String, intent: Intent = Intent(context, CotasDownloadService::class.java).setAction(action)) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
    }
}

class CotasDownloadBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_BOOT_COMPLETED) {
            return
        }
        CotasDownloadService.resumeIncomplete(context)
    }
}

private fun safeRelative(relative: String): Boolean {
    val parts = relative.split('/')
    return parts.size == 3 && parts.none { it.isEmpty() || it.contains("..") }
}

object CotasDownloadJobs {
    private val lock = Any()

    fun enqueue(
        context: Context,
        key: String,
        url: String,
        directory: String,
        relativePath: String,
        title: String,
        headers: JSONObject,
    ): Boolean {
        synchronized(lock) {
            val all = read(context)
            val existing = all.indexOfFirst { it.optString("key") == key }
            if (existing >= 0) {
                val state = all[existing].optString("state")
                if (state == "running" || state == "pending" || state == "completed") {
                    return state != "completed"
                }
            }
            val job = JSONObject()
                .put("key", key)
                .put("url", url)
                .put("directory", directory)
                .put("relativePath", relativePath)
                .put("title", title)
                .put("headers", headers)
                .put("state", "pending")
                .put("bytes", 0)
            if (existing >= 0) {
                all[existing] = job
            } else {
                all.add(job)
            }
            write(context, all)
            return true
        }
    }

    fun nextRunnable(context: Context): JSONObject? {
        synchronized(lock) {
            return read(context).firstOrNull {
                val state = it.optString("state")
                state == "pending" || state == "running"
            }?.also {
                it.put("state", "running")
                write(context, read(context).map { job ->
                    if (job.optString("key") == it.optString("key")) it else job
                })
            }
        }
    }

    fun hasPending(context: Context): Boolean = synchronized(lock) {
        read(context).any { it.optString("state") == "pending" }
    }

    fun attempts(context: Context, key: String): Int = synchronized(lock) {
        read(context).firstOrNull { it.optString("key") == key }?.optInt("attempts") ?: 0
    }

    fun hasRunnable(context: Context): Boolean = synchronized(lock) {
        read(context).any {
            val state = it.optString("state")
            state == "pending" || state == "running"
        }
    }

    fun update(context: Context, key: String, edit: (JSONObject) -> Unit) {
        synchronized(lock) {
            val all = read(context)
            val index = all.indexOfFirst { it.optString("key") == key }
            if (index < 0) {
                return
            }
            edit(all[index])
            write(context, all)
        }
    }

    fun remove(context: Context, key: String, deletePartial: Boolean) {
        synchronized(lock) {
            val all = read(context)
            val job = all.firstOrNull { it.optString("key") == key }
            if (deletePartial && job != null) {
                val relative = job.optString("relativePath")
                val directory = job.optString("directory")
                if (directory.isNotEmpty() && safeRelative(relative)) {
                    File(directory, relative).delete()
                    File(directory, "$relative.part").delete()
                }
            }
            write(context, all.filter { it.optString("key") != key })
        }
    }

    fun publicSnapshot(context: Context): ArrayList<HashMap<String, Any?>> {
        synchronized(lock) {
            val list = ArrayList<HashMap<String, Any?>>()
            for (job in read(context)) {
                val row = hashMapOf<String, Any?>(
                    "key" to job.optString("key"),
                    "phase" to job.optString("state"),
                    "bytes" to job.optLong("bytes"),
                    "relativePath" to job.optString("relativePath"),
                )
                if (job.has("totalBytes")) {
                    row["totalBytes"] = job.optLong("totalBytes")
                }
                list.add(row)
            }
            return list
        }
    }

    private fun read(context: Context): MutableList<JSONObject> {
        val file = file(context)
        if (!file.exists()) {
            return mutableListOf()
        }
        return try {
            val array = JSONArray(file.readText())
            MutableList(array.length()) { index -> array.getJSONObject(index) }
        } catch (_: Exception) {
            mutableListOf()
        }
    }

    private fun write(context: Context, jobs: List<JSONObject>) {
        val array = JSONArray()
        jobs.forEach { array.put(it) }
        val file = file(context)
        file.parentFile?.mkdirs()
        file.writeText(array.toString())
    }

    private fun file(context: Context) = File(context.filesDir, "cotas_download_jobs.json")
}
