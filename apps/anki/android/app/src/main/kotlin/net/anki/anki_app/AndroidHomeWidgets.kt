/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

package net.anki.anki_app

import android.app.PendingIntent
import android.app.Activity
import android.app.AlertDialog
import android.app.AlarmManager
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.content.BroadcastReceiver
import android.os.Bundle
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.RemoteViews
import android.widget.TextView
import android.widget.Toast
import org.json.JSONObject
import java.time.Duration
import java.time.Instant

/** Launch contract shared by the Android widget adapters and [MainActivity]. */
internal data class HomeWidgetLaunch(
    val action: String,
    val deckId: Long? = null,
    val profileId: String? = null,
) {
    companion object {
        const val ACTION_EXTRA = "net.anki.anki_app.widget_action"
        const val DECK_ID_EXTRA = "net.anki.anki_app.widget_deck_id"
        const val PROFILE_ID_EXTRA = "net.anki.anki_app.widget_profile_id"

        fun validTarget(identity: String, action: String, deckId: Long?, profile: Any?, present: Boolean): Boolean {
            if (present && (profile !is String || !Regex("default|p_[0-9a-f]{8}").matches(profile))) return false
            if (identity == "root") return when (action) {
                ACTION_ADD_NOTE, ACTION_DECK_PICKER -> deckId == null
                ACTION_CARD_ANALYSIS, ACTION_DECK_OPTIONS -> deckId != null
                else -> false
            }
            if (action != ACTION_CARD_ANALYSIS && action != ACTION_DECK_OPTIONS) return false
            return deckId != null && Regex("deck-[0-7]-$deckId").matches(identity)
        }

        fun fromIntent(intent: Intent?): HomeWidgetLaunch? {
            val source = intent ?: return null
            if (source.action != "net.anki.anki_app.HOME_WIDGET_LAUNCH") return null
            val data = source.data ?: return null
            if (data.scheme != "anki-widget" || !data.authority.isNullOrEmpty() ||
                data.pathSegments.size != 2 || data.pathSegments.first().toIntOrNull() == null) return null
            val action = source.getStringExtra(ACTION_EXTRA) ?: return null
            if (action !in setOf(ACTION_ADD_NOTE, ACTION_DECK_PICKER, ACTION_CARD_ANALYSIS, ACTION_DECK_OPTIONS)) {
                return null
            }
            val deckId = if (source.hasExtra(DECK_ID_EXTRA)) {
                source.getLongExtra(DECK_ID_EXTRA, -1L).takeIf { it > 0 }
                    ?: return null
            } else null
            val profileId = source.getStringExtra(PROFILE_ID_EXTRA)
            if (!validTarget(data.pathSegments.last(), action, deckId, profileId, source.hasExtra(PROFILE_ID_EXTRA))) return null
            val widgetId = data.pathSegments.first().toIntOrNull() ?: return null
            if (widgetId <= 0 || data.toString() != "anki-widget:///$widgetId/${data.pathSegments.last()}") return null
            return HomeWidgetLaunch(action, deckId, profileId)
        }

        const val ACTION_ADD_NOTE = "add_note"
        const val ACTION_DECK_PICKER = "deck_picker"
        const val ACTION_CARD_ANALYSIS = "card_analysis"
        const val ACTION_DECK_OPTIONS = "deck_options"
    }
}

private data class WidgetLaunchTarget(
    val action: String,
    val deckId: Long? = null,
    val profileId: String? = null,
)

