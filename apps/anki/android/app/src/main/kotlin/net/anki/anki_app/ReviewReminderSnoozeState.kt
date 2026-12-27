/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
package net.anki.anki_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.database.sqlite.SQLiteDatabase
import android.net.Uri
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.UUID

/** The Dart profile repository's actual Android application-support database.
 * Read only: no creation, migration, legacy preference fallback, or repair.
 */
internal object ReminderActiveProfile {
    fun file(context: Context) = File(context.filesDir, "profiles.sqlite3")

    fun matchesSupportPath(context: Context, support: String): Boolean = runCatching {
        File(support, "profiles.sqlite3").canonicalFile == file(context).canonicalFile
    }.getOrDefault(false)

    fun read(context: Context): String? = runCatching {
        val location = file(context)
        if (!location.isFile) return@runCatching null
        SQLiteDatabase.openDatabase(
            location.path, null, SQLiteDatabase.OPEN_READONLY or SQLiteDatabase.NO_LOCALIZED_COLLATORS,
        ).use { database ->
            database.rawQuery("PRAGMA busy_timeout=0", null).use { it.moveToFirst() }
            database.rawQuery("SELECT id, data FROM profiles", null).use { cursor ->
                if (!cursor.moveToFirst() || cursor.getType(0) != android.database.Cursor.FIELD_TYPE_INTEGER ||
                    cursor.getLong(0) != 1L || cursor.getType(1) != android.database.Cursor.FIELD_TYPE_STRING
                ) return@runCatching null
                val state = JSONObject(cursor.getString(1))
                if (cursor.moveToNext() || state.opt("version") != 1 ||
                    state.opt("onboardingComplete") !is Boolean
                ) return@runCatching null
                val active = state.opt("activeProfileId") as? String ?: return@runCatching null
                if (active.isEmpty()) return@runCatching null
                val profiles = state.opt("profiles") as? JSONArray ?: return@runCatching null
                val ids = mutableSetOf<String>()
                for (index in 0 until profiles.length()) {
                    val item = profiles.optJSONObject(index) ?: return@runCatching null
                    val id = item.opt("id") as? String ?: return@runCatching null
                    if (id.isEmpty() || item.opt("name") !is String || !ids.add(id)) return@runCatching null
                }
                active.takeIf { ids.contains(it) }
            }
        }
    }.getOrNull()
}

// Exact versioned wire snapshot, not a lossy numeric hash.
internal data class ReminderRuleSnapshot(
    val profile: String,
    val reminder: Int,
    val wire: String,
) {
    companion object {
        fun parse(profile: String, reminder: Int, wire: String): ReminderRuleSnapshot? = runCatching {
            val a = JSONArray(wire)
            if (a.length() != 11 || a.opt(0) != 1 || a.opt(1) != profile ||
                a.opt(2) != reminder || profile.isEmpty() || reminder < 0 ||
                (a.opt(3) != "global" && a.opt(3) != "deck") ||
                (a.opt(3) == "global" && !a.isNull(4)) ||
                (a.opt(3) == "deck" && (a.opt(4) as? String)?.toLongOrNull() == null) ||
                (a.opt(5) as? Int ?: -1) !in 0..23 || (a.opt(6) as? Int ?: -1) !in 0..59 ||
                (a.opt(7) as? Int ?: -1) < 0 || a.opt(8) != true ||
                (a.opt(9) as? String)?.toLongOrNull() == null || a.opt(10) !is Boolean
            ) return@runCatching null
            ReminderRuleSnapshot(profile, reminder, wire)
        }.getOrNull()
    }
}

internal data class SnoozePending(
    val token: String,
    val generation: Int,
    val due: Long,
    val attempt: Int,
    val armed: Boolean = true,
    val originalDue: Long = due,
)

internal data class SnoozeVisible(
    val token: String,
    val generation: Int,
    val notificationTag: String?,
    val notificationId: Int,
)

