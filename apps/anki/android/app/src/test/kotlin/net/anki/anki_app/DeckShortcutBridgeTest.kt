/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant

class DeckShortcutBridgeTest {
    @Test
    fun rolloverWindowAndAlarmRejections() {
        assertEquals(600_000L, WIDGET_ROLLOVER_WINDOW_MS)
        var calls = 0
        assertTrue(scheduleWidgetAlarm { calls++ })
        assertEquals(1, calls)
        assertFalse(scheduleWidgetAlarm { throw SecurityException("too many alarms") })
        assertFalse(scheduleWidgetAlarm { throw IllegalStateException("alarm quota") })
    }

    @Test
    fun widgetLaunchIdentityMatchesTargetAndProfile() {
        val action = HomeWidgetLaunch.ACTION_DECK_OPTIONS
        assertTrue(HomeWidgetLaunch.validTarget("root", HomeWidgetLaunch.ACTION_DECK_PICKER, null, null, false))
        assertTrue(HomeWidgetLaunch.validTarget("deck-0-42", action, 42L, "default", true))
        assertFalse(HomeWidgetLaunch.validTarget("deck-0-42", action, 43L, "default", true))
        assertFalse(HomeWidgetLaunch.validTarget("deck-0-42", action, 42L, 42, true))
        assertFalse(HomeWidgetLaunch.validTarget("deck-0-42", action, 42L, null, true))
    }

    @Test
    fun requestPreservesWideDeckIdAndBothLabels() {
        val platform = FakePlatform(supported = true, requestAccepted = true)
        val bridge = DeckShortcutBridge(platform)
        val arguments = mapOf(
            "deckId" to "9007199254740995",
            "isNormalDeck" to true,
            "shortLabel" to "Algebra",
            "longLabel" to "Science::Math::Algebra",
        )

        assertEquals(mapOf("status" to "requested"), bridge.requestPin(arguments))
        assertEquals(
            DeckShortcutRequest(
                9007199254740995L,
                "Algebra",
                "Science::Math::Algebra",
            ),
            platform.request,
        )
    }

    @Test
    fun unsupportedHostDoesNotRequestPin() {
        val platform = FakePlatform(supported = false, requestAccepted = true)
        val result = DeckShortcutBridge(platform).requestPin(validArguments())

        assertEquals(mapOf("status" to "unsupported"), result)
        assertNull(platform.request)
    }

    @Test
    fun rejectedAndInvalidRequestsReturnFailures() {
        val platform = FakePlatform(supported = true, requestAccepted = false)
        val bridge = DeckShortcutBridge(platform)

        assertEquals("failed", bridge.requestPin(validArguments())["status"])
        assertEquals("failed", bridge.requestPin(validArguments("01"))["status"])
        assertEquals("failed", bridge.requestPin(validArguments().plus("isNormalDeck" to false))["status"])
        assertEquals(1, platform.calls)
    }

    @Test
    fun capabilityReflectsPlatformSupport() {
        assertTrue(DeckShortcutBridge(FakePlatform(true, true)).isPinSupported())
        assertFalse(DeckShortcutBridge(FakePlatform(false, true)).isPinSupported())
    }

    @Test
    fun externalViewIntentConsumesTheExactDeckId() {
        val exactId = Long.MIN_VALUE
        for (invalid in listOf(null, "42", 42, false)) {
            assertNull(ReviewDeckIntentContract.deckId(ReviewDeckIntentContract.ACTION_VIEW, true, invalid))
        }

        assertEquals(
            exactId,
            ReviewDeckIntentContract.deckId(
                ReviewDeckIntentContract.ACTION_VIEW,
                hasDeckId = true,
                value = exactId,
            ),
        )
        assertNull(
            ReviewDeckIntentContract.deckId(
                "android.intent.action.MAIN",
                hasDeckId = true,
                value = exactId,
            ),
        )
        assertNull(
            ReviewDeckIntentContract.deckId(
                ReviewDeckIntentContract.ACTION_VIEW,
                hasDeckId = false,
                value = exactId,
            ),
        )
    }

    @Test
    fun newerWarmLaunchReplacesPendingColdStart() {
        val launches = ReviewDeckLaunchState()
        launches.rememberColdStart(11L)

        val firstWarmGeneration = launches.beginWarmLaunch(
            22L,
            canDeliverImmediately = true,
        )
        launches.beginWarmLaunch(
            33L,
            canDeliverImmediately = false,
        )
        launches.rememberDeliveryFailure(22L, firstWarmGeneration)

        assertEquals("33", launches.takePending())
        assertNull(launches.takePending())
    }

    @Test
    fun failedHomeWidgetRefreshCanReplaceCachedReadySnapshot() {
        assertTrue(
            isValidHomeWidgetSnapshot(
                mapOf(
                    "status" to "ready",
                    "profileId" to "p_12345678",
                    "snapshotAt" to "2026-12-08T12:00:00Z",
                    "decks" to emptyList<Any>(),
                ),
            ),
        )
        assertTrue(
            isValidHomeWidgetSnapshot(
                mapOf("status" to "refresh-needed", "reason" to "core-read-failed"),
            ),
        )
        assertTrue(
            isValidHomeWidgetSnapshot(
                mapOf("status" to "unavailable", "reason" to "no-active-profile"),
            ),
        )
        assertFalse(isValidHomeWidgetSnapshot(mapOf("status" to "mystery")))
        assertFalse(isValidHomeWidgetSnapshot(mapOf("status" to "refresh-needed")))
    }

