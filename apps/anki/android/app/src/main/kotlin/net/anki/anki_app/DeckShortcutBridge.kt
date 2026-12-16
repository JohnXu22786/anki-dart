/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

internal data class DeckShortcutRequest(
    val deckId: Long,
    val shortLabel: String,
    val longLabel: String,
) {
    companion object {
        private val canonicalLong = Regex("(0|-?[1-9][0-9]*)")

        fun fromArguments(arguments: Any?): DeckShortcutRequest? {
            val values = arguments as? Map<*, *> ?: return null
            val id = values["deckId"] as? String ?: return null
            if (!canonicalLong.matches(id)) return null
            val deckId = id.toLongOrNull() ?: return null
            if (values["isNormalDeck"] != true) return null
            val shortLabel = values["shortLabel"] as? String ?: return null
            val longLabel = values["longLabel"] as? String ?: return null
            return DeckShortcutRequest(deckId, shortLabel, longLabel)
        }
    }
}

internal interface DeckShortcutPlatform {
    fun isPinSupported(): Boolean
    fun requestPin(request: DeckShortcutRequest): Boolean
}

internal object ReviewDeckIntentContract {
    const val ACTION_VIEW = "android.intent.action.VIEW"
    const val EXTRA_DECK_ID = "deckId"

    fun deckId(action: String?, hasDeckId: Boolean, value: Any?): Long? =
        (value as? Long)?.takeIf { action == ACTION_VIEW && hasDeckId }
}

internal class ReviewDeckLaunchState {
    private var generation = 0L
    private var pendingDeckId: String? = null

    fun rememberColdStart(deckId: Long?) {
        generation++
        pendingDeckId = deckId?.toString()
    }

    fun beginWarmLaunch(deckId: Long, canDeliverImmediately: Boolean): Long {
        generation++
        pendingDeckId = if (canDeliverImmediately) null else deckId.toString()
        return generation
    }

    fun rememberDeliveryFailure(deckId: Long, launchGeneration: Long) {
        if (generation == launchGeneration) pendingDeckId = deckId.toString()
    }

    fun takePending(): String? = pendingDeckId.also { pendingDeckId = null }
}

internal class DeckShortcutBridge(private val platform: DeckShortcutPlatform) {
    fun isPinSupported(): Boolean = platform.isPinSupported()

    fun requestPin(arguments: Any?): Map<String, String> {
        val request = DeckShortcutRequest.fromArguments(arguments)
            ?: return failed("Invalid deck shortcut request.")
        return try {
            if (!platform.isPinSupported()) {
                mapOf("status" to "unsupported")
            } else if (platform.requestPin(request)) {
                // Android accepted the request to show confirmation. The user
                // may still cancel and the shortcut is not yet pinned.
                mapOf("status" to "requested")
            } else {
                failed("Android did not accept the pinned-shortcut request.")
            }
        } catch (error: Exception) {
            failed(error.message ?: error.javaClass.simpleName)
        }
    }

    private fun failed(message: String) = mapOf("status" to "failed", "error" to message)
}