abstract class AnkiHomeWidgetProvider(
    private val label: String,
    private val action: String,
    private val layoutId: Int,
    private val textViewId: Int,
) : AppWidgetProvider() {
    override fun onEnabled(context: Context) {
        HomeWidgetRefreshReceiver.request(context, "widget-enabled")
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val prefs = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        prefs.edit().apply {
            appWidgetIds.forEach { id ->
                remove("widget_profile_$id")
                remove("card_analysis_deck_$id")
                remove("deck_picker_selected_$id")
            }
        }.commit()
        if (!hasInstalledHomeWidgets(context)) {
            HomeWidgetDayRollover.cancel(context)
            HomeWidgetRefreshJobService.cancel(context)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        onUpdate(context, manager, intArrayOf(appWidgetId))
    }

    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val snapshot = readSnapshot(context)
        if (appWidgetIds.isNotEmpty() &&
            homeWidgetSnapshotNeedsRefresh(
                snapshot?.optString("status"),
                snapshot?.optString("snapshotAt").orEmpty(),
                snapshot?.optLong("nextDayAt") ?: 0L,
                Instant.now(),
            )
        ) {
            HomeWidgetRefreshReceiver.request(context, "widget-periodic-update")
        }
        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, layoutId)
            val rootAction = when (action) {
                HomeWidgetLaunch.ACTION_DECK_PICKER -> {
                    val height = manager.getAppWidgetOptions(id)
                        .getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110)
                    val rows = ((height - 52) / 38).coerceIn(1, 8)
                    configureDeckPicker(context, id, views, textViewId, rows)
                }
                HomeWidgetLaunch.ACTION_CARD_ANALYSIS -> {
                    val text = cardAnalysisText(context, id)
                    views.setTextViewText(textViewId, text)
                    views.setContentDescription(textViewId, text)
                    configuredCardAnalysisLaunch(context, id)
                }
                else -> {
                    views.setTextViewText(textViewId, label)
                    views.setContentDescription(textViewId, label)
                    WidgetLaunchTarget(HomeWidgetLaunch.ACTION_ADD_NOTE)
                }
            }
            views.setOnClickPendingIntent(
                R.id.home_widget_root,
                launchPendingIntent(context, id, rootAction, "root"),
            )
            manager.updateAppWidget(id, views)
        }
    }

    companion object {
        private const val PREFERENCES = "anki_home_widgets"
        private fun deckKey(widgetId: Int) = "card_analysis_deck_$widgetId"
        private fun profileKey(widgetId: Int) = "widget_profile_$widgetId"

        private fun configureDeckPicker(
            context: Context,
            widgetId: Int,
            views: RemoteViews,
            titleViewId: Int,
            maxRows: Int,
        ): WidgetLaunchTarget {
            val prefs = storedPreferences(context)
            val owner = prefs.getString(profileKey(widgetId), null)
            val snapshot = readSnapshot(context)
            val selected = prefs.getStringSet(selectedDecksKey(widgetId), emptySet()) ?: emptySet()
            val status = when {
                snapshot == null || !isSnapshotFresh(snapshot) -> "Open Anki to refresh deck data."
                snapshot.optString("status") != "ready" -> "Deck data needs refresh."
                owner == null -> "Choose decks in widget settings."
                snapshot.optString("profileId") != owner -> "Profile changed. Reconfigure this widget."
                selected.isEmpty() -> "Choose decks in widget settings."
                else -> null
            }
            views.setTextViewText(titleViewId, "Deck Picker")
            views.setContentDescription(titleViewId, "Deck Picker")
            views.removeAllViews(R.id.home_widget_decks)
            if (status != null || snapshot == null) {
                val row = RemoteViews(context.packageName, R.layout.home_widget_deck_row)
                row.setTextViewText(R.id.home_widget_deck_row, status ?: "Deck data needs refresh.")
                views.addView(R.id.home_widget_decks, row)
                return WidgetLaunchTarget(HomeWidgetLaunch.ACTION_DECK_PICKER, profileId = owner)
            }

            val matchingDecks = selectedDeckRows(snapshot.optJSONArray("decks"), selected)
            if (matchingDecks.isEmpty()) {
                val row = RemoteViews(context.packageName, R.layout.home_widget_deck_row)
                row.setTextViewText(R.id.home_widget_deck_row, "Selected decks are unavailable. Reconfigure this widget.")
                views.addView(R.id.home_widget_decks, row)
                return WidgetLaunchTarget(HomeWidgetLaunch.ACTION_DECK_PICKER, profileId = owner)
            }
            matchingDecks.take(maxRows).forEachIndexed { index, deck ->
                val deckId = deck.optString("deckId").toLongOrNull() ?: return@forEachIndexed
                val name = deck.optString("name")
                val newCount = deck.optInt("newCount")
                val learnCount = deck.optInt("learnCount")
                val reviewCount = deck.optInt("reviewCount")
                val summary = "$name  N $newCount · L $learnCount · R $reviewCount"
                val row = RemoteViews(context.packageName, R.layout.home_widget_deck_row).apply {
                    setTextViewText(R.id.home_widget_deck_row, summary)
                    setContentDescription(R.id.home_widget_deck_row, summary)
                }
                val target = if (newCount + learnCount + reviewCount > 0) {
                    WidgetLaunchTarget(HomeWidgetLaunch.ACTION_CARD_ANALYSIS, deckId, owner)
                } else {
                    WidgetLaunchTarget(HomeWidgetLaunch.ACTION_DECK_OPTIONS, deckId, owner)
                }
                row.setOnClickPendingIntent(
                    R.id.home_widget_deck_row,
                    launchPendingIntent(context, widgetId, target, "deck-$index-$deckId"),
                )
                views.addView(R.id.home_widget_decks, row)
            }
            return WidgetLaunchTarget(HomeWidgetLaunch.ACTION_DECK_PICKER, profileId = owner)
        }

        private fun configuredCardAnalysisLaunch(context: Context, widgetId: Int): WidgetLaunchTarget {
            val prefs = storedPreferences(context)
            val selectedDeck = prefs.getLong(deckKey(widgetId), -1L)
            val owner = prefs.getString(profileKey(widgetId), null)
            val snapshot = readSnapshot(context)
            val deckExists = selectedDeck > 0 && owner != null && snapshot != null &&
                isSnapshotFresh(snapshot) && snapshot.optString("profileId") == owner &&
                snapshot.optJSONArray("decks")?.let { findDeck(it, selectedDeck.toString()) } != null
            val row = if (deckExists) {
                snapshot?.optJSONArray("decks")?.let { findDeck(it, selectedDeck.toString()) }
            } else null
            return if (row != null && row.optInt("newCount") + row.optInt("learnCount") + row.optInt("reviewCount") > 0) {
                WidgetLaunchTarget(HomeWidgetLaunch.ACTION_CARD_ANALYSIS, selectedDeck, owner)
            } else if (row != null) {
                WidgetLaunchTarget(HomeWidgetLaunch.ACTION_DECK_OPTIONS, selectedDeck, owner)
            } else {
                WidgetLaunchTarget(HomeWidgetLaunch.ACTION_DECK_PICKER, profileId = owner)
            }
        }

        private fun launchPendingIntent(
            context: Context,
            widgetId: Int,
            target: WidgetLaunchTarget,
            identity: String,
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = "net.anki.anki_app.HOME_WIDGET_LAUNCH"
                data = Uri.parse("anki-widget:///$widgetId/${Uri.encode(identity)}")
                putExtra(HomeWidgetLaunch.ACTION_EXTRA, target.action)
                target.deckId?.let { putExtra(HomeWidgetLaunch.DECK_ID_EXTRA, it) }
                target.profileId?.let { putExtra(HomeWidgetLaunch.PROFILE_ID_EXTRA, it) }
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            return PendingIntent.getActivity(
                context,
                "$widgetId:$identity".hashCode(),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun cardAnalysisText(context: Context, widgetId: Int): String {
            val selectedDeck = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .getLong(deckKey(widgetId), -1L)
            val snapshot = readSnapshot(context)
            if (selectedDeck <= 0) return "Card Analysis\nOpen Anki to choose a deck."
            if (snapshot == null || !isSnapshotFresh(snapshot)) {
                return "Card Analysis\nOpen Anki to refresh deck data."
            }
            val prefs = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            if (snapshot?.optString("profileId") != prefs.getString(profileKey(widgetId), null)) {
                return "Card Analysis\nProfile changed. Reconfigure this widget."
            }
            val row = snapshot?.optJSONArray("decks")?.let { findDeck(it, selectedDeck.toString()) }
                ?: return "Card Analysis\nSelected deck unavailable. Reconfigure this widget."
            return "${row.optString("name")}\nNew ${row.optInt("newCount")}  Learn ${row.optInt("learnCount")}  Review ${row.optInt("reviewCount")}"
        }

        private fun readSnapshot(context: Context): JSONObject? = runCatching {
            JSONObject(
                context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                    .getString("snapshot", null) ?: return null,
            )
        }.getOrNull()

        private fun findDeck(rows: org.json.JSONArray, deckId: String): JSONObject? {
            for (index in 0 until rows.length()) {
                val deck = rows.optJSONObject(index) ?: continue
                if (deck.optString("deckId") == deckId) return deck
                findDeck(deck.optJSONArray("children") ?: continue, deckId)?.let { return it }
            }
            return null
        }

        private fun selectedDeckRows(
            rows: org.json.JSONArray?,
            selected: Set<String>,
        ): List<JSONObject> {
            if (rows == null) return emptyList()
            val matches = mutableListOf<JSONObject>()
            for (index in 0 until rows.length()) {
                val deck = rows.optJSONObject(index) ?: continue
                if (deck.optString("deckId") in selected) matches += deck
                matches += selectedDeckRows(deck.optJSONArray("children"), selected)
            }
            return matches
        }

        private fun isSnapshotFresh(snapshot: JSONObject): Boolean =
            isHomeWidgetSnapshotFresh(
                snapshot.optString("snapshotAt"),
                snapshot.optLong("nextDayAt", 0L),
                Instant.now(),
            )

        fun storedPreferences(context: Context) =
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)

        fun storedDeckKey(widgetId: Int) = deckKey(widgetId)
        fun storedProfileKey(widgetId: Int) = profileKey(widgetId)
        fun storedSelectedDecksKey(widgetId: Int) = selectedDecksKey(widgetId)
        fun snapshotForConfig(context: Context) = readSnapshot(context)
        fun snapshotFresh(snapshot: JSONObject) = isSnapshotFresh(snapshot)
        private fun selectedDecksKey(widgetId: Int) = "deck_picker_selected_$widgetId"
    }
}

