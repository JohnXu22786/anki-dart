/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.Calendar
import java.util.concurrent.atomic.AtomicBoolean

internal object ReviewReminderAlarms {
    private const val PREFERENCES = "anki_review_reminder_alarms"
    const val ACTION_FIRE = "net.anki.anki_app.REVIEW_REMINDER_FIRE"
    const val ACTION_BOOT = "net.anki.anki_app.REVIEW_REMINDER_BOOT"
    const val EXTRA_PROFILE = "profileId"
    const val EXTRA_REMINDER = "reminderId"
    const val EXTRA_GENERATION = "generation"
    const val EXTRA_AT = "atMillis"
    const val EXTRA_BASE_AT = "baseAtMillis"
    const val EXTRA_ATTEMPT = "attempt"
    const val EXTRA_HOUR = "hour"
    const val EXTRA_MINUTE = "minute"
    const val EXTRA_TAP_PAYLOAD = "reviewReminderPayload"
    private const val CHANNEL_ID = "review_reminders"
    private val stateLock = Any()
    private val deliveredInProcess = mutableSetOf<String>()

    fun schedule(
        context: Context,
        profileId: String,
        reminderId: Int,
        generation: Int,
        atMillis: Long,
        attempt: Int = 0,
        baseAtMillis: Long = atMillis,
        hour: Int = Calendar.getInstance().apply { timeInMillis = atMillis }.get(Calendar.HOUR_OF_DAY),
        minute: Int = Calendar.getInstance().apply { timeInMillis = atMillis }.get(Calendar.MINUTE),
    ) = synchronized(stateLock) {
        val intent = alarmIntent(context, profileId, reminderId, generation, atMillis, attempt, baseAtMillis, hour, minute)
        save(context, profileId, reminderId, generation, atMillis, baseAtMillis, attempt, hour, minute)
        val pending = PendingIntent.getBroadcast(
            context,
            requestCode(profileId, reminderId),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pending)
    }

    fun cancel(context: Context, profileId: String, reminderId: Int) = synchronized(stateLock) {
        val key = key(profileId, reminderId)
        val prefs = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val raw = prefs.getString(key, null)
        val value = runCatching { JSONObject(raw ?: "{}") }.getOrDefault(JSONObject())
        val generation = value.optInt(EXTRA_GENERATION, 0)
        val intent = alarmIntent(
            context, profileId, reminderId, generation, 0, 0, 0,
            value.optInt(EXTRA_HOUR, 0), value.optInt(EXTRA_MINUTE, 0),
        )
        val pending = PendingIntent.getBroadcast(
            context,
            requestCode(profileId, reminderId),
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pending != null) {
            (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pending)
            pending.cancel()
        }
        NotificationManagerCompat.from(context).cancel(notificationId(profileId, reminderId))
        deliveredInProcess.removeAll {
            it.startsWith("$profileId:$reminderId:")
        }
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .edit().remove(deliveredKey(profileId, reminderId)).commit()
        if (!prefs.edit().remove(key).commit()) {
            throw IllegalStateException("Could not cancel persisted reminder alarm")
        }
    }

