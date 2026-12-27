/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
package net.anki.anki_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.ContextWrapper
import android.database.sqlite.SQLiteDatabase
import android.os.Build
import android.os.SystemClock
import android.app.NotificationManager
import androidx.core.app.NotificationManagerCompat
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicLong
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.util.UUID

@RunWith(AndroidJUnit4::class)
class ReviewReminderSnoozeStateTest {
    private val app = InstrumentationRegistry.getInstrumentation().targetContext

    private fun profileJson(active: String, duplicate: Boolean = false, version: Int = 1): String =
        JSONObject().put("version", version).put("onboardingComplete", true)
            .put("activeProfileId", active)
            .put("profiles", JSONArray().put(JSONObject().put("id", "A").put("name", "A"))
                .put(JSONObject().put("id", if (duplicate) "A" else "B").put("name", "B")))
            .toString()

    private fun writeProfile(file: File, json: String) {
        SQLiteDatabase.openOrCreateDatabase(file, null).use { db ->
            db.disableWriteAheadLogging()
            db.rawQuery("PRAGMA journal_mode=DELETE", null).use { cursor ->
                assertTrue(cursor.moveToFirst())
                assertEquals("delete", cursor.getString(0).lowercase())
            }
            db.execSQL("CREATE TABLE IF NOT EXISTS profiles(id INTEGER PRIMARY KEY, data TEXT)")
            db.execSQL("INSERT OR REPLACE INTO profiles(id,data) VALUES(1,?)", arrayOf(json))
        }
    }