internal enum class SnoozeAdmission { CURRENT, RECONCILE_RETRY, PROFILE_UNAVAILABLE, NOT_DUE, STALE }
internal enum class SnoozeRequestResult { SCHEDULED, ALREADY_PENDING, STALE, INVALID_DELAY }

internal interface SnoozeAlarmPort {
    fun arm(profile: String, reminder: Int, pending: SnoozePending)
    fun cancel(profile: String, reminder: Int, pending: SnoozePending)
}

internal class AndroidSnoozeAlarmPort(private val context: Context) : SnoozeAlarmPort {
    private val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    override fun arm(profile: String, reminder: Int, pending: SnoozePending) {
        if (Build.VERSION.SDK_INT >= 31 && !manager.canScheduleExactAlarms()) {
            throw SecurityException("Exact reminder alarms unavailable")
        }
        val intent = pendingIntent(profile, reminder, pending,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            ?: throw IllegalStateException("Could not create reminder snooze alarm")
        try {
            manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, pending.due, intent)
        } catch (error: Throwable) {
            manager.cancel(intent)
            intent.cancel()
            throw error
        }
    }

    override fun cancel(profile: String, reminder: Int, pending: SnoozePending) {
        val intent = pendingIntent(profile, reminder, pending,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE) ?: return
        manager.cancel(intent)
        intent.cancel()
    }

    fun pendingIntent(profile: String, reminder: Int, pending: SnoozePending, flags: Int): PendingIntent? =
        PendingIntent.getBroadcast(context, 0, fireIntent(context, profile, reminder, pending), flags)

    companion object {
        fun fireIntent(context: Context, profile: String, reminder: Int, pending: SnoozePending) =
            Intent(context, ReviewReminderAlarmReceiver::class.java).apply {
                action = ACTION_SNOOZE_FIRE
                data = Uri.Builder().scheme("anki-reminder-snooze").authority("fire")
                    .appendPath(profile).appendPath(reminder.toString()).appendPath(pending.token)
                    .appendPath(pending.generation.toString()).appendPath(pending.attempt.toString()).build()
                putExtra("profileId", profile)
                putExtra("reminderId", reminder)
                putExtra("generation", pending.generation)
                putExtra("snoozeToken", pending.token)
                putExtra("snoozeAttempt", pending.attempt)
                putExtra("snoozeDueAtMillis", pending.due)
                putExtra("snoozeOriginalDueAtMillis", pending.originalDue)
            }
        const val ACTION_SNOOZE_FIRE = "net.anki.anki_app.REVIEW_REMINDER_SNOOZE_FIRE"
    }
}

/** Private native state. Every method is called under ReviewReminderAlarms'
 * stateLock, including boot, receipt publication and eventual snooze fire.
 * No daily marker or daily PendingIntent is touched here.
 */