class AddNoteWidgetProvider : AnkiHomeWidgetProvider(
    label = "Add note",
    action = HomeWidgetLaunch.ACTION_ADD_NOTE,
    layoutId = R.layout.home_widget,
    textViewId = R.id.home_widget_label,
) {
    companion object { fun updateAll(context: Context) = updateAnkiWidgetProvider(context, AddNoteWidgetProvider()) }
}

class DeckPickerWidgetProvider : AnkiHomeWidgetProvider(
    label = "Deck Picker",
    action = HomeWidgetLaunch.ACTION_DECK_PICKER,
    layoutId = R.layout.home_widget,
    textViewId = R.id.home_widget_label,
) {
    companion object { fun updateAll(context: Context) = updateAnkiWidgetProvider(context, DeckPickerWidgetProvider()) }
}

class CardAnalysisWidgetProvider : AnkiHomeWidgetProvider(
    label = "Card Analysis",
    action = HomeWidgetLaunch.ACTION_CARD_ANALYSIS,
    layoutId = R.layout.home_widget,
    textViewId = R.id.home_widget_label,
) {
    companion object { fun updateAll(context: Context) = updateAnkiWidgetProvider(context, CardAnalysisWidgetProvider()) }
}

class AnkiHomeWidgetBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            if (intent.action == Intent.ACTION_TIME_CHANGED ||
                intent.action == Intent.ACTION_TIMEZONE_CHANGED
            ) {
                HomeWidgetDayRollover.cancel(context)
                context.getSharedPreferences("anki_home_widgets", Context.MODE_PRIVATE)
                    .edit().remove("snapshot").commit()
            }
            if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
                intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
            ) {
                HomeWidgetDayRollover.cancel(context)
            }
            HomeWidgetRefreshReceiver.request(context, intent.action ?: "system-change")
        }
    }
}

