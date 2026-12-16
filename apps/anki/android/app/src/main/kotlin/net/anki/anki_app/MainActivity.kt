/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.content.Intent
import android.os.Bundle
import org.json.JSONObject
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var shortcutChannel: MethodChannel? = null
    private var reminderChannel: MethodChannel? = null
    private var widgetChannel: MethodChannel? = null
    private var pendingHomeWidgetLaunch: HomeWidgetLaunch? = null
    private var statisticsPrintChannel: MethodChannel? = null
    private val statisticsPrintBridge by lazy { StatisticsPrintBridge(this) }
    private val reviewDeckLaunchState = ReviewDeckLaunchState()
    private val shortcutBridge by lazy {
        DeckShortcutBridge(object : DeckShortcutPlatform {
            override fun isPinSupported(): Boolean =
                ShortcutManagerCompat.isRequestPinShortcutSupported(this@MainActivity)

            override fun requestPin(request: DeckShortcutRequest): Boolean {
                val launchIntent = Intent(this@MainActivity, MainActivity::class.java)
                    .setAction(Intent.ACTION_VIEW)
                    .putExtra(ReviewDeckIntentContract.EXTRA_DECK_ID, request.deckId)
                val shortcut = ShortcutInfoCompat.Builder(
                    this@MainActivity,
                    "anki_deck_${request.deckId}",
                )
                    .setShortLabel(request.shortLabel)
                    .setLongLabel(request.longLabel)
                    .setIcon(
                        IconCompat.createWithResource(
                            this@MainActivity,
                            R.mipmap.ic_launcher,
                        ),
                    )
                    .setIntent(launchIntent)
                    .build()
                return ShortcutManagerCompat.requestPinShortcut(
                    this@MainActivity,
                    shortcut,
                    null,
                )
            }
        })
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        reviewDeckLaunchState.rememberColdStart(reviewDeckIdFrom(intent))
        rememberReminderTap(intent)
        rememberHomeWidgetLaunch(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        shortcutChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .also { channel -> channel.setMethodCallHandler(::handleShortcutCall) }
        reminderChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            REMINDER_CHANNEL,
        ).also { channel ->
            reviewReminderAlarmChannel = channel
            channel.setMethodCallHandler(::handleReminderCall)
        }
        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
            .also { channel -> channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "takePendingHomeWidgetLaunch" -> result.success(takePendingHomeWidgetLaunch())
                    "publishSnapshot" -> {
                        try {
                            val snapshot = call.arguments as? Map<*, *>
                                ?: throw IllegalArgumentException("Missing widget snapshot")
                            result.success(publishHomeWidgetSnapshot(snapshot))
                        } catch (error: Throwable) {
                            result.error("widget_update_failed", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            } }
        homeWidgetRefreshChannel = widgetChannel
        statisticsPrintChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            STATISTICS_PRINT_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler(statisticsPrintBridge::handle)
        }
    }

    override fun onDestroy() {
        if (reviewReminderAlarmChannel === reminderChannel) {
            reviewReminderAlarmChannel = null
        }
        if (homeWidgetRefreshChannel === widgetChannel) {
            homeWidgetRefreshChannel = null
        }
        reminderChannel = null
        widgetChannel = null
        statisticsPrintChannel?.setMethodCallHandler(null)
        statisticsPrintChannel = null
        statisticsPrintBridge.dispose()
        super.onDestroy()
    }

    private fun handleReminderCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "deliver" -> {
                val args = call.arguments as? Map<*, *> ?: run {
                    result.success(false)
                    return
                }
                try {
                    result.success(ReviewReminderAlarms.deliver(this, args))
                } catch (error: Throwable) {
                    result.error("reminder_delivery_failed", error.message, null)
                }
            }
            "takeReminderTap" -> result.success(takePendingReminderTap())
            "schedule" -> {
                val args = call.arguments as? Map<*, *> ?: run {
                    result.error("invalid_arguments", "Missing reminder schedule arguments", null)
                    return
                }
                val profileId = args["profileId"] as? String
                val reminderId = (args["reminderId"] as? Number)?.toInt()
                val generation = (args["generation"] as? Number)?.toInt()
                val atMillis = (args["atMillis"] as? Number)?.toLong()
                val hour = (args["hour"] as? Number)?.toInt()
                val minute = (args["minute"] as? Number)?.toInt()
                if (profileId == null || reminderId == null || generation == null ||
                    atMillis == null || hour == null || hour !in 0..23 ||
                    minute == null || minute !in 0..59
                ) {
                    result.error("invalid_arguments", "Invalid reminder schedule arguments", null)
                    return
                }
                try {
                    ReviewReminderAlarms.schedule(
                        this, profileId, reminderId, generation, atMillis,
                        hour = hour, minute = minute,
                    )
                    result.success(null)
                } catch (error: Throwable) {
                    result.error("alarm_schedule_failed", error.message, null)
                }
            }
            "cancel" -> {
                val args = call.arguments as? Map<*, *> ?: run {
                    result.error("invalid_arguments", "Missing reminder identity", null)
                    return
                }
                val profileId = args["profileId"] as? String
                val reminderId = (args["reminderId"] as? Number)?.toInt()
                if (profileId == null || reminderId == null) {
                    result.error("invalid_arguments", "Invalid reminder identity", null)
                    return
                }
                try {
                    ReviewReminderAlarms.cancel(this, profileId, reminderId)
                    result.success(null)
                } catch (error: Throwable) {
                    result.error("alarm_cancel_failed", error.message, null)
                }
            }
            "ready" -> result.success(null)
            else -> result.notImplemented()
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val homeWidgetLaunch = rememberHomeWidgetLaunch(intent)
        if (homeWidgetLaunch != null) {
            widgetChannel?.invokeMethod(
                "homeWidgetLaunch",
                mapOf(
                    "action" to homeWidgetLaunch.action,
                    "deckId" to homeWidgetLaunch.deckId?.toString(),
                    "profileId" to homeWidgetLaunch.profileId,
                ),
                object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        synchronized(this@MainActivity) {
                            if (pendingHomeWidgetLaunch == homeWidgetLaunch) {
                                pendingHomeWidgetLaunch = null
                            }
                        }
                    }

                    override fun error(code: String, message: String?, details: Any?) = Unit
                    override fun notImplemented() = Unit
                },
            )
        }
        val reminderPayload = rememberReminderTap(intent)
        if (reminderPayload != null) {
            reminderChannel?.invokeMethod(
                "reminderTap",
                reminderPayload,
                object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        synchronized(reminderTapLock) {
                            if (pendingReminderTap == reminderPayload) {
                                pendingReminderTap = null
                            }
                        }
                    }

                    override fun error(code: String, message: String?, details: Any?) = Unit
                    override fun notImplemented() = Unit
                },
            )
        }
        val deckId = reviewDeckIdFrom(intent) ?: return
        val channel = shortcutChannel
        val launchGeneration = reviewDeckLaunchState.beginWarmLaunch(
            deckId,
            canDeliverImmediately = channel != null,
        )
        if (channel == null) return
        channel.invokeMethod(
            REVIEW_DECK_LAUNCH_METHOD,
            mapOf("deckId" to deckId.toString()),
            object : MethodChannel.Result {
                override fun success(result: Any?) {
                    readLaunch { intent?.removeExtra(ReviewDeckIntentContract.EXTRA_DECK_ID) }
                }

                override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                    reviewDeckLaunchState.rememberDeliveryFailure(deckId, launchGeneration)
                }

                override fun notImplemented() {
                    reviewDeckLaunchState.rememberDeliveryFailure(deckId, launchGeneration)
                }
            },
        )
    }

    private inline fun <T> readLaunch(block: () -> T): T? = try {
        block()
    } catch (_: RuntimeException) {
        // External callers may supply unreadable parcel data.
        null
    }

    private fun rememberReminderTap(intent: Intent?): String? {
        if (intent?.action != "net.anki.anki_app.REVIEW_REMINDER_TAP") return null
        val payload = readLaunch { intent?.getStringExtra(ReviewReminderAlarms.EXTRA_TAP_PAYLOAD) }
            ?: return null
        val parts = payload.split(':')
        if (parts.size != 2 || !Regex("default|p_[0-9a-f]{8}").matches(parts[0])) return null
        val id = parts[1].toIntOrNull() ?: return null
        if (parts[1] != id.toString() || intent.dataString != "anki-reminder-tap:///${parts[0]}/$id") return null
        synchronized(reminderTapLock) {
            pendingReminderTap = payload
        }
        readLaunch { intent?.removeExtra(ReviewReminderAlarms.EXTRA_TAP_PAYLOAD) }
        return payload
    }

    private fun takePendingReminderTap(): String? = synchronized(reminderTapLock) {
        pendingReminderTap.also { pendingReminderTap = null }
    }

    private fun rememberHomeWidgetLaunch(intent: Intent?): HomeWidgetLaunch? {
        val launch = readLaunch { HomeWidgetLaunch.fromIntent(intent) } ?: return null
        synchronized(this) { pendingHomeWidgetLaunch = launch }
        readLaunch { intent?.removeExtra(HomeWidgetLaunch.ACTION_EXTRA) }
        readLaunch { intent?.removeExtra(HomeWidgetLaunch.DECK_ID_EXTRA) }
        readLaunch { intent?.removeExtra(HomeWidgetLaunch.PROFILE_ID_EXTRA) }
        return launch
    }

    private fun takePendingHomeWidgetLaunch(): Map<String, Any?>? = synchronized(this) {
        val launch = pendingHomeWidgetLaunch ?: readLaunch { HomeWidgetLaunch.fromIntent(intent) }
            ?: return@synchronized null
        pendingHomeWidgetLaunch = null
        mapOf(
            "action" to launch.action,
            "deckId" to launch.deckId?.toString(),
            "profileId" to launch.profileId,
        )
    }

    private fun publishHomeWidgetSnapshot(snapshot: Map<*, *>): Boolean {
        return saveHomeWidgetSnapshot(this, snapshot)
    }

    private fun handleShortcutCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isPinSupported" -> result.success(shortcutBridge.isPinSupported())
            "requestPin" -> result.success(shortcutBridge.requestPin(call.arguments))
            "takePendingReviewDeckLaunch" -> {
                val deckId = reviewDeckLaunchState.takePending()
                    ?: reviewDeckIdFrom(intent)?.toString()
                if (intent?.action == Intent.ACTION_VIEW &&
                    readLaunch { intent?.hasExtra(ReviewDeckIntentContract.EXTRA_DECK_ID) } == true
                ) {
                    readLaunch { intent?.removeExtra(ReviewDeckIntentContract.EXTRA_DECK_ID) }
                }
                result.success(deckId)
            }
            else -> result.notImplemented()
        }
    }

    @Suppress("DEPRECATION") // Typed lookup must distinguish a wrong-type extra from a real zero.
    private fun reviewDeckIdFrom(intent: Intent?): Long? {
        if (intent?.action != ReviewDeckIntentContract.ACTION_VIEW) return null
        return try {
            ReviewDeckIntentContract.deckId(
                intent.action,
                intent.hasExtra(ReviewDeckIntentContract.EXTRA_DECK_ID),
                intent.extras?.get(ReviewDeckIntentContract.EXTRA_DECK_ID),
            )
        } catch (_: RuntimeException) {
            // An external activity can supply an unreadable parcel.
            null
        }
    }

    companion object {
        private const val CHANNEL = "net.anki/shortcuts"
        private const val REMINDER_CHANNEL = "net.anki/review_reminders_background"
        private const val WIDGET_CHANNEL = "net.anki/android_widgets"
        private const val STATISTICS_PRINT_CHANNEL = "net.anki/statistics_print"
        private const val REVIEW_DECK_LAUNCH_METHOD = "reviewDeckLaunch"
        @Volatile
        var reviewReminderAlarmChannel: MethodChannel? = null
            private set
        @Volatile
        var homeWidgetRefreshChannel: MethodChannel? = null
            private set
        private val reminderTapLock = Any()
        private var pendingReminderTap: String? = null
    }
}

internal fun isValidHomeWidgetSnapshot(snapshot: Map<*, *>): Boolean {
    val status = snapshot["status"] as? String ?: return false
    return when (status) {
        "ready" -> snapshot["profileId"] is String &&
            snapshot["snapshotAt"] is String && snapshot["decks"] is List<*>
        "unavailable", "refresh-needed" -> snapshot["reason"] is String
        else -> false
    }
}

internal fun saveHomeWidgetSnapshot(context: android.content.Context, snapshot: Map<*, *>): Boolean {
    if (!isValidHomeWidgetSnapshot(snapshot)) return false
    val saved = context.getSharedPreferences("anki_home_widgets", android.content.Context.MODE_PRIVATE)
        .edit()
        .putString("snapshot", JSONObject(snapshot).toString())
        .commit()
    if (!saved) return false
    val scheduled = if (snapshot["status"] == "ready") {
        HomeWidgetDayRollover.scheduleFromSnapshot(context)
    } else false
    if (!scheduled) HomeWidgetDayRollover.scheduleRetry(context)
    AddNoteWidgetProvider.updateAll(context)
    DeckPickerWidgetProvider.updateAll(context)
    CardAnalysisWidgetProvider.updateAll(context)
    return true
}