internal class ReviewReminderSnoozeState(
    private val prefs: SharedPreferences,
    private val alarms: SnoozeAlarmPort,
    private val activeProfile: () -> String?,
    private val dailyGeneration: (String, Int) -> Int?,
    private val now: () -> Long = System::currentTimeMillis,
) {
    private data class Rule(
        val snapshot: ReminderRuleSnapshot,
        val generation: Int,
        val pending: SnoozePending?,
        val visible: SnoozeVisible?,
        // An exact unchanged generation advance observed while the real
        // profile DB was unavailable. This is NOT an admission receipt.
        val suspendedNativeGeneration: Int? = null,
    )

    private fun key(profile: String, reminder: Int) =
        Uri.Builder().scheme("anki-reminder-snooze").authority("rule")
            .appendPath(profile).appendPath(reminder.toString()).build().toString()

    private fun read(profile: String, reminder: Int): Rule? = runCatching {
        val raw = prefs.getString(key(profile, reminder), null) ?: return@runCatching null
        val json = JSONObject(raw)
        if (json.opt("version") != 1) return@runCatching null
        val wire = json.opt("rule") as? String ?: return@runCatching null
        val snapshot = ReminderRuleSnapshot.parse(profile, reminder, wire) ?: return@runCatching null
        val generation = json.opt("generation") as? Int ?: return@runCatching null
        val pending = if (json.has("pending")) {
            val value = json.optJSONObject("pending") ?: return@runCatching null
            SnoozePending(
                value.opt("token") as? String ?: return@runCatching null,
                value.opt("generation") as? Int ?: return@runCatching null,
                value.opt("due") as? Long ?: return@runCatching null,
                value.opt("attempt") as? Int ?: return@runCatching null,
                value.opt("armed") as? Boolean ?: return@runCatching null,
                value.opt("originalDue") as? Long ?: return@runCatching null,
            )
        } else null
        val visible = if (json.has("visible")) {
            val value = json.optJSONObject("visible") ?: return@runCatching null
            if (!value.has("tag")) return@runCatching null
            SnoozeVisible(
                value.opt("token") as? String ?: return@runCatching null,
                value.opt("generation") as? Int ?: return@runCatching null,
                if (value.isNull("tag")) null else (value.opt("tag") as? String ?: return@runCatching null),
                value.opt("id") as? Int ?: return@runCatching null,
            )
        } else null
        val suspended = if (json.has("suspendedNativeGeneration")) {
            json.opt("suspendedNativeGeneration") as? Int ?: return@runCatching null
        } else null
        if (suspended != null && (suspended <= generation || pending?.armed != true || visible != null)) {
            return@runCatching null
        }
        if (generation < 0 || pending?.let { it.generation != generation || it.attempt !in 0..3 ||
                it.due <= 0 || it.originalDue <= 0 || it.due < it.originalDue || !isToken(it.token) } == true ||
            visible?.let { it.generation != generation || !isToken(it.token) } == true
        ) return@runCatching null
        Rule(snapshot, generation, pending, visible, suspended)
    }.getOrNull()

    private fun isToken(token: String): Boolean = runCatching {
        UUID.fromString(token).toString() == token
    }.getOrDefault(false)

    private fun write(rule: Rule) {
        val json = JSONObject().put("version", 1).put("rule", rule.snapshot.wire)
            .put("generation", rule.generation)
        rule.suspendedNativeGeneration?.let { json.put("suspendedNativeGeneration", it) }
        rule.pending?.let {
            json.put("pending", JSONObject().put("token", it.token).put("generation", it.generation)
                .put("due", it.due).put("attempt", it.attempt).put("armed", it.armed)
                .put("originalDue", it.originalDue))
        }
        rule.visible?.let {
            json.put("visible", JSONObject().put("token", it.token).put("generation", it.generation)
                .put("tag", it.notificationTag ?: JSONObject.NULL).put("id", it.notificationId))
        }
        if (!prefs.edit().putString(key(rule.snapshot.profile, rule.snapshot.reminder), json.toString()).commit()) {
            throw IllegalStateException("Could not persist reminder snooze state")
        }
    }

    private fun current(rule: Rule, active: String?): Boolean = rule.suspendedNativeGeneration == null &&
        active == rule.snapshot.profile &&
        dailyGeneration(rule.snapshot.profile, rule.snapshot.reminder) == rule.generation

    private fun unexpired(pending: SnoozePending): Boolean =
        now() <= pending.originalDue + 45L * 60 * 1000

    fun cancel(profile: String, reminder: Int) {
        if (!prefs.contains(key(profile, reminder))) return
        val previous = read(profile, reminder)
        if (!prefs.edit().remove(key(profile, reminder)).commit()) {
            throw IllegalStateException("Could not invalidate reminder snooze state")
        }
        previous?.pending?.let { alarms.cancel(profile, reminder, it) }
        // The caller owns dismissal of any actual matching visible receipt.
    }

    /** Called only after a real daily schedule has successfully registered.
     * Normal edits never carry a snooze forward. On exact unchanged startup
     * reconciliation, only the one-shot alarm identity is moved to new gen.
     */
    fun configured(
        rule: ReminderRuleSnapshot,
        previousNativeGeneration: Int?,
        previousDartGeneration: Int?,
        generation: Int,
        reconcile: Boolean,
        profilePathProven: Boolean = true,
    ) {
        val old = read(rule.profile, rule.reminder)
        val base = Rule(rule, generation, null, null)
        val predecessor = old?.suspendedNativeGeneration ?: old?.generation
        val exactChain = old != null && reconcile && old.snapshot == rule &&
            predecessor == previousNativeGeneration &&
            previousDartGeneration != null && previousNativeGeneration != null &&
            previousDartGeneration >= previousNativeGeneration &&
            generation.toLong() == previousDartGeneration.toLong() + 1 &&
            dailyGeneration(rule.profile, rule.reminder) == generation
        val candidate = if (exactChain) old?.pending?.takeIf { it.armed && unexpired(it) } else null
        val active = if (profilePathProven) activeProfile() else null
        if (active == null) {
            if (candidate != null && old != null) {
                // Keep the immutable original token/generation/due/attempt.
                // Every later step must prove this exact native predecessor.
                // No fire, retry, claim or visible action is authorized here.
                write(old.copy(visible = null, suspendedNativeGeneration = generation))
                alarms.cancel(rule.profile, rule.reminder, candidate)
                throw IllegalStateException("Active reminder profile unavailable; snooze suspended")
            }
            cancel(rule.profile, rule.reminder)
            return
        }
        if (active != rule.profile || dailyGeneration(rule.profile, rule.reminder) != generation) {
            cancel(rule.profile, rule.reminder)
            return
        }
        if (candidate == null) {
            write(base)
            old?.pending?.let { alarms.cancel(rule.profile, rule.reminder, it) }
            return
        }
        val migrated = candidate.copy(generation = generation)
        try {
            alarms.arm(rule.profile, rule.reminder, migrated)
            write(base.copy(pending = migrated))
        } catch (error: Throwable) {
            // Daily gen has changed; the old receipt is no longer valid.
            runCatching { alarms.cancel(rule.profile, rule.reminder, migrated) }
            runCatching { alarms.cancel(rule.profile, rule.reminder, candidate) }
            write(base)
            throw error
        }
        alarms.cancel(rule.profile, rule.reminder, candidate)
    }

    fun visible(profile: String, reminder: Int): SnoozeVisible? = read(profile, reminder)?.visible

    fun recordVisible(profile: String, reminder: Int, receipt: SnoozeVisible,
                      actualRule: ReminderRuleSnapshot): Boolean {
        val rule = read(profile, reminder) ?: return false
        val active = activeProfile()
        if (!current(rule, active) || rule.snapshot != actualRule ||
            receipt.generation != rule.generation || !isToken(receipt.token)
        ) return false
        write(rule.copy(visible = receipt))
        return true
    }

    /** actualVisible must come from the actual OS notification/extras lookup,
     * not the action Intent itself. A failed arm leaves the visible receipt.
     */
    fun request(profile: String, reminder: Int, actualVisible: SnoozeVisible, minutes: Int): SnoozeRequestResult {
        if (minutes != 5 && minutes != 60) return SnoozeRequestResult.INVALID_DELAY
        var rule = read(profile, reminder) ?: return SnoozeRequestResult.STALE
        val active = activeProfile() ?: throw IllegalStateException("Active reminder profile unavailable")
        if (active != profile || !current(rule, active) || rule.visible != actualVisible) return SnoozeRequestResult.STALE
        val previous = rule.pending
        if (previous != null && (!previous.armed || !unexpired(previous))) {
            discard(profile, reminder, previous)
            rule = read(profile, reminder) ?: return SnoozeRequestResult.STALE
        }
        if (rule.pending != null) return SnoozeRequestResult.ALREADY_PENDING
        val pending = SnoozePending(UUID.randomUUID().toString(), rule.generation,
            Math.addExact(now(), minutes.toLong() * 60_000L), 0, armed = false)
        // A provisional record survives a crash but cannot be delivered.
        write(rule.copy(pending = pending))
        try {
            alarms.arm(profile, reminder, pending)
            write(rule.copy(pending = pending.copy(armed = true), visible = null))
        } catch (error: Throwable) {
            runCatching { alarms.cancel(profile, reminder, pending) }
            write(rule)
            throw error
        }
        return SnoozeRequestResult.SCHEDULED
    }

    fun pending(profile: String, reminder: Int): SnoozePending? =
        read(profile, reminder)?.pending?.takeIf { it.armed }

    private fun evaluateAdmission(rule: Rule, requested: SnoozePending, active: String?): SnoozeAdmission {
        if (rule.pending != requested) return SnoozeAdmission.STALE
        if (!requested.armed || !unexpired(requested)) {
            discardStored(rule, requested)
            return SnoozeAdmission.STALE
        }
        if (now() < requested.due) return SnoozeAdmission.NOT_DUE
        if (active != null && active != rule.snapshot.profile) {
            discardStored(rule, requested)
            return SnoozeAdmission.STALE
        }
        if (rule.suspendedNativeGeneration != null) return SnoozeAdmission.RECONCILE_RETRY
        if (dailyGeneration(rule.snapshot.profile, rule.snapshot.reminder) != rule.generation) {
            return SnoozeAdmission.STALE
        }
        if (active == null) return SnoozeAdmission.PROFILE_UNAVAILABLE
        return SnoozeAdmission.CURRENT
    }

    fun fireAdmission(profile: String, reminder: Int, requested: SnoozePending): SnoozeAdmission {
        val rule = read(profile, reminder) ?: return SnoozeAdmission.STALE
        return evaluateAdmission(rule, requested, activeProfile())
    }

    fun admission(profile: String, reminder: Int, requested: SnoozePending,
                  dartGeneration: Int, actualRule: ReminderRuleSnapshot): SnoozeAdmission {
        val rule = read(profile, reminder) ?: return SnoozeAdmission.STALE
        if (rule.snapshot != actualRule) return SnoozeAdmission.STALE
        val admission = evaluateAdmission(rule, requested, activeProfile())
        if (admission != SnoozeAdmission.CURRENT) return admission
        if (dartGeneration == rule.generation) return SnoozeAdmission.CURRENT
        // Dart may be ahead while an exact unchanged reconciliation is in
        // flight. No generation mismatch ever authorizes delivery.
        if (dartGeneration > rule.generation) return SnoozeAdmission.RECONCILE_RETRY
        return SnoozeAdmission.STALE
    }

    /** Retry only an admitted unchanged rule/token, never a daily alarm.
     * Preserve the initial absolute due time for the bounded expiry budget.
     */
    fun retry(profile: String, reminder: Int, requested: SnoozePending,
              dartGeneration: Int, actualRule: ReminderRuleSnapshot): Boolean {
        val rule = read(profile, reminder) ?: return false
        if (rule.snapshot != actualRule || dartGeneration < rule.generation) return false
        return retryEvaluation(profile, reminder, requested)
    }

    /** A fired alarm with transient profile/evaluator unavailability may
     * schedule only another evaluation of this exact unsuspended token.
     * No claim or delivery is authorized by a retry.
     */
    fun retryEvaluation(profile: String, reminder: Int, requested: SnoozePending): Boolean {
        val rule = read(profile, reminder) ?: return false
        val admission = evaluateAdmission(rule, requested, activeProfile())
        return retryFrom(rule, requested, admission)
    }

    private fun retryFrom(rule: Rule, requested: SnoozePending, admission: SnoozeAdmission): Boolean {
        if (admission != SnoozeAdmission.CURRENT && admission != SnoozeAdmission.PROFILE_UNAVAILABLE) return false
        val profile = rule.snapshot.profile
        val reminder = rule.snapshot.reminder
        val nextDue = maxOf(requested.due, Math.addExact(now(), 15L * 60 * 1000))
        if (requested.attempt >= 3 || nextDue > requested.originalDue + 45L * 60 * 1000) {
            discardStored(rule, requested)
            return false
        }
        val next = requested.copy(due = nextDue, attempt = requested.attempt + 1)
        try {
            alarms.arm(profile, reminder, next)
            write(rule.copy(pending = next))
        } catch (error: Throwable) {
            runCatching { alarms.cancel(profile, reminder, next) }
            throw error
        }
        alarms.cancel(profile, reminder, requested)
        return true
    }

    /** Settle a terminal evaluator outcome without assuming an unreadable
     * active-profile DB is proof of a different profile. */
    fun settle(profile: String, reminder: Int, requested: SnoozePending) {
        val rule = read(profile, reminder) ?: return
        if (rule.pending != requested) return
        val active = activeProfile()
        if (!requested.armed || !unexpired(requested) || (active != null && active != profile)) {
            discardStored(rule, requested)
        } else if (active == null) {
            // Still the same durable unsuspended fired evaluation: bounded
            // retry, no post, no daily writes, no terminal assumption.
            retryFrom(rule, requested, evaluateAdmission(rule, requested, active))
        } else if (rule.suspendedNativeGeneration == null && now() >= requested.due) {
            discardStored(rule, requested)
        }
    }

    fun restore() {
        var failure: Throwable? = null
        for (storedKey in prefs.all.keys) {
            try {
                val uri = Uri.parse(storedKey)
                if (uri.scheme != "anki-reminder-snooze" || uri.authority != "rule" ||
                    uri.pathSegments.size != 2
                ) continue
                val profile = uri.pathSegments[0]
                val reminder = uri.pathSegments[1].toIntOrNull() ?: continue
                val rule = read(profile, reminder) ?: continue
                val pending = rule.pending
                if (pending != null && (!pending.armed || !unexpired(pending))) {
                    discard(profile, reminder, pending)
                    continue
                }
                val active = activeProfile()
                if (active != null && active != profile) {
                    cancel(profile, reminder)
                } else if (pending == null) {
                    // No armed work to preserve; old OS actions are not
                    // resurrected on boot.
                    write(rule.copy(visible = null))
                } else if (active == null) {
                    throw IllegalStateException("Active reminder profile unavailable")
                } else if (!current(rule, active)) {
                    throw IllegalStateException("Reminder snooze awaiting matching reconciliation")
                } else {
                    // Boot cannot resurrect an old visible action, only an
                    // exact current durable armed delivery token.
                    write(rule.copy(visible = null))
                    alarms.arm(profile, reminder, pending)
                }
            } catch (error: Throwable) {
                if (failure == null) failure = error else failure.addSuppressed(error)
            }
        }
        failure?.let { throw it }
    }

    /** Terminal/skip/expiry affects only this exact pending identity and
     * preserves any newer displayed regular notification receipt. */
    fun discard(profile: String, reminder: Int, requested: SnoozePending): Boolean {
        val rule = read(profile, reminder) ?: return false
        if (rule.pending != requested) return false
        if (rule.suspendedNativeGeneration != null && requested.armed && unexpired(requested)) return false
        return discardStored(rule, requested)
    }

    private fun discardStored(rule: Rule, requested: SnoozePending): Boolean {
        if (rule.pending != requested) return false
        write(rule.copy(pending = null, suspendedNativeGeneration = null))
        alarms.cancel(rule.snapshot.profile, rule.snapshot.reminder, requested)
        return true
    }

    fun claimAdmission(profile: String, reminder: Int, requested: SnoozePending,
                       dartGeneration: Int, actualRule: ReminderRuleSnapshot): SnoozeAdmission {
        val decision = admission(profile, reminder, requested, dartGeneration, actualRule)
        if (decision != SnoozeAdmission.CURRENT) return decision
        // Terminal before any later OS post: a crash may lose the post but
        // cannot cause this receipt to deliver twice.
        return if (discard(profile, reminder, requested)) SnoozeAdmission.CURRENT else SnoozeAdmission.STALE
    }

    fun claim(profile: String, reminder: Int, requested: SnoozePending,
              dartGeneration: Int, actualRule: ReminderRuleSnapshot): Boolean =
        claimAdmission(profile, reminder, requested, dartGeneration, actualRule) == SnoozeAdmission.CURRENT
}
