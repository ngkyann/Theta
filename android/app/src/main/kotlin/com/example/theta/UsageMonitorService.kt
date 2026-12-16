package com.example.theta

import android.app.*
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId

class UsageMonitorService : Service() {
    companion object {
        const val ACTION_START = "com.example.theta.START_MONITOR"
        private const val CHANNEL_ID = "theta_monitor_status"
        private const val ALERT_CHANNEL_ID = "theta_limit_alerts"
        private const val STATUS_ID = 7100
        // Frequent polling is only for reading UsageEvents; Mode 2 time is
        // measured from event timestamps rather than aggregated UsageStats.
        private const val POLL_MS = 1_000L
    }

    private val handler = Handler(Looper.getMainLooper())
    private var lastEventTime = 0L
    private var foregroundPackage: String? = null
    private var foregroundStartedAtWall = 0L
    private val accumulated = mutableMapOf<String, Long>()
    private val lastAlert = mutableMapOf<String, Long>()
    private var dayKey = LocalDate.now().toString()

    private val poll = object : Runnable {
        override fun run() {
            try {
                checkUsage()
            } catch (_: Exception) {
                // A temporary UsageEvents query failure must not terminate the service loop.
            } finally {
                handler.postDelayed(this, POLL_MS)
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        createChannels()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_START || intent == null) {
            val notification = statusNotification()
            startForeground(STATUS_ID, notification)
            getSystemService(NotificationManager::class.java)?.notify(STATUS_ID, notification)
            if (lastEventTime == 0L) rebuildTodayState()
            handler.removeCallbacks(poll)
            handler.post(poll)
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        handler.removeCallbacks(poll)
        super.onDestroy()
    }

    private fun createChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Trạng thái theo dõi Theta",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Thông báo cho biết Theta đang theo dõi giới hạn đã thiết lập."
                }
            )
            manager.createNotificationChannel(
                NotificationChannel(
                    ALERT_CHANNEL_ID,
                    "Nhắc nhở giới hạn sử dụng",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Nhắc khi bạn đạt giới hạn thời gian của ứng dụng đã chọn."
                }
            )
        }
    }

    private fun statusNotification(): Notification {
        val configsCount = runCatching {
            val raw = getSharedPreferences("theta_monitor", Context.MODE_PRIVATE)
                .getString("configs", "[]") ?: "[]"
            JSONArray(raw).length()
        }.getOrDefault(0)

        val contentText = if (configsCount > 0) {
            "Đang theo dõi thời gian sử dụng và $configsCount giới hạn."
        } else {
            "Đang theo dõi thời gian sử dụng ứng dụng trong nền."
        }

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val contentPendingIntent = launchIntent?.let {
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            PendingIntent.getActivity(this, 0, it, flags)
        }

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle("Theta · Đang theo dõi")
            .setContentText(contentText)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .apply {
                if (contentPendingIntent != null) setContentIntent(contentPendingIntent)
            }
            .build()
    }

    /**
     * Reconstruct today's foreground intervals after service start/restart.
     * This avoids depending on delayed UsageStats aggregate totals.
     */
    private fun rebuildTodayState() {
        accumulated.clear()
        foregroundPackage = null
        foregroundStartedAtWall = 0L
        val start = startOfDay()
        val now = System.currentTimeMillis()
        val usage = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        processEvents(usage.queryEvents(start, now))
        lastEventTime = now
    }

    private fun processEvents(events: UsageEvents) {
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            val eventTime = event.timeStamp

            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND,
                UsageEvents.Event.ACTIVITY_RESUMED -> {
                    if (foregroundPackage != pkg) {
                        closeForegroundInterval(eventTime)
                        foregroundPackage = pkg
                        foregroundStartedAtWall = eventTime
                    }
                }

                UsageEvents.Event.MOVE_TO_BACKGROUND,
                UsageEvents.Event.ACTIVITY_STOPPED -> {
                    if (foregroundPackage == pkg) closeForegroundInterval(eventTime)
                }

                UsageEvents.Event.ACTIVITY_PAUSED -> {
                    // ACTIVITY_PAUSED may be followed by another resumed activity
                    // from the same package; treating it as an exit is conservative.
                    if (foregroundPackage == pkg) closeForegroundInterval(eventTime)
                }
            }
        }
    }

    private fun closeForegroundInterval(atWallTime: Long) {
        val pkg = foregroundPackage
        if (pkg != null && foregroundStartedAtWall > 0L) {
            val duration = (atWallTime - foregroundStartedAtWall).coerceAtLeast(0L)
            accumulated[pkg] = (accumulated[pkg] ?: 0L) + duration
        }
        foregroundPackage = null
        foregroundStartedAtWall = 0L
    }

    private fun currentForegroundDuration(now: Long): Long {
        if (foregroundPackage == null || foregroundStartedAtWall <= 0L) return 0L
        return (now - foregroundStartedAtWall).coerceAtLeast(0L)
    }

    private fun checkUsage() {
        val today = LocalDate.now().toString()
        if (today != dayKey) {
            dayKey = today
            lastAlert.clear()
            rebuildTodayState()
        }

        val usage = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val from = if (lastEventTime > 0L) lastEventTime else startOfDay()
        if (now > from) processEvents(usage.queryEvents(from, now))
        lastEventTime = now

        val configs = try {
            JSONArray(
                getSharedPreferences("theta_monitor", MODE_PRIVATE)
                    .getString("configs", "[]") ?: "[]"
            )
        } catch (_: Exception) {
            JSONArray()
        }

        val currentPackage = foregroundPackage
        for (i in 0 until configs.length()) {
            val item = configs.optJSONObject(i) ?: continue
            val pkg = item.optString("packageName")
            if (pkg.isBlank() || pkg != currentPackage) continue

            val mode = item.optInt("mode", 1)
            val value = item.optString("value", if (mode == 1) "22:00" else "01:00")
            val parts = value.split(":")
            val hh = parts.getOrNull(0)?.toIntOrNull() ?: continue
            val mm = parts.getOrNull(1)?.toIntOrNull() ?: continue
            if (hh !in 0..23 || mm !in 0..59) continue

            val reached = if (mode == 1) {
                val target = LocalTime.of(hh, mm)
                !LocalTime.now().isBefore(target)
            } else {
                val thresholdMs = (hh * 60L + mm) * 60_000L
                val totalMs = (accumulated[pkg] ?: 0L) + currentForegroundDuration(now)
                thresholdMs > 0L && totalMs >= thresholdMs
            }

            if (reached) {
                val previous = lastAlert[pkg] ?: 0L
                if (now - previous >= 60_000L) {
                    showAlert(pkg, item.optString("name", pkg), mode, value)
                    lastAlert[pkg] = now
                }
            }
        }
    }

    private fun startOfDay(): Long =
        LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()

    private fun showAlert(pkg: String, name: String, mode: Int, value: String) {
        val title = if (mode == 1) "Đã đến giờ giới hạn" else "Đã đạt thời lượng sử dụng"
        val detail = if (mode == 1) {
            "Mốc bạn đặt: $value. $name vẫn đang được sử dụng. Bạn có thể chuyển sang việc khác hoặc tạm nghỉ."
        } else {
            "Giới hạn hôm nay: $value. $name vẫn đang được sử dụng và đã đạt tổng thời lượng bạn đặt. Bạn có thể tạm nghỉ."
        }
        val notification = NotificationCompat.Builder(this, ALERT_CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(title)
            .setContentText("$name vẫn đang được sử dụng.")
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .setBigContentTitle("$title · $name")
                    .bigText(detail)
            )
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .build()

        val id = pkg.hashCode() and 0x7fffffff
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
            .notify(id, notification)
    }
}