// Match the ten-minute AnkiDroid rollover window. An alarm quota or policy
// rejection must not prevent widget publication or background job cleanup.
internal fun scheduleWidgetAlarm(schedule: () -> Unit): Boolean = try {
    schedule()
    true
} catch (_: SecurityException) {
    false
} catch (_: IllegalStateException) {
    // AlarmManager may enforce the per-UID alarm limit this way.
    false
}

internal const val WIDGET_ROLLOVER_WINDOW_MS = 10L * 60L * 1000L

internal object HomeWidgetDayRollover {
    private const val ACTION = "net.anki.anki_app.HOME_WIDGET_DAY_ROLLOVER"

    fun scheduleFromSnapshot(context: Context): Boolean {
        if (!hasInstalledHomeWidgets(context)) {
            cancel(context)
            return false
        }
        val snapshot = AnkiHomeWidgetProvider.snapshotForConfig(context) ?: return false
        val nextDayAt = snapshot.optLong("nextDayAt", 0L)
        val alarmAtMillis = nextHomeWidgetRolloverAtMillis(
            nextDayAt,
            System.currentTimeMillis(),
        ) ?: return false
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pending = PendingIntent.getBroadcast(
            context,
            71,
            Intent(context, HomeWidgetRefreshReceiver::class.java).setAction(ACTION),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return scheduleWidgetAlarm {
            alarm.setWindow(AlarmManager.RTC_WAKEUP, alarmAtMillis, WIDGET_ROLLOVER_WINDOW_MS, pending)
        }
    }

    fun scheduleRetry(context: Context) {
        if (!hasInstalledHomeWidgets(context)) {
            cancel(context)
            return
        }
        val pending = PendingIntent.getBroadcast(
            context,
            71,
            Intent(context, HomeWidgetRefreshReceiver::class.java)
                .setAction(ACTION)
                .putExtra(HomeWidgetRefreshReceiver.EXTRA_REASON, "retry"),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        scheduleWidgetAlarm {
            alarm.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                System.currentTimeMillis() + RETRY_DELAY_MILLIS,
                pending,
            )
        }
    }

    fun cancel(context: Context) {
        val pending = PendingIntent.getBroadcast(
            context,
            71,
            Intent(context, HomeWidgetRefreshReceiver::class.java).setAction(ACTION),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        ) ?: return
        (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pending)
        pending.cancel()
    }

    fun isRollover(intent: Intent) = intent.action == ACTION

    internal const val RETRY_DELAY_MILLIS = 15 * 60 * 1000L
}

internal fun hasHomeWidgetIds(
    addNoteIds: IntArray,
    deckPickerIds: IntArray,
    cardAnalysisIds: IntArray,
): Boolean = addNoteIds.isNotEmpty() || deckPickerIds.isNotEmpty() || cardAnalysisIds.isNotEmpty()

internal fun hasInstalledHomeWidgets(context: Context): Boolean {
    val manager = AppWidgetManager.getInstance(context)
    return hasHomeWidgetIds(
        manager.getAppWidgetIds(android.content.ComponentName(context, AddNoteWidgetProvider::class.java)),
        manager.getAppWidgetIds(android.content.ComponentName(context, DeckPickerWidgetProvider::class.java)),
        manager.getAppWidgetIds(android.content.ComponentName(context, CardAnalysisWidgetProvider::class.java)),
    )
}

internal enum class HomeWidgetRefreshDisposition { NO_WIDGETS, ALREADY_RUNNING, START }

internal fun homeWidgetRefreshDisposition(
    hasWidgets: Boolean,
    refreshInProgress: Boolean,
): HomeWidgetRefreshDisposition = when {
    !hasWidgets -> HomeWidgetRefreshDisposition.NO_WIDGETS
    refreshInProgress -> HomeWidgetRefreshDisposition.ALREADY_RUNNING
    else -> HomeWidgetRefreshDisposition.START
}

internal fun nextHomeWidgetRolloverAtMillis(nextDayAtSeconds: Long, nowMillis: Long): Long? {
    if (nextDayAtSeconds <= 0L || nextDayAtSeconds > Long.MAX_VALUE / 1000L) return null
    val nextDayAtMillis = nextDayAtSeconds * 1000L
    return nextDayAtMillis.takeIf { it > nowMillis }
}

internal fun isHomeWidgetSnapshotFresh(
    snapshotAt: String,
    nextDayAt: Long,
    now: Instant,
): Boolean = runCatching {
    val capturedAt = Instant.parse(snapshotAt)
    val age = Duration.between(capturedAt, now)
    val dayHasRolledOver = nextDayAt > 0 &&
        now.epochSecond >= nextDayAt && capturedAt.epochSecond < nextDayAt
    !dayHasRolledOver && !age.isNegative && age <= Duration.ofMinutes(30)
}.getOrDefault(false)

internal fun homeWidgetSnapshotNeedsRefresh(
    status: String?,
    snapshotAt: String,
    nextDayAt: Long,
    now: Instant,
): Boolean {
    if (status != "ready") return false
    val capturedAt = runCatching { Instant.parse(snapshotAt) }
        .getOrNull() ?: return true
    val age = Duration.between(capturedAt, now)
    val dayHasRolledOver = nextDayAt > 0 &&
        now.epochSecond >= nextDayAt && capturedAt.epochSecond < nextDayAt
    // Android may deliver updatePeriodMillis late; start refresh before the
    // displayed snapshot reaches its 30-minute freshness boundary.
    return age.isNegative || dayHasRolledOver || age >= Duration.ofMinutes(25)
}

private fun updateAnkiWidgetProvider(context: Context, provider: AppWidgetProvider) {
    val manager = AppWidgetManager.getInstance(context)
    val ids = manager.getAppWidgetIds(android.content.ComponentName(context, provider::class.java))
    provider.onUpdate(context, manager, ids)
}

private data class WidgetDeckChoice(val id: String, val name: String) {
    override fun toString() = name
}

private fun widgetDeckChoices(snapshot: JSONObject): List<WidgetDeckChoice> {
    val choices = mutableListOf<WidgetDeckChoice>()
    fun append(rows: org.json.JSONArray?) {
        if (rows == null) return
        for (index in 0 until rows.length()) {
            val deck = rows.optJSONObject(index) ?: continue
            choices += WidgetDeckChoice(deck.optString("deckId"), deck.optString("name"))
            append(deck.optJSONArray("children"))
        }
    }
    append(snapshot.optJSONArray("decks"))
    return choices
}

private fun Activity.widgetConfigurationData(widgetId: Int): Pair<JSONObject, List<WidgetDeckChoice>>? {
    if (widgetId < 0) return null
    val snapshot = AnkiHomeWidgetProvider.snapshotForConfig(this) ?: return null
    if (snapshot.optString("status") != "ready" || snapshot.optString("profileId").isBlank() ||
        !AnkiHomeWidgetProvider.snapshotFresh(snapshot)
    ) {
        return null
    }
    val choices = widgetDeckChoices(snapshot)
    if (choices.isEmpty()) return null
    return snapshot to choices
}

internal class WidgetConfigurationResumeGate {
    private var waitingForRefresh = false
    private var appWasOpened = false
    private var configurationShown = false
    private var saved = false