    @Test
    fun activeProfileReadUsesOnlyExactExistingReadOnlySchema() {
        val root = File(app.cacheDir, "snooze-profile-${UUID.randomUUID()}").apply { mkdirs() }
        val context = object : ContextWrapper(app) { override fun getFilesDir(): File = root }
        val file = File(root, "profiles.sqlite3")
        try {
            assertEquals(file, ReminderActiveProfile.file(context))
            assertTrue(ReminderActiveProfile.matchesSupportPath(context, root.path))
            assertFalse(ReminderActiveProfile.matchesSupportPath(context, app.filesDir.path))
            assertNull(ReminderActiveProfile.read(context))
            assertFalse(file.exists())
            writeProfile(file, profileJson("A"))
            val original = file.readBytes()
            assertEquals("A", ReminderActiveProfile.read(context))
            assertArrayEquals(original, file.readBytes())
            SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READWRITE).use { held ->
                held.beginTransaction()
                try {
                    // A real rollback-journal exclusive lock is not a license
                    // to infer or recreate profile state.
                    assertNull(ReminderActiveProfile.read(context))
                } finally {
                    held.endTransaction()
                }
            }
            assertEquals("A", ReminderActiveProfile.read(context))
            assertArrayEquals(original, file.readBytes())
            for (json in listOf(profileJson("unknown"), profileJson("A", true), profileJson("A", version = 2))) {
                writeProfile(file, json)
                val malformed = file.readBytes()
                assertNull(ReminderActiveProfile.read(context))
                assertArrayEquals(malformed, file.readBytes())
            }
            writeProfile(file, profileJson("B"))
            assertEquals("B", ReminderActiveProfile.read(context))
        } finally {
            root.deleteRecursively()
        }
    }

    private fun rule(profile: String, threshold: Int = 2): ReminderRuleSnapshot =
        ReminderRuleSnapshot.parse(profile, 7,
            JSONArray().put(1).put(profile).put(7).put("global").put(JSONObject.NULL)
                .put(8).put(15).put(threshold).put(true).put("0").put(false).toString())!!

    private fun receipt(generation: Int) =
        SnoozeVisible(UUID.randomUUID().toString(), generation, null, 87)

    private fun hasAlarm(port: AndroidSnoozeAlarmPort, profile: String, pending: SnoozePending): Boolean =
        port.pendingIntent(profile, 7, pending, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE) != null

    @Test
    fun actualAlarmIdentityMigratesWithoutChangingDueAndCompetingActionDoesNotReplace() {
        val manager = app.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        // The emulator must grant the existing exact-alarm capability rather
        // than bypass production permission checks or substitute a fake timer.
        if (Build.VERSION.SDK_INT >= 31) assertTrue("Exact-alarm permission required by fixture", manager.canScheduleExactAlarms())
        val prefs = app.getSharedPreferences("snooze-test-${UUID.randomUUID()}", Context.MODE_PRIVATE)
        val port = AndroidSnoozeAlarmPort(app)
        var generation = 1
        var active = "A"
        val fixedClock = System.currentTimeMillis()
        var simulatedNow = fixedClock
        fun state() = ReviewReminderSnoozeState(prefs, port, { active },
            { profile, id -> if (profile == active && id == 7) generation else null }, { simulatedNow })
        val initial = rule("A")
        val records = state()
        val alarms = mutableListOf<SnoozePending>()
        try {
            records.configured(initial, null, 0, 1, false)
            val visible = receipt(1)
            assertTrue(records.recordVisible("A", 7, visible, initial))
            assertEquals(SnoozeRequestResult.INVALID_DELAY, records.request("A", 7, visible, 6))
            assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", 7, visible, 5))
            val first = records.pending("A", 7)!!.also { alarms += it }
            assertEquals(fixedClock + 300_000L, first.due)
            assertTrue(hasAlarm(port, "A", first))
            assertFalse(hasAlarm(port, "B", first))
            assertEquals(SnoozeRequestResult.STALE, records.request("A", 7, visible, 5))
            assertEquals(SnoozeAdmission.NOT_DUE, records.admission("A", 7, first, 1, initial))
            assertEquals(SnoozeAdmission.NOT_DUE, records.claimAdmission("A", 7, first, 1, initial))
            assertEquals(first, records.pending("A", 7))
            assertTrue(hasAlarm(port, "A", first))
            simulatedNow = first.due
            assertEquals(SnoozeAdmission.RECONCILE_RETRY, records.admission("A", 7, first, 2, initial))
            assertFalse(records.claim("A", 7, first, 2, initial))
            assertEquals(SnoozeAdmission.RECONCILE_RETRY, records.claimAdmission("A", 7, first, 2, initial))
            assertEquals(first, records.pending("A", 7))
            assertTrue(hasAlarm(port, "A", first))
            assertEquals(SnoozeAdmission.STALE, records.admission("A", 7, first, 2, rule("A", 3)))
            // Crash after Dart persisted gen2 but before native registration;
            // next unchanged startup advances to gen3 from actual native1.
            generation = 3
            records.configured(initial, 1, 2, 3, true)
            val migrated = records.pending("A", 7)!!.also { alarms += it }
            assertEquals(first.token, migrated.token)
            assertEquals(first.due, migrated.due)
            assertEquals(first.originalDue, migrated.originalDue)
            assertEquals(3, migrated.generation)
            assertFalse(hasAlarm(port, "A", first))
            assertTrue(hasAlarm(port, "A", migrated))
            assertEquals(SnoozeAdmission.STALE, records.admission("A", 7, first, 3, initial))
            assertEquals(SnoozeAdmission.CURRENT, records.admission("A", 7, migrated, 3, initial))
            val latest = receipt(3)
            assertTrue(records.recordVisible("A", 7, latest, initial))
            assertEquals(SnoozeRequestResult.ALREADY_PENDING, records.request("A", 7, latest, 60))
            assertEquals(migrated, records.pending("A", 7))
            assertTrue(hasAlarm(port, "A", migrated))
            assertTrue(records.claim("A", 7, migrated, 3, initial))
            assertFalse(records.claim("A", 7, migrated, 3, initial))
            assertFalse(hasAlarm(port, "A", migrated))
            assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", 7, latest, 60))
            val hour = records.pending("A", 7)!!.also { alarms += it }
            assertNotEquals(first.token, hour.token)
            assertEquals(simulatedNow + 3_600_000L, hour.due)
            val reopened = state()
            reopened.restore()
            assertEquals(hour, reopened.pending("A", 7))
            assertTrue(hasAlarm(port, "A", hour))
            // A changed rule, even if apparent startup reconciliation, cannot
            // inherit the original generation/token.
            generation = 4
            reopened.configured(rule("A", 3), 3, 3, 4, true)
            assertNull(reopened.pending("A", 7))
            assertFalse(hasAlarm(port, "A", hour))
            val third = receipt(4)
            assertTrue(reopened.recordVisible("A", 7, third, rule("A", 3)))
            assertEquals(SnoozeRequestResult.SCHEDULED, reopened.request("A", 7, third, 5))
            val outgoing = reopened.pending("A", 7)!!.also { alarms += it }
            active = "B"
            reopened.restore()
            assertNull(reopened.pending("A", 7))
            assertFalse(hasAlarm(port, "A", outgoing))

            active = "A"
            generation = 5
            reopened.configured(initial, null, 4, 5, false)
            val finalVisible = receipt(5)
            assertTrue(reopened.recordVisible("A", 7, finalVisible, initial))
            assertEquals(SnoozeRequestResult.SCHEDULED, reopened.request("A", 7, finalVisible, 5))
            val typed = reopened.pending("A", 7)!!.also { alarms += it }
            simulatedNow = typed.due
            assertEquals(SnoozeAdmission.CURRENT, reopened.claimAdmission("A", 7, typed, 5, initial))
            assertNull(reopened.pending("A", 7))
            assertFalse(hasAlarm(port, "A", typed))
            assertEquals(SnoozeAdmission.STALE, reopened.claimAdmission("A", 7, typed, 5, initial))
        } finally {
            for (alarm in alarms) port.cancel("A", 7, alarm)
            prefs.edit().clear().commit()
        }
    }

    @Test
    fun suspendedExactChainReadmitsOnlyRealSameProfileAndPreservesExpiry() {
        val root = File(app.cacheDir, "snooze-suspended-${UUID.randomUUID()}").apply { mkdirs() }
        val context = object : ContextWrapper(app) { override fun getFilesDir(): File = root }
        val profileFile = ReminderActiveProfile.file(context)
        val prefs = app.getSharedPreferences("snooze-suspended-${UUID.randomUUID()}", Context.MODE_PRIVATE)
        val armed = mutableSetOf<SnoozePending>()
        val port = object : SnoozeAlarmPort {
            override fun arm(profile: String, reminder: Int, pending: SnoozePending) { armed.add(pending) }
            override fun cancel(profile: String, reminder: Int, pending: SnoozePending) {
                armed.removeIf { it.token == pending.token && it.generation == pending.generation && it.attempt == pending.attempt }
            }
        }
        var generation = 1
        var now = System.currentTimeMillis()
        val initial = rule("A")
        val records = ReviewReminderSnoozeState(prefs, port,
            { ReminderActiveProfile.read(context) }, { _, _ -> generation }, { now })
        fun expectSuspended(previousNative: Int, previousDart: Int, next: Int) {
            generation = next
            try {
                records.configured(initial, previousNative, previousDart, next, true)
                fail("Unavailable active profile must explicitly suspend")
            } catch (_: IllegalStateException) { }
        }
        try {
            writeProfile(profileFile, profileJson("A"))
            records.configured(initial, null, 0, 1, false)
            val visible = receipt(1)
            assertTrue(records.recordVisible("A", 7, visible, initial))
            assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", 7, visible, 5))
            val originalPending = records.pending("A", 7)!!
            now = originalPending.due
            // A real unreadable/malformed profile record cannot be treated
            // as a different selected profile, nor authorize a post. An
            // unsuspended fired token may schedule only a bounded evaluation retry.
            writeProfile(profileFile, profileJson("A", version = 2))
            assertNull(ReminderActiveProfile.read(context))
            assertEquals(SnoozeAdmission.PROFILE_UNAVAILABLE, records.fireAdmission("A", 7, originalPending))
            assertEquals(SnoozeAdmission.PROFILE_UNAVAILABLE, records.claimAdmission("A", 7, originalPending, 1, initial))
            assertEquals(originalPending, records.pending("A", 7))
            assertTrue(records.retryEvaluation("A", 7, originalPending))
            val first = records.pending("A", 7)!!
            assertEquals(originalPending.token, first.token)
            assertEquals(originalPending.originalDue, first.originalDue)
            assertEquals(1, first.attempt)
            assertFalse(records.discard("A", 7, originalPending))
            now = first.due
            expectSuspended(1, 1, 2)
            assertEquals(first, records.pending("A", 7))
            assertTrue(armed.isEmpty())
            assertEquals(SnoozeAdmission.RECONCILE_RETRY, records.admission("A", 7, first, 2, initial))
            assertFalse(records.claim("A", 7, first, 2, initial))
            assertFalse(records.discard("A", 7, first))
            expectSuspended(2, 3, 4)
            assertEquals(first, records.pending("A", 7))
            writeProfile(profileFile, profileJson("A"))
            assertEquals(SnoozeAdmission.RECONCILE_RETRY, records.admission("A", 7, first, 4, initial))
            generation = 5
            records.configured(initial, 4, 4, 5, true)
            val resumed = records.pending("A", 7)!!
            assertEquals(first.token, resumed.token)
            assertEquals(first.originalDue, resumed.originalDue)
            assertEquals(first.due, resumed.due)
            assertEquals(first.attempt, resumed.attempt)
            assertEquals(5, resumed.generation)
            assertFalse(records.discard("A", 7, first))
            assertEquals(SnoozeAdmission.CURRENT, records.admission("A", 7, resumed, 5, initial))
            val latest = receipt(5)
            assertTrue(records.recordVisible("A", 7, latest, initial))
            // Expiry removes only that pending receipt and leaves the newer
            // still-visible notification eligible for an explicit action.
            now = resumed.originalDue + 45L * 60 * 1000 + 1
            assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", 7, latest, 60))
            val replacement = records.pending("A", 7)!!
            assertNotEquals(first.token, replacement.token)
            assertFalse(records.discard("A", 7, resumed))
            assertEquals(replacement, records.pending("A", 7))
            writeProfile(profileFile, profileJson("A", version = 2))
            expectSuspended(5, 5, 6)
            writeProfile(profileFile, profileJson("B"))
            generation = 7
            records.configured(initial, 6, 6, 7, true)
            assertNull(records.pending("A", 7))
            assertTrue(armed.isEmpty())

            // A suspended chain cannot extend its original expiry budget.
            writeProfile(profileFile, profileJson("A"))
            generation = 8
            records.configured(initial, 7, 7, 8, false)
            val finalVisible = receipt(8)
            assertTrue(records.recordVisible("A", 7, finalVisible, initial))
            assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", 7, finalVisible, 5))
            val finalPending = records.pending("A", 7)!!
            writeProfile(profileFile, profileJson("A", version = 2))
            expectSuspended(8, 8, 9)
            now = finalPending.originalDue + 45L * 60 * 1000 + 1
            generation = 10
            records.configured(initial, 9, 9, 10, true)
            assertNull(records.pending("A", 7))
            assertTrue(armed.isEmpty())

            // Crash before a suspended marker: a native generation advance
            // with no exact record transition is never enough to authorize.
            writeProfile(profileFile, profileJson("A"))
            generation = 11
            records.configured(initial, 10, 10, 11, false)
            val crashVisible = receipt(11)
            assertTrue(records.recordVisible("A", 7, crashVisible, initial))
            assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", 7, crashVisible, 5))
            val crashPending = records.pending("A", 7)!!
            generation = 12 // no configured() receipt was durably recorded
            now = crashPending.due
            assertEquals(SnoozeAdmission.STALE, records.admission("A", 7, crashPending, 12, initial))
            assertFalse(records.claim("A", 7, crashPending, 12, initial))
            generation = 13
            records.configured(initial, 12, 12, 13, true)
            assertNull(records.pending("A", 7))
            assertTrue(armed.isEmpty())
        } finally {
            prefs.edit().clear().commit()
            root.deleteRecursively()
        }
    }

    @Test
    fun bootFailureDoesNotSuppressIndependentRuleAndRegrantRestoresExactTokens() {
        val prefs = app.getSharedPreferences("snooze-boot-${UUID.randomUUID()}", Context.MODE_PRIVATE)
        val armed = mutableMapOf<Int, SnoozePending>()
        var denied: Int? = null
        val port = object : SnoozeAlarmPort {
            override fun arm(profile: String, reminder: Int, pending: SnoozePending) {
                if (denied == reminder) throw SecurityException("Exact alarm permission unavailable")
                armed[reminder] = pending
            }
            override fun cancel(profile: String, reminder: Int, pending: SnoozePending) {
                if (armed[reminder]?.token == pending.token) armed.remove(reminder)
            }
        }
        val now = System.currentTimeMillis()
        val records = ReviewReminderSnoozeState(prefs, port, { "A" }, { _, _ -> 1 }, { now })
        val first = rule("A")
        val second = ReminderRuleSnapshot.parse("A", 8,
            JSONArray(first.wire).put(2, 8).toString())!!
        try {
            for (snapshot in listOf(first, second)) {
                records.configured(snapshot, null, 0, 1, false)
                val visible = receipt(1)
                assertTrue(records.recordVisible("A", snapshot.reminder, visible, snapshot))
                assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", snapshot.reminder, visible, 5))
            }
            val firstPending = records.pending("A", 7)!!
            val secondPending = records.pending("A", 8)!!
            armed.clear() // OS alarms are absent after reboot.
            denied = 7
            try {
                records.restore()
                fail("Boot registration failure must remain visible")
            } catch (_: SecurityException) { }
            assertNull(armed[7])
            assertEquals(secondPending, armed[8])
            assertEquals(firstPending, records.pending("A", 7))
            assertEquals(secondPending, records.pending("A", 8))
            denied = null
            records.restore()
            assertEquals(firstPending, armed[7])
            assertEquals(secondPending, armed[8])
        } finally {
            prefs.edit().clear().commit()
        }
    }

    @Test
    fun realNotificationsSendImmutableActionsAndFireIndependentOneShotAlarms() {
        val manager = app.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val alarmManager = app.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        assertTrue("Real notification permission required", NotificationManagerCompat.from(app).areNotificationsEnabled())
        if (Build.VERSION.SDK_INT >= 31) assertTrue("Real exact alarm permission required", alarmManager.canScheduleExactAlarms())
        if (Build.VERSION.SDK_INT >= 33) assertEquals(
            android.content.pm.PackageManager.PERMISSION_GRANTED,
            app.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS),
        )
        val profile = "snooze-fixture-${UUID.randomUUID()}"
        val root = File(app.cacheDir, profile).apply { mkdirs() }
        val prefix = "private-$profile-"
        val context = object : ContextWrapper(app) {
            override fun getFilesDir(): File = root
            override fun getSharedPreferences(name: String, mode: Int): android.content.SharedPreferences =
                app.getSharedPreferences(prefix + name, mode)
        }
        val profileJson = JSONObject().put("version", 1).put("onboardingComplete", true)
            .put("activeProfileId", profile)
            .put("profiles", JSONArray().put(JSONObject().put("id", profile).put("name", "Disposable test")))
            .toString()
        writeProfile(ReminderActiveProfile.file(context), profileJson)
        val rule = rule(profile)
        val reminder = 7
        val generation = 1
        val clock = AtomicLong(System.currentTimeMillis())
        val actionResults = LinkedBlockingQueue<SnoozeRequestResult>()
        val fireResults = LinkedBlockingQueue<SnoozeAdmission>()
        val evaluationResults = LinkedBlockingQueue<String>()
        val evaluationErrors = LinkedBlockingQueue<Throwable>()
        val failDismissal = java.util.concurrent.atomic.AtomicReference<String?>(null)
        val payload = mapOf(
            "title" to profile, "body" to "Fixture reminder",
            "channelName" to "Review reminders", "channelDescription" to "Review reminders",
            "payload" to "$profile:$reminder", "snoozeRule" to rule.wire,
        )
        val fixture = ReviewReminderAlarms.installSnoozeFixture(
            context, profile, clock::get,
            evaluate = { data, finish ->
                try {
                    val request = data + payload + mapOf("currentGeneration" to generation)
                    val admitted = ReviewReminderAlarms.validateSnooze(context, request)
                    assertEquals("CURRENT", admitted)
                    val delivered = ReviewReminderAlarms.deliverSnoozed(context, request)
                    assertEquals("DELIVERED", delivered)
                    // Exact terminal claim prevents a duplicate OS post.
                    assertEquals("STALE", ReviewReminderAlarms.deliverSnoozed(context, request))
                    finish("delivered")
                    evaluationResults.add(delivered)
                } catch (error: Throwable) {
                    evaluationErrors.add(error)
                    finish("retry")
                }
            },
            actionOutcome = { actionResults.add(it) },
            fireOutcome = { fireResults.add(it) },
            failDismissal = { token -> token == failDismissal.get() },
        )
        val prefs = context.getSharedPreferences("anki_review_reminder_snooze_v1", Context.MODE_PRIVATE)
        val daily = context.getSharedPreferences("anki_review_reminder_alarms", Context.MODE_PRIVATE)
        val port = AndroidSnoozeAlarmPort(context)
        val reader = ReviewReminderSnoozeState(prefs, port, { ReminderActiveProfile.read(context) },
            { _, _ -> generation }, clock::get)
        val known = mutableListOf<SnoozePending>()
        val unrelatedTag = "unrelated-snooze-fixture-$profile"
        fun visible(tagged: Boolean): android.service.notification.StatusBarNotification? =
            manager.activeNotifications.singleOrNull {
                it.tag != unrelatedTag && (it.tag != null) == tagged &&
                    it.notification.extras.getCharSequence(android.app.Notification.EXTRA_TITLE)?.toString() == profile
            }
        fun awaitCondition(reason: String, check: () -> Boolean) {
            val deadline = SystemClock.elapsedRealtime() + 8_000L
            while (!check() && SystemClock.elapsedRealtime() < deadline) SystemClock.sleep(25)
            assertTrue(reason, check())
        }
        fun actions(tagged: Boolean): Array<android.app.Notification.Action> {
            awaitCondition("Actual notification must be visible") { visible(tagged) != null }
            val actions = visible(tagged)!!.notification.actions
            assertEquals(listOf(
                context.getString(R.string.review_reminder_snooze_five_minutes),
                context.getString(R.string.review_reminder_snooze_one_hour),
            ), actions.map { it.title.toString() })
            assertNotEquals(actions[0].actionIntent, actions[1].actionIntent)
            if (Build.VERSION.SDK_INT >= 31) {
                assertTrue(actions[0].actionIntent.isImmutable)
                assertTrue(actions[1].actionIntent.isImmutable)
            }
            return actions
        }
        fun awaitAction(expected: SnoozeRequestResult) {
            assertEquals(expected, actionResults.poll(8, TimeUnit.SECONDS))
        }
        fun fire(pending: SnoozePending): PendingIntent {
            val intent = port.pendingIntent(profile, reminder, pending,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
            assertNotNull(intent)
            return intent!!
        }
        fun awaitDelivery() {
            val delivered = evaluationResults.poll(8, TimeUnit.SECONDS)
            evaluationErrors.poll()?.let { throw AssertionError("Native snooze evaluator failed", it) }
            assertEquals("DELIVERED", delivered)
        }
        val dayAt = clock.get() + 24L * 60 * 60 * 1000
        try {
            ReviewReminderAlarms.scheduleConfigured(
                context, profile, reminder, generation, dayAt, 8, 15, 0,
                rule.wire, false, root.path,
            )
            val regular = payload + mapOf(
                "profileId" to profile, "reminderId" to reminder,
                "generation" to generation, "occurrenceAtMillis" to clock.get(),
            )
            assertTrue(ReviewReminderAlarms.deliver(context, regular))
            val firstActions = actions(false)
            val dailyBefore = daily.all.toMap()
            firstActions[0].actionIntent.send() // Real OS receiver, no direct fake callback.
            awaitAction(SnoozeRequestResult.SCHEDULED)
            val first = reader.pending(profile, reminder)!!.also { known += it }
            assertEquals(clock.get() + 300_000L, first.due)
            awaitCondition("Only the matching daily visual was dismissed") { visible(false) == null }
            assertEquals(dailyBefore, daily.all)
            val firstFire = fire(first)
            // Early delivery attempt is not consumed and cannot invoke the evaluator.
            firstFire.send()
            assertEquals(SnoozeAdmission.NOT_DUE, fireResults.poll(8, TimeUnit.SECONDS))
            assertTrue(evaluationResults.isEmpty())
            assertEquals(first, reader.pending(profile, reminder))
            assertTrue(hasAlarm(port, profile, first))
            // A new regular occurrence can still post while snooze is pending.
            assertTrue(ReviewReminderAlarms.deliver(context, regular + mapOf("occurrenceAtMillis" to (clock.get() + 1))))
            val newer = actions(false)
            val dailyAfterNew = daily.all.toMap()
            newer[1].actionIntent.send()
            awaitAction(SnoozeRequestResult.ALREADY_PENDING)
            assertEquals(first, reader.pending(profile, reminder))
            assertNotNull(visible(false))
            firstActions[0].actionIntent.send()
            awaitAction(SnoozeRequestResult.STALE)
            assertNotNull(visible(false)) // Old action cannot dismiss this newer regular.
            clock.set(first.due)
            firstFire.send()
            assertEquals(SnoozeAdmission.CURRENT, fireResults.poll(8, TimeUnit.SECONDS))
            awaitDelivery()
            val snoozed = actions(true)
            assertNull(reader.pending(profile, reminder))
            assertFalse(hasAlarm(port, profile, first))
            assertNotNull(visible(false))
            assertEquals(dailyAfterNew, daily.all)
            // Another explicit action on the newly posted snoozed receipt is
            // a different token and leaves the independent regular intact.
            snoozed[1].actionIntent.send()
            awaitAction(SnoozeRequestResult.SCHEDULED)
            val second = reader.pending(profile, reminder)!!.also { known += it }
            assertNotEquals(first.token, second.token)
            assertEquals(clock.get() + 3_600_000L, second.due)
            awaitCondition("Old snoozed tag was dismissed") { visible(true) == null }
            assertNotNull(visible(false))
            clock.set(second.due)
            fire(second).send()
            assertEquals(SnoozeAdmission.CURRENT, fireResults.poll(8, TimeUnit.SECONDS))
            awaitDelivery()
            val next = actions(true)
            assertEquals(dailyAfterNew, daily.all)
            assertNull(reader.pending(profile, reminder))
            assertFalse(hasAlarm(port, profile, second))
            // Simulate the exact OS dismissal failure after the action
            // consumes its receipt; the old tag really remains visible.
            failDismissal.set(reader.visible(profile, reminder)!!.token)
            next[0].actionIntent.send()
            awaitAction(SnoozeRequestResult.SCHEDULED)
            val cancelled = reader.pending(profile, reminder)!!.also { known += it }
            assertNull(reader.visible(profile, reminder))
            assertNotNull(visible(true))
            assertNotNull(visible(false))
            val orphan = visible(true)!!
            // An unrelated actual OS entry, even with identical notification
            // extras and ID, must not match the exact tagged identity.
            manager.notify(unrelatedTag, orphan.id, orphan.notification)
            awaitCondition("Unrelated OS notification exists") {
                manager.activeNotifications.any { it.tag == unrelatedTag && it.id == orphan.id }
            }
            assertTrue(ReviewReminderAlarms.invalidateSnooze(context, mapOf(
                "profileId" to profile, "reminderId" to reminder,
            )))
            assertNull(reader.pending(profile, reminder))
            assertFalse(hasAlarm(port, profile, cancelled))
            awaitCondition("Orphaned snoozed tag removed, regular untouched") { visible(true) == null && visible(false) != null }
            assertEquals(dailyAfterNew, daily.all)
            assertTrue(manager.activeNotifications.any { it.tag == unrelatedTag && it.id == orphan.id })
            // Native preinvalidation has removed the rule authority; an old
            // action cannot recreate it even though daily remains visible.
            next[0].actionIntent.send()
            awaitAction(SnoozeRequestResult.STALE)
            assertNull(reader.pending(profile, reminder))
            assertNotNull(visible(false))
            ReviewReminderAlarms.cancel(context, profile, reminder)
            awaitCondition("Cancelled fixture notifications removed") { visible(false) == null && visible(true) == null }
            assertTrue(manager.activeNotifications.any { it.tag == unrelatedTag && it.id == orphan.id })
        } finally {
            runCatching { ReviewReminderAlarms.cancel(context, profile, reminder) }
            for (pending in known) runCatching { port.cancel(profile, reminder, pending) }
            manager.activeNotifications.filter {
                it.notification.extras.getCharSequence(android.app.Notification.EXTRA_TITLE)?.toString() == profile
            }.forEach { manager.cancel(it.tag, it.id) }
            fixture.close()
            prefs.edit().clear().commit()
            daily.edit().clear().commit()
            root.deleteRecursively()
        }
    }

    @Test
    fun failedScheduleRetainsReceiptAndRetryBudgetRemainsBounded() {
        val prefs = app.getSharedPreferences("snooze-failure-${UUID.randomUUID()}", Context.MODE_PRIVATE)
        val armed = mutableSetOf<SnoozePending>()
        var failArm = true
        val port = object : SnoozeAlarmPort {
            override fun arm(profile: String, reminder: Int, pending: SnoozePending) {
                if (failArm) throw SecurityException("No exact alarm permission")
                armed.add(pending)
            }
            override fun cancel(profile: String, reminder: Int, pending: SnoozePending) {
                armed.removeIf { it.token == pending.token && it.generation == pending.generation && it.attempt == pending.attempt }
            }
        }
        val fixed = System.currentTimeMillis()
        var now = fixed
        val initial = rule("A")
        var nativeGeneration = 1
        val records = ReviewReminderSnoozeState(prefs, port, { "A" }, { _, _ -> nativeGeneration }, { now })
        try {
            records.configured(initial, null, 0, 1, false)
            val visible = receipt(1)
            assertTrue(records.recordVisible("A", 7, visible, initial))
            try {
                records.request("A", 7, visible, 5)
                fail("Permission failure must be reported")
            } catch (_: SecurityException) { }
            assertNull(records.pending("A", 7))
            assertTrue(armed.isEmpty())
            failArm = false
            assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", 7, visible, 5))
            var pending = records.pending("A", 7)!!
            val token = pending.token
            val original = pending.originalDue
            repeat(3) { attempt ->
                now = pending.due
                assertTrue(records.retry("A", 7, pending, 2, initial))
                val next = records.pending("A", 7)!!
                assertEquals(token, next.token)
                assertEquals(original, next.originalDue)
                assertEquals(attempt + 1, next.attempt)
                assertFalse(records.claim("A", 7, pending, 1, initial))
                pending = next
            }
            now = pending.due
            assertFalse(records.retry("A", 7, pending, 2, initial))
            assertNull(records.pending("A", 7))
            assertTrue(armed.isEmpty())
            val again = receipt(1)
            assertTrue(records.recordVisible("A", 7, again, initial))
            assertEquals(SnoozeRequestResult.SCHEDULED, records.request("A", 7, again, 5))
            val old = records.pending("A", 7)!!
            nativeGeneration = 2
            failArm = true
            try {
                records.configured(initial, 1, 1, 2, true)
                fail("Failed migration must be explicit")
            } catch (_: SecurityException) { }
            assertNull(records.pending("A", 7))
            assertTrue(armed.isEmpty())
            assertEquals(SnoozeAdmission.STALE, records.admission("A", 7, old, 2, initial))
        } finally {
            prefs.edit().clear().commit()
        }
    }
}
