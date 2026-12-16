package com.example.theta

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.TimeZone
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val channelName = "theta/apps"
    private val bgExecutor = Executors.newFixedThreadPool(2)
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onDestroy() {
        bgExecutor.shutdown()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "getTimeZone" -> result.success(TimeZone.getDefault().id)
                "getPlatformCapabilities" -> result.success(
                    mapOf(
                        "platform" to "android",
                        "supportsInstalledApps" to true,
                        "supportsForegroundTracking" to true,
                        "supportsBackgroundService" to true,
                        "supportsLocalNotifications" to true,
                    )
                )
                "getApps" -> bgExecutor.execute {
                    try {
                        val apps = loadLaunchableApps()
                        mainHandler.post { result.success(apps) }
                    } catch (e: Exception) {
                        mainHandler.post { result.error("APP_LIST_ERROR", e.message, null) }
                    }
                }
                "hasUsageAccess" -> result.success(hasUsageAccess())
                "openUsageAccessSettings" -> {
                    startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                    result.success(null)
                }
                "openAppDetailsSettings" -> {
                    val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", packageName, null)
                    }
                    startActivity(intent)
                    result.success(null)
                }
                "getDailyUsage" -> {
                    val days = (call.argument<Int>("days") ?: 7).coerceIn(1, 14)
                    bgExecutor.execute {
                        try {
                            val rows = queryDailyUsage(days)
                            mainHandler.post { result.success(rows) }
                        } catch (e: Exception) {
                            mainHandler.post { result.error("USAGE_QUERY_ERROR", e.message, null) }
                        }
                    }
                }
                "saveAndStartMonitor" -> {
                    val configs = call.argument<String>("configs") ?: "[]"
                    getSharedPreferences("theta_monitor", Context.MODE_PRIVATE)
                        .edit()
                        .putString("configs", configs)
                        .apply()
                    if (!hasUsageAccess()) {
                        result.error("USAGE_ACCESS_REQUIRED", "Please grant Usage Access to Theta.", null)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(this, UsageMonitorService::class.java)
                        .setAction(UsageMonitorService.ACTION_START)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(null)
                }
                "stopMonitor" -> {
                    stopService(Intent(this, UsageMonitorService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasUsageAccess(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private val knownEntertainmentPackages = setOf(
        "com.google.android.youtube",
        "com.zhiliaoapp.musically",
        "com.ss.android.ugc.trill",
        "com.facebook.katana",
        "com.facebook.orca",
        "com.instagram.android",
        "com.twitter.android",
        "com.netflix.mediaclient",
    )

    private fun isDownloadedOrEntertainmentApp(info: ApplicationInfo): Boolean {
        val isSystemApp = (info.flags and ApplicationInfo.FLAG_SYSTEM) != 0
        if (!isSystemApp) return true
        return info.packageName in knownEntertainmentPackages
    }

    @Suppress("DEPRECATION")
    private fun loadLaunchableApps(): List<Map<String, Any>> {
        val intent = Intent(Intent.ACTION_MAIN, null).addCategory(Intent.CATEGORY_LAUNCHER)
        val activities = packageManager.queryIntentActivities(intent, 0)
        val uniqueApps = activities
            .mapNotNull { it.activityInfo?.applicationInfo }
            .filter { it.packageName != packageName && isDownloadedOrEntertainmentApp(it) }
            .distinctBy { it.packageName }

        return uniqueApps.map { info ->
            val bytes = try {
                val drawable = packageManager.getApplicationIcon(info)
                val size = 72
                val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bitmap)
                drawable.setBounds(0, 0, size, size)
                drawable.draw(canvas)
                ByteArrayOutputStream().use { stream ->
                    bitmap.compress(Bitmap.CompressFormat.PNG, 90, stream)
                    bitmap.recycle()
                    stream.toByteArray()
                }
            } catch (_: Exception) {
                ByteArray(0)
            }
            mapOf(
                "name" to packageManager.getApplicationLabel(info).toString(),
                "packageName" to info.packageName,
                "icon" to bytes
            )
        }.sortedBy { (it["name"] as String).lowercase() }
    }

    private fun queryDailyUsage(days: Int): List<Map<String, Any>> {
        if (!hasUsageAccess()) return emptyList()

        val zone = ZoneId.systemDefault()
        val startDay = LocalDate.now(zone).minusDays((days - 1).toLong())
        val startMs = startDay.atStartOfDay(zone).toInstant().toEpochMilli()
        val nowMs = System.currentTimeMillis()
        if (nowMs <= startMs) return emptyList()

        val usage = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = usage.queryEvents(startMs, nowMs)
        val event = UsageEvents.Event()

        // Key: "dateKey|packageName"
        val hourlyMsByKey = mutableMapOf<String, LongArray>()
        val openCountByKey = mutableMapOf<String, Int>()

        var activePkg: String? = null
        var activeStart = 0L

        fun recordInterval(pkg: String, rawStart: Long, rawEnd: Long) {
            if (pkg == packageName) return
            val clampedStart = rawStart.coerceAtLeast(startMs)
            val clampedEnd = rawEnd.coerceAtMost(nowMs)
            if (clampedEnd <= clampedStart) return

            // Split by hour boundaries so day rollovers and peak hours are accurate.
            var cursor = clampedStart
            while (cursor < clampedEnd) {
                val zdt = Instant.ofEpochMilli(cursor).atZone(zone)
                val nextHourStart = zdt.truncatedTo(java.time.temporal.ChronoUnit.HOURS)
                    .plusHours(1)
                    .toInstant()
                    .toEpochMilli()
                val segmentEnd = minOf(clampedEnd, nextHourStart)
                if (segmentEnd <= cursor) break
                val dateKey = zdt.toLocalDate().toString()
                val hour = zdt.hour.coerceIn(0, 23)
                val mapKey = "$dateKey|$pkg"
                val buckets = hourlyMsByKey.getOrPut(mapKey) { LongArray(24) }
                buckets[hour] += (segmentEnd - cursor)
                cursor = segmentEnd
            }
        }

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            val ts = event.timeStamp

            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND,
                UsageEvents.Event.ACTIVITY_RESUMED -> {
                    if (activePkg != pkg) {
                        if (activePkg != null && activeStart > 0L) {
                            recordInterval(activePkg!!, activeStart, ts)
                        }
                        activePkg = pkg
                        activeStart = ts
                        if (pkg != packageName) {
                            val dateKey = Instant.ofEpochMilli(ts).atZone(zone).toLocalDate().toString()
                            val mapKey = "$dateKey|$pkg"
                            openCountByKey[mapKey] = (openCountByKey[mapKey] ?: 0) + 1
                        }
                    }
                }
                UsageEvents.Event.MOVE_TO_BACKGROUND,
                UsageEvents.Event.ACTIVITY_STOPPED,
                UsageEvents.Event.ACTIVITY_PAUSED -> {
                    if (activePkg == pkg && activeStart > 0L) {
                        recordInterval(pkg, activeStart, ts)
                        activePkg = null
                        activeStart = 0L
                    }
                }
            }
        }

        if (activePkg != null && activeStart > 0L) {
            recordInterval(activePkg!!, activeStart, nowMs)
        }

        val rows = mutableListOf<Map<String, Any>>()
        for ((mapKey, buckets) in hourlyMsByKey) {
            val sep = mapKey.indexOf('|')
            if (sep <= 0) continue
            val dateKey = mapKey.substring(0, sep)
            val pkg = mapKey.substring(sep + 1)
            val hourlyMinutes = buckets.map { (it / 60_000L).toInt() }
            val totalMinutes = (buckets.sum() / 60_000L).toInt()
            val opens = openCountByKey[mapKey] ?: 0
            if (totalMinutes <= 0 && opens <= 0) continue
            rows.add(
                mapOf(
                    "dateKey" to dateKey,
                    "packageName" to pkg,
                    "totalMinutes" to totalMinutes,
                    "hourlyMinutes" to hourlyMinutes,
                    "openCount" to opens
                )
            )
        }
        return rows
    }
}