    fun waitForRefresh() {
        waitingForRefresh = true
    }

    fun openAnki() {
        if (waitingForRefresh) appWasOpened = true
    }

    fun onResume(snapshotReady: Boolean): Boolean {
        if (!waitingForRefresh || !appWasOpened) return false
        appWasOpened = false
        if (!snapshotReady) return false
        waitingForRefresh = false
        return true
    }

    fun showConfigurationOnce(): Boolean {
        if (waitingForRefresh || configurationShown) return false
        configurationShown = true
        return true
    }

    fun saveConfiguration() {
        saved = true
    }

    fun canReturnSuccess(): Boolean = saved

    fun isWaitingForRefresh(): Boolean = waitingForRefresh
}

private fun Activity.showWidgetConfigurationUnavailable(
    widgetId: Int,
    gate: WidgetConfigurationResumeGate,
) {
    setResult(Activity.RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
    val title = TextView(this).apply {
        text = "Open Anki to refresh deck data, then return here to finish widget setup."
        gravity = Gravity.CENTER
        setPadding(24, 24, 24, 24)
    }
    val openApp = Button(this).apply {
        text = "Open Anki"
        setOnClickListener {
            gate.openAnki()
            val open = Intent(this@showWidgetConfigurationUnavailable, MainActivity::class.java)
                .setAction("net.anki.anki_app.HOME_WIDGET_LAUNCH")
                .setData(Uri.parse("anki-widget:///$widgetId/root"))
                .putExtra(HomeWidgetLaunch.ACTION_EXTRA, HomeWidgetLaunch.ACTION_DECK_PICKER)
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            startActivity(open)
        }
    }
    setContentView(LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER
        addView(title)
        addView(openApp)
    })
}

class CardAnalysisWidgetConfigActivity : Activity() {
    private val configurationGate = WidgetConfigurationResumeGate()
    private var widgetId = -1
    private var pausedWhileWaiting = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, -1)
        setResult(Activity.RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        showConfigurationWhenReady()
    }