    fun restoreAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        for ((_, raw) in prefs.all) {
            if (raw !is String) continue
            runCatching {
                val value = JSONObject(raw)
                schedule(
                    context,
                    value.getString(EXTRA_PROFILE),
                    value.getInt(EXTRA_REMINDER),
                    value.getInt(EXTRA_GENERATION),
                    value.getLong(EXTRA_AT),
                    attempt = value.optInt(EXTRA_ATTEMPT, 0),
                    baseAtMillis = value.optLong(EXTRA_BASE_AT, value.getLong(EXTRA_AT)),
                    hour = value.optInt(EXTRA_HOUR, Calendar.getInstance().apply { timeInMillis = value.getLong(EXTRA_AT) }.get(Calendar.HOUR_OF_DAY)),
                    minute = value.optInt(EXTRA_MINUTE, Calendar.getInstance().apply { timeInMillis = value.getLong(EXTRA_AT) }.get(Calendar.MINUTE)),
                )
            }.onFailure { Log.w("ReviewReminderAlarm", "Could not restore reminder alarm", it) }
        }
    }

    fun isCurrent(context: Context, profileId: String, reminderId: Int, generation: Int): Boolean = synchronized(stateLock) {
        val raw = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .getString(key(profileId, reminderId), null) ?: return false
        return runCatching { JSONObject(raw).optInt(EXTRA_GENERATION, -1) == generation }
            .getOrDefault(false)
    }

    fun deliver(
        context: Context,
        request: Map<*, *>,
    ): Boolean = synchronized(stateLock) {
        val profileId = request["profileId"] as? String ?: return false
        val reminderId = (request["reminderId"] as? Number)?.toInt() ?: return false
        val generation = (request["generation"] as? Number)?.toInt() ?: return false
        val occurrenceAtMillis = (request["occurrenceAtMillis"] as? Number)?.toLong() ?: return false
        val current = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val alarm = current.getString(key(profileId, reminderId), null) ?: return false
        if (runCatching { JSONObject(alarm).optInt(EXTRA_GENERATION, -1) == generation }.getOrDefault(false).not()) {
            return false
        }
        val deliveredKey = deliveredKey(profileId, reminderId)
        val deliveryIdentity = "$profileId:$reminderId:$generation"
        val occurrenceIdentity = "$generation:$occurrenceAtMillis"
        if (current.getString(deliveredKey, null) == occurrenceIdentity ||
            deliveredInProcess.contains("$deliveryIdentity:$occurrenceAtMillis")
        ) return false
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED
        ) return false

        val title = request["title"] as? String ?: return false
        val body = request["body"] as? String ?: return false
        val channelName = request["channelName"] as? String ?: return false
        val channelDescription = request["channelDescription"] as? String ?: return false
        val payload = request["payload"] as? String ?: return false
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notificationManager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, channelName, NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = channelDescription
                },
            )
        }
        val tapIntent = Intent(context, MainActivity::class.java).apply {
            action = "net.anki.anki_app.REVIEW_REMINDER_TAP"
            data = Uri.parse("anki-reminder-tap:///${Uri.encode(profileId)}/$reminderId")
            putExtra(EXTRA_TAP_PAYLOAD, payload)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val tapPendingIntent = PendingIntent.getActivity(
            context,
            notificationId(profileId, reminderId),
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(tapPendingIntent)
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()
        NotificationManagerCompat.from(context).notify(notificationId(profileId, reminderId), notification)
        deliveredInProcess.add("$deliveryIdentity:$occurrenceAtMillis")
        // Posting happens first. If durable bookkeeping fails, a retry remains
        // safe because this notification uses a stable ID and onlyAlertOnce.
        current.edit().putString(deliveredKey, occurrenceIdentity).commit()
        true
    }

    private fun deliveredKey(profileId: String, reminderId: Int) = "delivered:$profileId:$reminderId"

    private fun notificationId(profileId: String, reminderId: Int): Int {
        var hash = 0x811c9dc5.toInt()
        "$profileId:$reminderId".toByteArray(Charsets.UTF_8).forEach { byte ->
            hash = (hash xor (byte.toInt() and 0xff)) * 0x01000193
        }
        return hash and 0x7fffffff
    }

    private fun save(
        context: Context,
        profileId: String,
        reminderId: Int,
        generation: Int,
        atMillis: Long,
        baseAtMillis: Long,
        attempt: Int,
        hour: Int,
        minute: Int,
    ) {
        val value = JSONObject()
            .put(EXTRA_PROFILE, profileId)
            .put(EXTRA_REMINDER, reminderId)
            .put(EXTRA_GENERATION, generation)
            .put(EXTRA_AT, atMillis)
            .put(EXTRA_BASE_AT, baseAtMillis)
            .put(EXTRA_ATTEMPT, attempt)
            .put(EXTRA_HOUR, hour)
            .put(EXTRA_MINUTE, minute)
        val stored = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .edit().putString(key(profileId, reminderId), value.toString()).commit()
        if (!stored) throw IllegalStateException("Could not persist reminder alarm")
    }

    private fun key(profileId: String, reminderId: Int) = "$profileId:$reminderId"

    private fun requestCode(profileId: String, reminderId: Int): Int =
        ("$profileId:$reminderId").hashCode()

    fun alarmIntent(
        context: Context,
        profileId: String,
        reminderId: Int,
        generation: Int,
        atMillis: Long,
        attempt: Int,
        baseAtMillis: Long,
        hour: Int,
        minute: Int,
    ) = Intent(context, ReviewReminderAlarmReceiver::class.java).apply {
        action = ACTION_FIRE
        data = Uri.parse("anki-reminder:///${Uri.encode(profileId)}/$reminderId")
        putExtra(EXTRA_PROFILE, profileId)
        putExtra(EXTRA_REMINDER, reminderId)
        putExtra(EXTRA_GENERATION, generation)
        putExtra(EXTRA_AT, atMillis)
        putExtra(EXTRA_BASE_AT, baseAtMillis)
        putExtra(EXTRA_ATTEMPT, attempt)
        putExtra(EXTRA_HOUR, hour)
        putExtra(EXTRA_MINUTE, minute)
    }
}

