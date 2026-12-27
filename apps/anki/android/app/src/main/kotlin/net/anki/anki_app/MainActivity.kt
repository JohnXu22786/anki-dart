/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.content.Intent
import android.os.Bundle
import android.os.StatFs
import java.io.File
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
    private var externalLaunchChannel: MethodChannel? = null
    private var collectionCapacityChannel: MethodChannel? = null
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
        // Retain transient grants and text only in memory across configuration
        // changes. After process death require an explicit resend.
        val retained = lastNonConfigurationInstance as? LaunchQueue
        if (retained != null) externalQueue = retained
        if (savedInstanceState == null && retained == null) rememberExternalLaunch(intent)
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
        collectionCapacityChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            COLLECTION_CAPACITY_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "readActiveProfileCapacity") {
                    result.success(readCollectionCapacity(call.arguments as? String))
                } else {
                    result.notImplemented()
                }
            }
        }
        externalLaunchChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EXTERNAL_LAUNCH_CHANNEL)
            .also { channel -> channel.setMethodCallHandler { call, result ->
                if (call.method == "clearExternalLaunches") {
                    externalQueue.clear()
                    result.success(null)
                } else if (call.method == "ackExternalLaunch") {
                    val head = externalQueue.peekFirst()
                    if (head != null && head.id == call.arguments) externalQueue.pollFirst()
                    result.success(null)
                } else if (call.method != "takePendingExternalLaunch") {
                    result.notImplemented()
                } else {
                    val head = externalQueue.peekFirst()
                    val payload = head?.payload
                    if (payload is PendingDocument) {
                        var name = payload.name
                        val cancel = android.os.CancellationSignal()
                        val handler = android.os.Handler(android.os.Looper.getMainLooper())
                        var finished = false
                        fun complete(bytes: ByteArray?) {
                            if (finished) return
                            finished = true
                            if (externalLaunchChannel === channel) {
                                result.success(mapOf("id" to head?.id, "payload" to
                                    mapOf("name" to name, "bytes" to bytes)))
                            }
                        }
                        val stream = java.util.concurrent.atomic.AtomicReference<java.io.InputStream?>()
                        val reader = Thread {
                            val bytes = runCatching {
                                if (name == null) name = documentName(contentResolver.getType(payload.uri))
                                if (name == null) null else readSharedDocument(payload.uri, cancel, stream)
                            }.getOrNull()
                            readSlots.release()
                            handler.post { complete(bytes) }
                        }
                        handler.postDelayed({
                            if (!finished) {
                                complete(null)
                                reader.interrupt()
                                Thread {
                                    runCatching { stream.getAndSet(null)?.close() }
                                    cancel.cancel()
                                }.start()
                            }
                        }, 15000L)
                        if (readSlots.tryAcquire()) reader.start() else complete(null)
                    } else {
                        result.success(head?.let { mapOf("id" to it.id, "payload" to it.payload) })
                    }
                }
            } }
    }

    // The channel accepts a profile key, never a caller-supplied filesystem path.
    private fun readCollectionCapacity(profileKey: String?): Map<String, Long>? {
        if (profileKey == null || !PROFILE_KEY_PATTERN.matches(profileKey)) return null
        return runCatching {
            val collections = File(filesDir.canonicalFile, "collections")
            val collection = File(File(collections, profileKey), "collection.anki2")
            // An app-owned directory or file redirected by a symlink is not a
            // trustworthy source for this collection's volume measurement.
            if (collection.canonicalFile != collection || !collection.isFile) {
                return null
            }
            val collectionBytes = android.system.Os.stat(collection.path).st_size
            val availableBytes = StatFs(collection.path).availableBytes
            if (collection.canonicalFile != collection ||
                !collection.isFile || collectionBytes < 0 || availableBytes < 0
            ) {
                return null
            }
            mapOf("collectionBytes" to collectionBytes, "availableBytes" to availableBytes)
        }.getOrNull()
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
        externalLaunchChannel?.setMethodCallHandler(null)
        externalLaunchChannel = null
        collectionCapacityChannel?.setMethodCallHandler(null)
        collectionCapacityChannel = null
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
            "invalidateSnooze" -> {
                val request = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                try {
                    result.success(ReviewReminderAlarms.invalidateSnooze(this, request))
                } catch (error: Throwable) {
                    result.error("reminder_snooze_invalidation_failed", error.message, null)
                }
            }
            "validateSnooze" -> {
                val request = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                try {
                    result.success(ReviewReminderAlarms.validateSnooze(this, request))
                } catch (error: Throwable) {
                    result.error("reminder_snooze_validation_failed", error.message, null)
                }
            }
            "deliverSnoozed" -> {
                val request = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                try {
                    result.success(ReviewReminderAlarms.deliverSnoozed(this, request))
                } catch (error: Throwable) {
                    result.error("reminder_snooze_delivery_failed", error.message, null)
                }
            }
            "takeReminderTap" -> result.success(takePendingReminderTap())
            // Verifies the actual Dart path-provider/application profile
            // mapping without exposing the database path or profile contents.
            "verifySnoozeProfileStore" -> {
                val args = call.arguments as? Map<*, *>
                val support = args?.get("profileSupportDirectory") as? String
                val profile = args?.get("profileId") as? String
                result.success(support != null && profile != null &&
                    ReminderActiveProfile.matchesSupportPath(this, support) &&
                    ReminderActiveProfile.read(this) == profile)
            }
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
                    ReviewReminderAlarms.scheduleConfigured(
                        this, profileId, reminderId, generation, atMillis,
                        hour, minute,
                        (args["previousGeneration"] as? Number)?.toInt(),
                        args["snoozeRule"] as? String,
                        args["snoozeReconcile"] == true,
                        args["profileSupportDirectory"] as? String,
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
        rememberExternalLaunch(intent)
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

    private data class PendingDocument(val uri: android.net.Uri, val name: String?)

    private fun documentName(type: String?): String? = when (type) {
        "text/csv" -> "shared.csv"
        "text/tab-separated-values" -> "shared.tsv"
        "application/apkg", "application/vnd.anki.apkg" -> "shared.apkg"
        else -> null
    }
    private class Launch(val payload: Any, val id: String = java.util.UUID.randomUUID().toString())
    private class LaunchQueue : java.util.ArrayDeque<Launch>()
    private var externalQueue = LaunchQueue()

    override fun onRetainNonConfigurationInstance(): Any = externalQueue

    // Keep the transient URI inside Android. Larger files use the streaming picker.
    private fun readSharedDocument(uri: android.net.Uri, cancel: android.os.CancellationSignal,
        stream: java.util.concurrent.atomic.AtomicReference<java.io.InputStream?>): ByteArray? {
        cancel.throwIfCanceled()
        if (checkUriPermission(uri, android.os.Process.myPid(), android.os.Process.myUid(),
                Intent.FLAG_GRANT_READ_URI_PERMISSION) != android.content.pm.PackageManager.PERMISSION_GRANTED) return null
        val descriptor = contentResolver.openAssetFileDescriptor(uri, "r", cancel) ?: return null
        val input = try {
            descriptor.createInputStream()
        } catch (error: Exception) {
            descriptor.close()
            throw error
        }
        stream.set(input)
        return input.use {
            val output = java.io.ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            while (true) {
                cancel.throwIfCanceled()
                val count = it.read(buffer)
                if (count < 0) break
                if (count == 0 || output.size() + count > 8 * 1024 * 1024) return null
                output.write(buffer, 0, count)
            }
            output.toByteArray()
        }
    }

    @Suppress("DEPRECATION")
    private fun rememberExternalLaunch(source: Intent?) {
        if (source == null || source.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        if (source.action != Intent.ACTION_VIEW && source.action != Intent.ACTION_SEND) return
        if (externalQueue.size >= 16) return
        val payload = try {
            val uri = if (source.action == Intent.ACTION_SEND) {
                source.getParcelableExtra<android.net.Uri>(Intent.EXTRA_STREAM)
            } else source.data
            when {
                source.action == Intent.ACTION_VIEW && uri?.scheme == "anki" ->
                    uri.toString().takeIf { it.length <= MAX_EXTERNAL_LENGTH }?.let { mapOf("url" to it) }
                uri?.scheme == "content" && !uri.authority.isNullOrBlank() &&
                    source.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0 &&
                    checkUriPermission(uri, android.os.Process.myPid(), android.os.Process.myUid(),
                        Intent.FLAG_GRANT_READ_URI_PERMISSION) == android.content.pm.PackageManager.PERMISSION_GRANTED -> {
                    val name = source.type?.let { documentName(it) ?: return }
                    PendingDocument(uri, name)
                }
                uri == null && source.action == Intent.ACTION_SEND && source.type == "text/plain" ->
                    source.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
                        ?.takeIf { it.length <= MAX_EXTERNAL_LENGTH }?.let { mapOf("text" to it) }
                else -> null
            }
        } catch (_: RuntimeException) { null }
        externalQueue.addLast(Launch(payload ?: return))
        externalLaunchChannel?.invokeMethod("available", null)
    }

    companion object {
        private const val CHANNEL = "net.anki/shortcuts"
        private const val REMINDER_CHANNEL = "net.anki/review_reminders_background"
        private const val WIDGET_CHANNEL = "net.anki/android_widgets"
        private const val STATISTICS_PRINT_CHANNEL = "net.anki/statistics_print"
        private const val EXTERNAL_LAUNCH_CHANNEL = "net.anki/external_launch"
        private const val COLLECTION_CAPACITY_CHANNEL = "net.anki/collection_capacity"
        private val PROFILE_KEY_PATTERN = Regex("[A-Za-z0-9_-]+")
        private val readSlots = java.util.concurrent.Semaphore(2)
        private const val MAX_EXTERNAL_LENGTH = 8192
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