    override fun onPause() {
        super.onPause()
        if (configurationGate.isWaitingForRefresh()) pausedWhileWaiting = true
    }

    override fun onResume() {
        super.onResume()
        if (!pausedWhileWaiting || !configurationGate.isWaitingForRefresh()) return
        pausedWhileWaiting = false
        val data = widgetConfigurationData(widgetId)
        if (configurationGate.onResume(snapshotReady = data != null) && data != null) {
            showConfiguration(data.first, data.second)
        } else {
            showWidgetConfigurationUnavailable(widgetId, configurationGate)
        }
    }

    private fun showConfigurationWhenReady() {
        val data = widgetConfigurationData(widgetId)
        if (data == null) {
            configurationGate.waitForRefresh()
            showWidgetConfigurationUnavailable(widgetId, configurationGate)
            return
        }
        showConfiguration(data.first, data.second)
    }

    private fun showConfiguration(snapshot: JSONObject, choices: List<WidgetDeckChoice>) {
        if (!configurationGate.showConfigurationOnce()) return
        AlertDialog.Builder(this)
            .setTitle("Choose a deck for Card Analysis")
            .setItems(choices.map { it.name }.toTypedArray()) { _, index ->
                val choice = choices[index]
                val saved = AnkiHomeWidgetProvider.storedPreferences(this).edit()
                    .putLong(AnkiHomeWidgetProvider.storedDeckKey(widgetId), choice.id.toLong())
                    .putString(AnkiHomeWidgetProvider.storedProfileKey(widgetId), snapshot.optString("profileId"))
                    .commit()
                if (!saved) {
                    Toast.makeText(this, "Could not save widget configuration.", Toast.LENGTH_LONG).show()
                    finish()
                    return@setItems
                }
                configurationGate.saveConfiguration()
                val resultCode = if (configurationGate.canReturnSuccess()) Activity.RESULT_OK else Activity.RESULT_CANCELED
                setResult(resultCode, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
                CardAnalysisWidgetProvider.updateAll(this)
                finish()
            }
            .setOnCancelListener { finish() }
            .show()
    }
}

class DeckPickerWidgetConfigActivity : Activity() {
    private val configurationGate = WidgetConfigurationResumeGate()
    private var widgetId = -1
    private var pausedWhileWaiting = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, -1)
        setResult(Activity.RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        showConfigurationWhenReady()
    }

