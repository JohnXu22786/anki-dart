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

class DeckShortcutBridgeTest {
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
