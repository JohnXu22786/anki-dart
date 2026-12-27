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
import android.os.Bundle
import android.util.Log
import android.widget.Toast
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.annotation.VisibleForTesting
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.Calendar
import java.util.UUID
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

    // In-process instrumentation only: never an Intent, MethodChannel,
    // preference or exported runtime switch. Exact UUID receipts are
    // registered only by the real production post/admission path.
    private data class SnoozeFixture(
        val profile: String,
        val context: Context,
        val clock: () -> Long,
        val evaluate: (Map<String, Any>, (String?) -> Unit) -> Unit,
        val actionOutcome: (SnoozeRequestResult) -> Unit,
        val fireOutcome: (SnoozeAdmission) -> Unit,
        val failDismissal: (String) -> Boolean,
        val actions: MutableSet<String> = mutableSetOf(),
        val fires: MutableSet<String> = mutableSetOf(),
    )
    private var snoozeFixture: SnoozeFixture? = null

    @VisibleForTesting
    internal fun installSnoozeFixture(
        context: Context, profile: String, clock: () -> Long,
        evaluate: (Map<String, Any>, (String?) -> Unit) -> Unit,
        actionOutcome: (SnoozeRequestResult) -> Unit,
        fireOutcome: (SnoozeAdmission) -> Unit,
        failDismissal: (String) -> Boolean = { false },
    ): AutoCloseable = synchronized(stateLock) {
        require((context.applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0)
        require(profile.startsWith("snooze-fixture-") && ReminderActiveProfile.read(context) == profile)
        UUID.fromString(profile.removePrefix("snooze-fixture-"))
        check(snoozeFixture == null)
        val fixture = SnoozeFixture(profile, context, clock, evaluate, actionOutcome, fireOutcome, failDismissal)
        snoozeFixture = fixture
        AutoCloseable { synchronized(stateLock) { if (snoozeFixture === fixture) snoozeFixture = null } }
    }

    internal fun snoozeReceiverContext(context: Context, intent: Intent): Context = synchronized(stateLock) {
        val fixture = snoozeFixture ?: return context
        if (intent.getStringExtra(EXTRA_PROFILE) != fixture.profile) return context
        val allowed = when (intent.action) {
            ACTION_SNOOZE -> intent.getStringExtra(EXTRA_VISIBLE_TOKEN)?.let { it in fixture.actions } == true
            AndroidSnoozeAlarmPort.ACTION_SNOOZE_FIRE -> intent.getStringExtra("snoozeToken")?.let { it in fixture.fires } == true
            else -> false
        }
        if (allowed) fixture.context else context
    }

    internal fun reportFixtureAction(context: Context, intent: Intent, outcome: SnoozeRequestResult) {
        val callback = synchronized(stateLock) {
            val fixture = snoozeFixture ?: return
            val token = intent.getStringExtra(EXTRA_VISIBLE_TOKEN) ?: return
            if (context !== fixture.context || intent.getStringExtra(EXTRA_PROFILE) != fixture.profile ||
                token !in fixture.actions) return
            fixture.actionOutcome
        }
        callback(outcome)
    }

    internal fun dispatchFixtureSnooze(context: Context, data: Map<String, Any>, finish: (String?) -> Unit): Boolean {
        val callback = synchronized(stateLock) {
            val fixture = snoozeFixture ?: return false
            val token = data["snoozeToken"] as? String ?: return false
            if (context !== fixture.context || data["profileId"] != fixture.profile ||
                token !in fixture.fires
            ) return false
            fixture.evaluate
        }
        callback(data, finish)
        return true
    }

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

    private fun storedGeneration(context: Context, profileId: String, reminderId: Int): Int? =
        runCatching {
            val raw = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .getString(key(profileId, reminderId), null) ?: return@runCatching null
            JSONObject(raw).opt(EXTRA_GENERATION) as? Int
        }.getOrNull()

    private fun snoozes(context: Context) = ReviewReminderSnoozeState(
        context.getSharedPreferences("anki_review_reminder_snooze_v1", Context.MODE_PRIVATE),
        AndroidSnoozeAlarmPort(context),
        { ReminderActiveProfile.read(context) },
        { profile, reminder -> storedGeneration(context, profile, reminder) },
        snoozeFixture?.takeIf { it.context === context }?.clock ?: System::currentTimeMillis,
    )

    /** A Flutter-configured alarm changes generation; daily fallback and retry
     * use schedule() unchanged. Only an unchanged startup/zone reconciliation
     * may migrate an existing armed snooze after the new daily alarm exists.
     */
    fun scheduleConfigured(
        context: Context, profileId: String, reminderId: Int, generation: Int,
        atMillis: Long, hour: Int, minute: Int, previousGeneration: Int?,
        ruleWire: String?, reconcile: Boolean, supportDirectory: String?,
    ) = synchronized(stateLock) {
        val oldGeneration = storedGeneration(context, profileId, reminderId)
        val state = snoozes(context)
        try {
            schedule(context, profileId, reminderId, generation, atMillis, hour = hour, minute = minute)
        } catch (error: Throwable) {
            // The daily record may already have advanced. Never let an
            // unverifiable previous snooze survive this failed registration.
            runCatching { state.cancel(profileId, reminderId) }
            throw error
        }
        val rule = ruleWire?.let { ReminderRuleSnapshot.parse(profileId, reminderId, it) }
        if (rule == null) {
            state.cancel(profileId, reminderId)
        } else if (supportDirectory != null &&
            !ReminderActiveProfile.matchesSupportPath(context, supportDirectory)
        ) {
            state.cancel(profileId, reminderId)
            throw IllegalStateException("Reminder profile directory does not match")
        } else {
            state.configured(
                rule, oldGeneration, previousGeneration, generation, reconcile,
                profilePathProven = supportDirectory != null,
            )
        }
    }

    fun cancel(context: Context, profileId: String, reminderId: Int) = synchronized(stateLock) {
        // A snooze persistence failure must not prevent ordinary cancellation.
        val snoozeCancellation = runCatching {
            invalidateSnoozeAuthority(context, profileId, reminderId)
        }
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
        snoozeCancellation.getOrThrow()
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
        // Independent namespace; this never replaces a daily alarm.
        synchronized(stateLock) {
            runCatching { snoozes(context).restore() }
                .onFailure { Log.w("ReviewReminderAlarm", "Could not restore snoozed reminder", it) }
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
        if (!notificationsAllowed(context)) return false
        val rule = (request["snoozeRule"] as? String)?.let {
            ReminderRuleSnapshot.parse(profileId, reminderId, it)
        }
        if (!postNotification(context, request, profileId, reminderId, generation, null, rule)) return false
        deliveredInProcess.add("$deliveryIdentity:$occurrenceAtMillis")
        // Posting happens first. If durable bookkeeping fails, a retry remains
        // safe because this notification uses a stable ID and onlyAlertOnce.
        current.edit().putString(deliveredKey, occurrenceIdentity).commit()
        true
    }

    private fun notificationsAllowed(context: Context): Boolean =
        NotificationManagerCompat.from(context).areNotificationsEnabled() &&
            (Build.VERSION.SDK_INT < 33 ||
                context.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
                    android.content.pm.PackageManager.PERMISSION_GRANTED)

    private const val EXTRA_VISIBLE_TOKEN = "ankiSnoozeVisibleToken"
    private const val EXTRA_SNOOZE_POST_TOKEN = "ankiSnoozePostToken"
    private const val EXTRA_VISIBLE_TAG = "ankiSnoozeVisibleTag"
    private const val EXTRA_VISIBLE_ID = "ankiSnoozeVisibleId"
    private const val EXTRA_SNOOZE_MINUTES = "ankiSnoozeMinutes"
    private const val ACTION_SNOOZE = "net.anki.anki_app.REVIEW_REMINDER_SNOOZE_ACTION"

    private fun actionIntent(context: Context, profileId: String, reminderId: Int,
                             visible: SnoozeVisible, minutes: Int) =
        Intent(context, ReviewReminderSnoozeActionReceiver::class.java).apply {
            action = ACTION_SNOOZE
            data = Uri.Builder().scheme("anki-reminder-snooze").authority("action")
                .appendPath(profileId).appendPath(reminderId.toString()).appendPath(visible.token)
                .appendPath(visible.generation.toString()).appendPath(minutes.toString()).build()
            putExtra(EXTRA_PROFILE, profileId)
            putExtra(EXTRA_REMINDER, reminderId)
            putExtra(EXTRA_GENERATION, visible.generation)
            putExtra(EXTRA_VISIBLE_TOKEN, visible.token)
            putExtra(EXTRA_VISIBLE_TAG, visible.notificationTag)
            putExtra(EXTRA_VISIBLE_ID, visible.notificationId)
            putExtra(EXTRA_SNOOZE_MINUTES, minutes)
        }

    private fun activeVisible(context: Context, profileId: String, reminderId: Int,
                              receipt: SnoozeVisible): Boolean {
        if (Build.VERSION.SDK_INT < 23) return false
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.activeNotifications.any { entry ->
            val extras = entry.notification.extras
            entry.id == receipt.notificationId && entry.tag == receipt.notificationTag &&
                extras.getString(EXTRA_PROFILE) == profileId &&
                extras.getInt(EXTRA_REMINDER, -1) == reminderId &&
                extras.getInt(EXTRA_GENERATION, -1) == receipt.generation &&
                extras.getString(EXTRA_VISIBLE_TOKEN) == receipt.token
        }
    }

    private fun dismissVisible(context: Context, profileId: String, reminderId: Int,
                               receipt: SnoozeVisible) {
        if (activeVisible(context, profileId, reminderId, receipt)) {
            val fixture = snoozeFixture?.takeIf { it.context === context && it.profile == profileId && receipt.token in it.actions }
            if (fixture?.failDismissal?.invoke(receipt.token) == true) {
                throw IllegalStateException("Fixture source dismissal failed")
            }
            NotificationManagerCompat.from(context).cancel(receipt.notificationTag, receipt.notificationId)
        }
    }

    /** Remove only native snooze authority, never the daily schedule,
     * ordinary markers or untagged notification. No new old-generation
     * action can be minted after the durable rule is removed.
     */
    private fun invalidateSnoozeAuthority(context: Context, profileId: String, reminderId: Int) {
        snoozes(context).cancel(profileId, reminderId)
        if (Build.VERSION.SDK_INT < 23) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        // A prior source dismissal may have failed after its receipt was
        // consumed. Enumerate the actual OS entries rather than trusting
        // the latest receipt. No concurrent new receipt can post under this
        // same stateLock, and only exact own tagged entries are removed.
        for (entry in manager.activeNotifications) {
            val raw = entry.tag ?: continue
            val uri = Uri.parse(raw)
            val parts = uri.pathSegments
            if (uri.scheme != "anki-reminder-snooze" || uri.authority != "visible" ||
                parts.size != 3 || parts[0] != profileId || parts[1] != reminderId.toString()
            ) continue
            val token = parts[2]
            if (runCatching { UUID.fromString(token).toString() }.getOrNull() != token) continue
            val exactTag = Uri.Builder().scheme("anki-reminder-snooze").authority("visible")
                .appendPath(profileId).appendPath(reminderId.toString()).appendPath(token).build().toString()
            val extras = entry.notification.extras
            if (raw == exactTag && entry.id == notificationId(profileId, reminderId) &&
                extras.getString(EXTRA_PROFILE) == profileId &&
                extras.getInt(EXTRA_REMINDER, -1) == reminderId &&
                extras.getInt(EXTRA_GENERATION, -1) >= 0 &&
                extras.getString(EXTRA_SNOOZE_POST_TOKEN) == token
            ) {
                manager.cancel(raw, entry.id)
            }
        }
    }

    fun invalidateSnooze(context: Context, request: Map<*, *>): Boolean = synchronized(stateLock) {
        val profile = (request["profileId"] as? String)?.takeIf { it.isNotEmpty() } ?: return false
        val reminder = exactInt(request["reminderId"])?.takeIf { it >= 0 } ?: return false
        invalidateSnoozeAuthority(context, profile, reminder)
        true
    }

    /** Called only under stateLock, with the existing daily payload or a
     * separately consumed snooze. Failing advisory setup does not suppress
     * the existing regular notification.
     */
    private fun postNotification(context: Context, request: Map<*, *>, profileId: String,
                                 reminderId: Int, generation: Int, tag: String?,
                                 actualRule: ReminderRuleSnapshot?): Boolean {
        val title = request["title"] as? String ?: return false
        val body = request["body"] as? String ?: return false
        val channelName = request["channelName"] as? String ?: return false
        val channelDescription = request["channelDescription"] as? String ?: return false
        val payload = request["payload"] as? String ?: return false
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, channelName, NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = channelDescription
                },
            )
        }
        val id = notificationId(profileId, reminderId)
        val tapIntent = Intent(context, MainActivity::class.java).apply {
            action = "net.anki.anki_app.REVIEW_REMINDER_TAP"
            data = Uri.parse("anki-reminder-tap:///${Uri.encode(profileId)}/$reminderId")
            putExtra(EXTRA_TAP_PAYLOAD, payload)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val tapPendingIntent = PendingIntent.getActivity(
            context, id, tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(tapPendingIntent)
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
        if (tag != null) {
            // Provenance belongs to the actual post, independently of
            // whether a subsequent user-action receipt could be created.
            builder.addExtras(Bundle().apply {
                putString(EXTRA_PROFILE, profileId)
                putInt(EXTRA_REMINDER, reminderId)
                putInt(EXTRA_GENERATION, generation)
                putString(EXTRA_SNOOZE_POST_TOKEN, Uri.parse(tag).lastPathSegment)
            })
        }
        var previousTagged: SnoozeVisible? = null
        if (Build.VERSION.SDK_INT >= 23 && actualRule != null) {
            runCatching {
                val state = snoozes(context)
                val previous = state.visible(profileId, reminderId)
                val visible = SnoozeVisible(UUID.randomUUID().toString(), generation, tag, id)
                if (state.recordVisible(profileId, reminderId, visible, actualRule)) {
                    val actions = listOf(
                        5 to R.string.review_reminder_snooze_five_minutes,
                        60 to R.string.review_reminder_snooze_one_hour,
                    ).map { (minutes, label) ->
                        val pending = PendingIntent.getBroadcast(
                            context, 0, actionIntent(context, profileId, reminderId, visible, minutes),
                            PendingIntent.FLAG_IMMUTABLE,
                        )
                        NotificationCompat.Action.Builder(
                            0, context.getString(label), pending,
                        ).build()
                    }
                    builder.addExtras(Bundle().apply {
                        putString(EXTRA_PROFILE, profileId)
                        putInt(EXTRA_REMINDER, reminderId)
                        putInt(EXTRA_GENERATION, generation)
                        putString(EXTRA_VISIBLE_TOKEN, visible.token)
                    })
                    actions.forEach { builder.addAction(it) }
                    snoozeFixture?.takeIf { it.context === context && it.profile == profileId }
                        ?.actions?.add(visible.token)
                    previousTagged = previous?.takeIf { it.notificationTag != null }
                }
            }.onFailure { Log.w("ReviewReminderAlarm", "Snooze actions unavailable", it) }
        }
        val notification = builder.build()
        if (tag == null) {
            NotificationManagerCompat.from(context).notify(id, notification)
        } else {
            NotificationManagerCompat.from(context).notify(tag, id, notification)
        }
        // Do not cancel a newer ordinary daily notification. Only an exact
        // prior snoozed tag whose receipt is still physically visible may go.
        previousTagged?.let {
            runCatching { dismissVisible(context, profileId, reminderId, it) }
                .onFailure { Log.w("ReviewReminderAlarm", "Could not dismiss older snoozed notification", it) }
        }
        return true
    }

    fun requestSnooze(context: Context, intent: Intent): SnoozeRequestResult = synchronized(stateLock) {
        if (intent.action != ACTION_SNOOZE) return SnoozeRequestResult.STALE
        val profile = intent.getStringExtra(EXTRA_PROFILE) ?: return SnoozeRequestResult.STALE
        val reminder = intent.getIntExtra(EXTRA_REMINDER, -1)
        val generation = intent.getIntExtra(EXTRA_GENERATION, -1)
        val token = intent.getStringExtra(EXTRA_VISIBLE_TOKEN) ?: return SnoozeRequestResult.STALE
        val minutes = intent.getIntExtra(EXTRA_SNOOZE_MINUTES, -1)
        if (minutes != 5 && minutes != 60) return SnoozeRequestResult.INVALID_DELAY
        val receipt = SnoozeVisible(token, generation, intent.getStringExtra(EXTRA_VISIBLE_TAG),
            intent.getIntExtra(EXTRA_VISIBLE_ID, -1))
        if (intent.data != actionIntent(context, profile, reminder, receipt, minutes).data ||
            !activeVisible(context, profile, reminder, receipt)
        ) return SnoozeRequestResult.STALE
        if (!notificationsAllowed(context)) throw SecurityException("Reminder notification permission unavailable")
        val state = snoozes(context)
        val outcome = state.request(profile, reminder, receipt, minutes)
        if (outcome == SnoozeRequestResult.SCHEDULED) {
            val fixture = snoozeFixture?.takeIf { it.context === context && it.profile == profile }
            if (fixture != null) state.pending(profile, reminder)?.let { fixture.fires.add(it.token) }
            runCatching { dismissVisible(context, profile, reminder, receipt) }
                .onFailure {
                    Log.w("ReviewReminderAlarm", "Snooze registered but source dismissal failed", it)
                    Toast.makeText(context, R.string.review_reminder_snooze_dismiss_failed, Toast.LENGTH_LONG).show()
                }
        }
        outcome
    }

    data class SnoozeFire(val profile: String, val reminder: Int, val pending: SnoozePending) {
        fun data(): Map<String, Any> = mapOf(
            "profileId" to profile, "reminderId" to reminder,
            "generation" to pending.generation,
            "occurrenceAtMillis" to pending.originalDue,
            "snoozeToken" to pending.token,
            "snoozeAttempt" to pending.attempt,
            "snoozeDueAtMillis" to pending.due,
            "snoozeOriginalDueAtMillis" to pending.originalDue,
        )
    }

    private fun exactLong(value: Any?): Long? = when (value) {
        is Int -> value.toLong()
        is Long -> value
        else -> null
    }

    private fun exactInt(value: Any?): Int? = exactLong(value)
        ?.takeIf { it in Int.MIN_VALUE.toLong()..Int.MAX_VALUE.toLong() }?.toInt()

    private fun fireFrom(request: Map<*, *>): SnoozeFire? {
        val profile = request["profileId"] as? String ?: return null
        val reminder = exactInt(request["reminderId"]) ?: return null
        val generation = exactInt(request["generation"]) ?: return null
        val token = request["snoozeToken"] as? String ?: return null
        val attempt = exactInt(request["snoozeAttempt"]) ?: return null
        val due = exactLong(request["snoozeDueAtMillis"]) ?: return null
        val original = exactLong(request["snoozeOriginalDueAtMillis"]) ?: return null
        if (profile.isEmpty() || reminder < 0 || generation < 0 || attempt !in 0..3 ||
            original <= 0 || due < original || exactLong(request["occurrenceAtMillis"]) != original
        ) return null
        return SnoozeFire(profile, reminder, SnoozePending(token, generation, due, attempt, true, original))
    }

    fun snoozeFire(context: Context, intent: Intent): SnoozeFire? {
        if (intent.action != AndroidSnoozeAlarmPort.ACTION_SNOOZE_FIRE) return null
        val fire = fireFrom(mapOf(
            "profileId" to intent.getStringExtra(EXTRA_PROFILE),
            "reminderId" to intent.getIntExtra(EXTRA_REMINDER, -1),
            "generation" to intent.getIntExtra(EXTRA_GENERATION, -1),
            "snoozeToken" to intent.getStringExtra("snoozeToken"),
            "snoozeAttempt" to intent.getIntExtra("snoozeAttempt", -1),
            "snoozeDueAtMillis" to intent.getLongExtra("snoozeDueAtMillis", 0L),
            "snoozeOriginalDueAtMillis" to intent.getLongExtra("snoozeOriginalDueAtMillis", 0L),
            "occurrenceAtMillis" to intent.getLongExtra("snoozeOriginalDueAtMillis", 0L),
        )) ?: return null
        return fire.takeIf {
            intent.data == AndroidSnoozeAlarmPort.fireIntent(context, fire.profile, fire.reminder, fire.pending).data
        }
    }

    fun admitSnoozeFire(context: Context, fire: SnoozeFire): SnoozeAdmission = synchronized(stateLock) {
        val outcome = snoozes(context).fireAdmission(fire.profile, fire.reminder, fire.pending)
        snoozeFixture?.takeIf { it.context === context && it.profile == fire.profile &&
            fire.pending.token in it.fires }?.fireOutcome?.invoke(outcome)
        outcome
    }

    fun finishSnooze(context: Context, fire: SnoozeFire, outcome: String?) = synchronized(stateLock) {
        val state = snoozes(context)
        when (outcome) {
            "delivered", "notDue" -> Unit
            "skipped", "stale" -> state.settle(fire.profile, fire.reminder, fire.pending)
            else -> state.retryEvaluation(fire.profile, fire.reminder, fire.pending)
        }
    }

    fun validateSnooze(context: Context, request: Map<*, *>): String = synchronized(stateLock) {
        val fire = fireFrom(request) ?: return SnoozeAdmission.STALE.name
        val dartGeneration = exactInt(request["currentGeneration"])?.takeIf { it >= 0 } ?: return SnoozeAdmission.STALE.name
        val rule = (request["snoozeRule"] as? String)?.let {
            ReminderRuleSnapshot.parse(fire.profile, fire.reminder, it)
        } ?: return SnoozeAdmission.STALE.name
        snoozes(context).admission(fire.profile, fire.reminder, fire.pending, dartGeneration, rule).name
    }

    fun deliverSnoozed(context: Context, request: Map<*, *>): String = synchronized(stateLock) {
        val fire = fireFrom(request) ?: return SnoozeAdmission.STALE.name
        val dartGeneration = exactInt(request["currentGeneration"])?.takeIf { it >= 0 } ?: return SnoozeAdmission.STALE.name
        val rule = (request["snoozeRule"] as? String)?.let {
            ReminderRuleSnapshot.parse(fire.profile, fire.reminder, it)
        } ?: return SnoozeAdmission.STALE.name
        val state = snoozes(context)
        val admission = state.admission(fire.profile, fire.reminder, fire.pending, dartGeneration, rule)
        if (admission != SnoozeAdmission.CURRENT) return admission.name
        if (!notificationsAllowed(context)) return "SKIPPED"
        if (request["title"] !is String || request["body"] !is String ||
            request["channelName"] !is String || request["channelDescription"] !is String || request["payload"] !is String
        ) return SnoozeAdmission.STALE.name
        // A terminal claim precedes the OS post. A crash can lose this post,
        // but cannot replay the already consumed one-shot.
        val decision = state.claimAdmission(
            fire.profile, fire.reminder, fire.pending, dartGeneration, rule,
        )
        if (decision != SnoozeAdmission.CURRENT) return decision.name
        val tag = Uri.Builder().scheme("anki-reminder-snooze").authority("visible")
            .appendPath(fire.profile).appendPath(fire.reminder.toString())
            .appendPath(fire.pending.token).build().toString()
        return if (postNotification(context, request, fire.profile, fire.reminder,
                fire.pending.generation, tag, rule)) "DELIVERED" else "SKIPPED"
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
        if (intent.action == AndroidSnoozeAlarmPort.ACTION_SNOOZE_FIRE) {
            receiveSnooze(ReviewReminderAlarms.snoozeReceiverContext(context, intent), intent)
            return
        }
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

        dispatchEvaluation(context, data, ::finish) { engine = it }
    }

    private fun receiveSnooze(context: Context, intent: Intent) {
        val fire = ReviewReminderAlarms.snoozeFire(context, intent) ?: return
        val admission = try {
            ReviewReminderAlarms.admitSnoozeFire(context, fire)
        } catch (error: Throwable) {
            Log.w("ReviewReminderAlarm", "Could not admit snoozed reminder", error)
            return
        }
        if (admission != SnoozeAdmission.CURRENT) {
            try {
                when (admission) {
                    SnoozeAdmission.NOT_DUE -> Unit
                    SnoozeAdmission.STALE -> ReviewReminderAlarms.finishSnooze(context, fire, "stale")
                    else -> ReviewReminderAlarms.finishSnooze(context, fire, "retry")
                }
            } catch (error: Throwable) {
                Log.w("ReviewReminderAlarm", "Could not settle snoozed reminder admission", error)
            }
            return
        }
        val requestKey = intent.data?.toString() ?: return
        synchronized(activeRequests) {
            if (!activeRequests.add(requestKey)) return
        }
        val pendingResult = goAsync()
        val wakeLock = (context.getSystemService(Context.POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Anki:SnoozedReviewReminder")
        val completed = AtomicBoolean(false)
        val handler = Handler(Looper.getMainLooper())
        var engine: FlutterEngine? = null
        var timeout: Runnable? = null

        fun finish(outcome: String?) {
            if (!completed.compareAndSet(false, true)) return
            timeout?.let { handler.removeCallbacks(it) }
            try {
                // This path never invokes the ordinary daily retry/cancel/
                // next-day handlers, including on timeout or unavailable Core.
                ReviewReminderAlarms.finishSnooze(context, fire, outcome)
            } catch (error: Throwable) {
                Log.e("ReviewReminderAlarm", "Could not settle snoozed reminder", error)
            } finally {
                engine?.destroy()
                if (wakeLock.isHeld) wakeLock.release()
                synchronized(activeRequests) { activeRequests.remove(requestKey) }
                pendingResult.finish()
            }
        }
        try {
            wakeLock.acquire(CALLBACK_TIMEOUT_MS + 5_000L)
            val deadline = Runnable { finish("retry") }
            timeout = deadline
            handler.postDelayed(deadline, CALLBACK_TIMEOUT_MS)
            if (!ReviewReminderAlarms.dispatchFixtureSnooze(context, fire.data(), ::finish)) {
                dispatchEvaluation(context, fire.data(), ::finish) { engine = it }
            }
        } catch (error: Throwable) {
            Log.e("ReviewReminderAlarm", "Could not start snoozed reminder evaluator", error)
            finish("retry")
        }
    }

    private fun dispatchEvaluation(
        context: Context,
        data: Map<String, Any>,
        finish: (String?) -> Unit,
        attachEngine: (FlutterEngine) -> Unit,
    ) {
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
            val engine = FlutterEngine(context.applicationContext)
            attachEngine(engine)
            io.flutter.plugins.GeneratedPluginRegistrant.registerWith(engine)
            val channel = MethodChannel(
                engine.dartExecutor.binaryMessenger,
                "net.anki/review_reminders_background",
            )
            channel.setMethodCallHandler { call, result ->
                val request = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                when (call.method) {
                    "deliver" -> try {
                        result.success(ReviewReminderAlarms.deliver(context.applicationContext, request))
                    } catch (error: Throwable) {
                        result.error("reminder_delivery_failed", error.message, null)
                    }
                    "invalidateSnooze" -> try {
                        result.success(ReviewReminderAlarms.invalidateSnooze(context.applicationContext, request))
                    } catch (error: Throwable) {
                        result.error("reminder_snooze_invalidation_failed", error.message, null)
                    }
                    "validateSnooze" -> try {
                        result.success(ReviewReminderAlarms.validateSnooze(context.applicationContext, request))
                    } catch (error: Throwable) {
                        result.error("reminder_snooze_validation_failed", error.message, null)
                    }
                    "deliverSnoozed" -> try {
                        result.success(ReviewReminderAlarms.deliverSnoozed(context.applicationContext, request))
                    } catch (error: Throwable) {
                        result.error("reminder_snooze_delivery_failed", error.message, null)
                    }
                    "ready" -> {
                        channel.invokeMethod("evaluate", data, object : MethodChannel.Result {
                            override fun success(resultValue: Any?) = finish(resultValue as? String)
                            override fun error(code: String, message: String?, details: Any?) = finish("retry")
                            override fun notImplemented() = finish("retry")
                        })
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
            val entrypoint = DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "package:anki_app/review_reminder_background.dart",
                "reviewReminderBackgroundMain",
            )
            engine.dartExecutor.executeDartEntrypoint(entrypoint)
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

/** Only immutable explicit actions created by the app's live notification
 * may attempt a snooze. The state lock verifies the actual active receipt.
 */
class ReviewReminderSnoozeActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val scopedContext = ReviewReminderAlarms.snoozeReceiverContext(context, intent)
        val outcome = try {
            ReviewReminderAlarms.requestSnooze(scopedContext, intent)
        } catch (error: Throwable) {
            Log.w("ReviewReminderAlarm", "Snooze scheduling failed", error)
            Toast.makeText(context, R.string.review_reminder_snooze_failed, Toast.LENGTH_LONG).show()
            return
        }
        ReviewReminderAlarms.reportFixtureAction(scopedContext, intent, outcome)
        if (outcome == SnoozeRequestResult.ALREADY_PENDING) {
            Toast.makeText(context, R.string.review_reminder_snooze_already_pending, Toast.LENGTH_LONG).show()
        }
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