/** Receives an alarm, asks the live Flutter collection owner or a headless
 * Flutter engine to evaluate it, and never posts a static notification itself.
 */
class ReviewReminderAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ReviewReminderAlarms.ACTION_FIRE) return
        val profileId = intent.getStringExtra(ReviewReminderAlarms.EXTRA_PROFILE) ?: return
        val reminderId = intent.getIntExtra(ReviewReminderAlarms.EXTRA_REMINDER, -1)
        val generation = intent.getIntExtra(ReviewReminderAlarms.EXTRA_GENERATION, -1)
        val atMillis = intent.getLongExtra(ReviewReminderAlarms.EXTRA_AT, 0L)
        val baseAtMillis = intent.getLongExtra(ReviewReminderAlarms.EXTRA_BASE_AT, atMillis)
        val attempt = intent.getIntExtra(ReviewReminderAlarms.EXTRA_ATTEMPT, 0)
        val reminderHour = intent.getIntExtra(ReviewReminderAlarms.EXTRA_HOUR, -1)
        val reminderMinute = intent.getIntExtra(ReviewReminderAlarms.EXTRA_MINUTE, -1)
        if (reminderId < 0 || generation < 0 ||
            reminderHour !in 0..23 || reminderMinute !in 0..59 ||
            !ReviewReminderAlarms.isCurrent(context, profileId, reminderId, generation)
        ) return

        val requestKey = "$profileId:$reminderId:$generation"
        synchronized(activeRequests) {
            if (!activeRequests.add(requestKey)) return
        }
        val pendingResult = goAsync()
        val wakeLock = (context.getSystemService(Context.POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Anki:ReviewReminderAlarm")
        wakeLock.acquire(CALLBACK_TIMEOUT_MS + 5_000L)
        val data = mapOf(
            "profileId" to profileId,
            "reminderId" to reminderId,
            "generation" to generation,
            "occurrenceAtMillis" to baseAtMillis,
        )
        val completed = AtomicBoolean(false)
        var engine: FlutterEngine? = null
        val handler = Handler(Looper.getMainLooper())
        // Persist the next occurrence before evaluating so process death after
        // an OS post cannot restore this already-fired occurrence on reboot.
        try {
            scheduleNextDay(context, profileId, reminderId, generation, baseAtMillis, reminderHour, reminderMinute)
        } catch (error: Throwable) {
            Log.e("ReviewReminderAlarm", "Could not persist fallback reminder alarm", error)
        }
        val timeout = Runnable {
            try {
                finishOnce(context, pendingResult, completed, requestKey, profileId, reminderId, generation, baseAtMillis, reminderHour, reminderMinute, attempt)
            } finally {
                engine?.destroy()
                if (wakeLock.isHeld) wakeLock.release()
            }
        }
        handler.postDelayed(timeout, CALLBACK_TIMEOUT_MS)

        fun finish(result: String?) {
            if (!completed.compareAndSet(false, true)) return
            handler.removeCallbacks(timeout)
            val outcome = result ?: "retry"
            try {
                if (ReviewReminderAlarms.isCurrent(context, profileId, reminderId, generation)) {
                    when (outcome) {
                        "stale" -> ReviewReminderAlarms.cancel(context, profileId, reminderId)
                        "retry" -> if (attempt < MAX_RETRIES) {
                            ReviewReminderAlarms.schedule(
                                context, profileId, reminderId, generation,
                                System.currentTimeMillis() + RETRY_DELAY_MS, attempt + 1,
                                baseAtMillis, reminderHour, reminderMinute,
                            )
                        } else scheduleNextDay(context, profileId, reminderId, generation, baseAtMillis, reminderHour, reminderMinute)
                        else -> scheduleNextDay(context, profileId, reminderId, generation, baseAtMillis, reminderHour, reminderMinute)
                    }
                }
            } catch (error: Throwable) {
                Log.e("ReviewReminderAlarm", "Could not update reminder alarm state", error)
                if (ReviewReminderAlarms.isCurrent(context, profileId, reminderId, generation)) {
                    runCatching {
                        ReviewReminderAlarms.schedule(
                            context, profileId, reminderId, generation,
                            System.currentTimeMillis() + RETRY_DELAY_MS, attempt + 1,
                            baseAtMillis, reminderHour, reminderMinute,
                        )
                    }.onFailure { Log.e("ReviewReminderAlarm", "Could not retry reminder alarm", it) }
                }
            } finally {
                engine?.destroy()
                if (wakeLock.isHeld) wakeLock.release()
                synchronized(activeRequests) { activeRequests.remove(requestKey) }
                pendingResult.finish()
            }
        }

        val liveChannel = MainActivity.reviewReminderAlarmChannel
        if (liveChannel != null) {
            liveChannel.invokeMethod("evaluate", data, object : MethodChannel.Result {
                override fun success(result: Any?) = finish(result as? String)
                override fun error(code: String, message: String?, details: Any?) = finish("retry")
                override fun notImplemented() = finish("retry")
            })
            return
        }

        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context.applicationContext)
            loader.ensureInitializationComplete(context.applicationContext, null)
            engine = FlutterEngine(context.applicationContext)
            io.flutter.plugins.GeneratedPluginRegistrant.registerWith(engine!!)
            val channel = MethodChannel(
                engine!!.dartExecutor.binaryMessenger,
                "net.anki/review_reminders_background",
            )
            channel.setMethodCallHandler { call, result ->
                if (call.method == "deliver") {
                    val request = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                    try {
                        result.success(ReviewReminderAlarms.deliver(context.applicationContext, request))
                    } catch (error: Throwable) {
                        result.error("reminder_delivery_failed", error.message, null)
                    }
                } else if (call.method == "ready") {
                    channel.invokeMethod("evaluate", data, object : MethodChannel.Result {
                        override fun success(resultValue: Any?) = finish(resultValue as? String)
                        override fun error(code: String, message: String?, details: Any?) = finish("retry")
                        override fun notImplemented() = finish("retry")
                    })
                    result.success(null)
                } else result.notImplemented()
            }
            val entrypoint = DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "package:anki_app/review_reminder_background.dart",
                "reviewReminderBackgroundMain",
            )
            engine!!.dartExecutor.executeDartEntrypoint(entrypoint)
        } catch (error: Throwable) {
            Log.e("ReviewReminderAlarm", "Background evaluator startup failed", error)
            finish("retry")
        }
    }

    private fun finishOnce(
        context: Context,
        pendingResult: PendingResult,
        completed: AtomicBoolean,
        requestKey: String,
        profileId: String,
        reminderId: Int,
        generation: Int,
        baseAtMillis: Long,
        reminderHour: Int,
        reminderMinute: Int,
        attempt: Int,
    ) {
        if (!completed.compareAndSet(false, true)) return
        try {
            if (ReviewReminderAlarms.isCurrent(context, profileId, reminderId, generation)) {
                if (attempt < MAX_RETRIES) {
                    ReviewReminderAlarms.schedule(
                        context, profileId, reminderId, generation,
                        System.currentTimeMillis() + RETRY_DELAY_MS, attempt + 1,
                        baseAtMillis, reminderHour, reminderMinute,
                    )
                } else scheduleNextDay(context, profileId, reminderId, generation, baseAtMillis, reminderHour, reminderMinute)
            }
        } catch (error: Throwable) {
            Log.e("ReviewReminderAlarm", "Timed-out reminder could not be rescheduled", error)
        } finally {
            synchronized(activeRequests) { activeRequests.remove(requestKey) }
            pendingResult.finish()
        }
    }

    private fun scheduleNextDay(
        context: Context,
        profileId: String,
        reminderId: Int,
        generation: Int,
        firedAt: Long,
        reminderHour: Int,
        reminderMinute: Int,
    ) {
        val calendar = Calendar.getInstance().apply {
            timeInMillis = firedAt
            set(Calendar.HOUR_OF_DAY, reminderHour)
            set(Calendar.MINUTE, reminderMinute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        do {
            calendar.add(Calendar.DAY_OF_MONTH, 1)
        } while (calendar.timeInMillis <= System.currentTimeMillis())
        ReviewReminderAlarms.schedule(
            context,
            profileId,
            reminderId,
            generation,
            calendar.timeInMillis,
            baseAtMillis = calendar.timeInMillis,
            hour = reminderHour,
            minute = reminderMinute,
        )
    }

    companion object {
        private const val CALLBACK_TIMEOUT_MS = 45_000L
        private const val RETRY_DELAY_MS = 15 * 60 * 1000L
        private const val MAX_RETRIES = 3
        private val activeRequests = mutableSetOf<String>()
    }
}

class ReviewReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            intent.action == ReviewReminderAlarms.ACTION_BOOT
        ) {
            ReviewReminderAlarms.restoreAll(context.applicationContext)
        }
    }
}