    override fun onPause() {
        super.onPause()
        if (configurationGate.isWaitingForRefresh()) pausedWhileWaiting = true
    }

    override fun onResume() {
        super.onResume()
        if (!pausedWhileWaiting || !configurationGate.isWaitingForRefresh()) return
        pausedWhileWaiting = false
        val data = widgetConfigurationData(widgetId)
        if (configurationGate.onResume(snapshotReady = data != null) && data != null) {
            showConfiguration(data.first, data.second)
        } else {
            showWidgetConfigurationUnavailable(widgetId, configurationGate)
        }
    }

    private fun showConfigurationWhenReady() {
        val data = widgetConfigurationData(widgetId)
        if (data == null) {
            configurationGate.waitForRefresh()
            showWidgetConfigurationUnavailable(widgetId, configurationGate)
            return
        }
        showConfiguration(data.first, data.second)
    }

    private fun showConfiguration(snapshot: JSONObject, choices: List<WidgetDeckChoice>) {
        if (!configurationGate.showConfigurationOnce()) return
        val prefs = AnkiHomeWidgetProvider.storedPreferences(this)
        val selected = prefs.getStringSet(
            AnkiHomeWidgetProvider.storedSelectedDecksKey(widgetId),
            emptySet(),
        )?.toMutableSet() ?: mutableSetOf()
        val checked = BooleanArray(choices.size) { choices[it].id in selected }
        setResult(Activity.RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        AlertDialog.Builder(this)
            .setTitle("Choose decks for Deck Picker")
            .setMultiChoiceItems(choices.map { it.name }.toTypedArray(), checked) { _, index, value ->
                if (value) selected.add(choices[index].id) else selected.remove(choices[index].id)
            }
            .setPositiveButton("Save") { _, _ ->
                val saved = prefs.edit()
                    .putStringSet(AnkiHomeWidgetProvider.storedSelectedDecksKey(widgetId), selected)
                    .putString(AnkiHomeWidgetProvider.storedProfileKey(widgetId), snapshot.optString("profileId"))
                    .commit()
                if (!saved) {
                    Toast.makeText(this, "Could not save widget configuration.", Toast.LENGTH_LONG).show()
                    finish()
                    return@setPositiveButton
                }
                configurationGate.saveConfiguration()
                val resultCode = if (configurationGate.canReturnSuccess()) Activity.RESULT_OK else Activity.RESULT_CANCELED
                setResult(resultCode, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
                DeckPickerWidgetProvider.updateAll(this)
                finish()
            }
            .setNegativeButton("Cancel") { _, _ -> finish() }
            .setOnCancelListener { finish() }
            .show()
    }
}
