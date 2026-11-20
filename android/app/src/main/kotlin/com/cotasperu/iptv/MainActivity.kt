package com.cotasperu.iptv

import android.app.ActivityManager
import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.os.StatFs
import android.util.DisplayMetrics
import android.graphics.Color
import android.os.Bundle
import android.media.MediaCodecInfo
import android.media.MediaCodecList
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    window.statusBarColor = Color.BLACK
    window.navigationBarColor = Color.BLACK
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      window.isNavigationBarContrastEnforced = false
    }
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "snapshot" -> collectAsync(includeDecoders = true, result)
          "runtime" -> collectAsync(includeDecoders = false, result)
          else -> result.notImplemented()
        }
      }
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOADS)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "enqueue" -> {
            val args = call.arguments as? Map<*, *>
            result.success(args != null && CotasDownloadService.enqueue(this, args))
          }
          "pause" -> {
            CotasDownloadService.command(this, CotasDownloadService.ACTION_PAUSE, call.argument<String>("key"))
            result.success(null)
          }
          "resume", "retry" -> {
            val action = if (call.method == "retry") {
              CotasDownloadService.ACTION_RETRY
            } else {
              CotasDownloadService.ACTION_RESUME
            }
            CotasDownloadService.command(this, action, call.argument<String>("key"))
            result.success(null)
          }
          "cancel" -> {
            CotasDownloadService.command(this, CotasDownloadService.ACTION_CANCEL, call.argument<String>("key"))
            result.success(null)
          }
          "kick" -> {
            CotasDownloadService.resumeIncomplete(this)
            result.success(null)
          }
          "snapshot" -> result.success(CotasDownloadJobs.publicSnapshot(this))
          else -> result.notImplemented()
        }
      }
  }

  private fun collectAsync(includeDecoders: Boolean, result: MethodChannel.Result) {
    thread(name = "cotas-performance", isDaemon = true) {
      val payload = try {
        collect(includeDecoders)
      } catch (_: Throwable) {
        hashMapOf<String, Any?>()
      }
      runOnUiThread {
        try {
          result.success(payload)
        } catch (_: Throwable) {
          // El canal ya se cerró.
        }
      }
    }
  }

  private fun collect(includeDecoders: Boolean): HashMap<String, Any?> {
    val data = hashMapOf<String, Any?>()
    val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
    val memory = ActivityManager.MemoryInfo()
    activityManager.getMemoryInfo(memory)
    data["totalRamMb"] = (memory.totalMem / (1024L * 1024L)).toInt()
    data["availRamMb"] = (memory.availMem / (1024L * 1024L)).toInt()
    data["lowMemory"] = memory.lowMemory
    data["lowRamDevice"] = activityManager.isLowRamDevice
    data["cpuCores"] = Runtime.getRuntime().availableProcessors()
    data["sdkInt"] = Build.VERSION.SDK_INT
    val metrics: DisplayMetrics = resources.displayMetrics
    data["widthPx"] = metrics.widthPixels
    data["heightPx"] = metrics.heightPixels
    data["density"] = metrics.density.toDouble()
    val refresh = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
      display?.refreshRate?.toDouble()
    } else {
      @Suppress("DEPRECATION")
      windowManager.defaultDisplay.refreshRate.toDouble()
    }
    if (refresh != null && refresh > 0) {
      data["refreshHz"] = refresh
    }
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      val power = getSystemService(Context.POWER_SERVICE) as PowerManager
      data["thermalStatus"] = power.currentThermalStatus
    }
    try {
      val stat = StatFs(Environment.getDataDirectory().path)
      data["freeStorageMb"] = (stat.availableBytes / (1024L * 1024L)).toInt()
    } catch (_: Throwable) {
      // El espacio no siempre está disponible.
    }
    data["networkTransport"] = transport()
    if (includeDecoders) {
      val decoders = hardwareVideoDecoders()
      data["videoDecoders"] = decoders
      data["decodersKnown"] = true
    }
    return data
  }

  private fun transport(): String {
    val manager = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    val network = manager.activeNetwork ?: return "none"
    val caps = manager.getNetworkCapabilities(network) ?: return "none"
    return when {
      caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
      caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
      caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "ethernet"
      else -> "other"
    }
  }

  private fun hardwareVideoDecoders(): ArrayList<String> {
    val found = linkedSetOf<String>()
    val list = MediaCodecList(MediaCodecList.REGULAR_CODECS)
    for (info in list.codecInfos) {
      if (info.isEncoder || !isHardware(info)) {
        continue
      }
      for (type in info.supportedTypes) {
        if (type.startsWith("video/")) {
          found.add(type)
        }
      }
    }
    return ArrayList(found)
  }

  private fun isHardware(info: MediaCodecInfo): Boolean {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      return info.isHardwareAccelerated
    }
    val name = info.name.lowercase()
    return !name.startsWith("omx.google.") && !name.startsWith("c2.android.")
  }

  companion object {
    private const val CHANNEL = "com.cotasperu.iptv/performance"
    private const val DOWNLOADS = "com.cotasperu.iptv/downloads"
  }
}