    @Test
    fun homeWidgetRefreshSchedulesTheNextFutureCoreDayAndRetry() {
        assertEquals(20_000L, nextHomeWidgetRolloverAtMillis(20L, 19_999L))
        assertNull(nextHomeWidgetRolloverAtMillis(20L, 20_000L))
        assertNull(nextHomeWidgetRolloverAtMillis(0L, 0L))
        assertEquals(15 * 60 * 1000L, HomeWidgetDayRollover.RETRY_DELAY_MILLIS)
    }

    @Test
    fun utcWidgetSnapshotInstantRemainsFreshAndInvalidLocalTimesAreRejected() {
        val now = Instant.parse("2026-12-08T12:20:00Z")
        assertTrue(isHomeWidgetSnapshotFresh("2026-12-08T12:00:00Z", 0L, now))
        assertFalse(isHomeWidgetSnapshotFresh("2026-12-08T11:49:00Z", 0L, now))
        assertFalse(isHomeWidgetSnapshotFresh("2026-12-08T12:00:00", 0L, now))
    }

    @Test
    fun expiredWidgetSnapshotRequestsFreshCoreDataOnProviderUpdate() {
        assertFalse(
            homeWidgetSnapshotNeedsRefresh(
                "ready",
                "2026-12-08T12:00:00Z",
                0L,
                Instant.parse("2026-12-08T12:20:00Z"),
            ),
        )
        assertFalse(
            homeWidgetSnapshotNeedsRefresh(
                "ready",
                "2026-12-08T12:00:00Z",
                0L,
                Instant.parse("2026-12-08T12:24:00Z"),
            ),
        )
        assertTrue(
            homeWidgetSnapshotNeedsRefresh(
                "ready",
                "2026-12-08T12:00:00Z",
                0L,
                Instant.parse("2026-12-08T12:25:00Z"),
            ),
        )
        assertTrue(
            homeWidgetSnapshotNeedsRefresh(
                "ready",
                "2026-12-08T23:55:00Z",
                Instant.parse("2026-12-09T00:00:00Z").epochSecond,
                Instant.parse("2026-12-09T00:01:00Z"),
            ),
        )
        assertTrue(
            homeWidgetSnapshotNeedsRefresh(
                "ready",
                "invalid-timestamp",
                0L,
                Instant.parse("2026-12-08T12:20:00Z"),
            ),
        )
        assertFalse(
            homeWidgetSnapshotNeedsRefresh(
                "refresh-needed",
                "2026-12-08T12:00:00Z",
                0L,
                Instant.parse("2026-12-08T12:20:00Z"),
            ),
        )
        assertFalse(
            homeWidgetSnapshotNeedsRefresh(
                null,
                "",
                0L,
                Instant.parse("2026-12-08T12:20:00Z"),
            ),
        )
    }

    @Test
    fun widgetCountGatesRefreshAndRolloverAcrossAllProviderTypes() {
        assertFalse(hasHomeWidgetIds(intArrayOf(), intArrayOf(), intArrayOf()))
        assertEquals(
            HomeWidgetRefreshDisposition.NO_WIDGETS,
            homeWidgetRefreshDisposition(hasWidgets = false, refreshInProgress = false),
        )
        assertEquals(
            HomeWidgetRefreshDisposition.START,
            homeWidgetRefreshDisposition(hasWidgets = true, refreshInProgress = false),
        )
        assertEquals(
            HomeWidgetRefreshDisposition.ALREADY_RUNNING,
            homeWidgetRefreshDisposition(hasWidgets = true, refreshInProgress = true),
        )

        assertTrue(hasHomeWidgetIds(intArrayOf(7), intArrayOf(), intArrayOf()))
        assertTrue(hasHomeWidgetIds(intArrayOf(), intArrayOf(8), intArrayOf()))
        assertTrue(hasHomeWidgetIds(intArrayOf(), intArrayOf(), intArrayOf(9)))
        assertTrue(hasHomeWidgetIds(intArrayOf(7), intArrayOf(8), intArrayOf(9)))
        assertFalse(hasHomeWidgetIds(intArrayOf(), intArrayOf(), intArrayOf()))
    }

    @Test
    fun widgetRefreshJobIgnoresLateCallbacksAfterStopOrTimeout() {
        val gate = HomeWidgetRefreshFinishGate()

        assertFalse(gate.isFinished())
        assertTrue(gate.claimFinish())
        assertTrue(gate.isFinished())
        assertFalse(gate.claimFinish())
        assertFalse(gate.claimFinish())
    }

    @Test
    fun widgetConfigurationWaitsForRefreshAndSucceedsOnlyAfterSaving() {
        val gate = WidgetConfigurationResumeGate()
        gate.waitForRefresh()
        assertFalse(gate.canReturnSuccess())
        assertFalse(gate.showConfigurationOnce())
        assertFalse(gate.onResume(snapshotReady = true))

        gate.openAnki()
        assertFalse(gate.onResume(snapshotReady = false))
        gate.openAnki()
        assertTrue(gate.onResume(snapshotReady = true))
        assertTrue(gate.showConfigurationOnce())
        assertFalse(gate.showConfigurationOnce())
        assertFalse(gate.canReturnSuccess())
        gate.saveConfiguration()
        assertTrue(gate.canReturnSuccess())
    }

    private fun validArguments(deckId: String = "42") = mapOf(
        "deckId" to deckId,
        "isNormalDeck" to true,
        "shortLabel" to "Math",
        "longLabel" to "Science::Math",
    )

    private class FakePlatform(
        private val supported: Boolean,
        private val requestAccepted: Boolean,
    ) : DeckShortcutPlatform {
        var request: DeckShortcutRequest? = null
        var calls = 0

        override fun isPinSupported() = supported

        override fun requestPin(request: DeckShortcutRequest): Boolean {
            calls++
            this.request = request
            return requestAccepted
        }
    }
}
