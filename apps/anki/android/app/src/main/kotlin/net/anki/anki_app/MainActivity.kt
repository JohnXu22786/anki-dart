/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.content.Intent
import android.os.Bundle
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var shortcutChannel: MethodChannel? = null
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
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        shortcutChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .also { channel -> channel.setMethodCallHandler(::handleShortcutCall) }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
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
                    intent.removeExtra(ReviewDeckIntentContract.EXTRA_DECK_ID)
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

    private fun handleShortcutCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isPinSupported" -> result.success(shortcutBridge.isPinSupported())
            "requestPin" -> result.success(shortcutBridge.requestPin(call.arguments))
            "takePendingReviewDeckLaunch" -> {
                val deckId = reviewDeckLaunchState.takePending()
                    ?: reviewDeckIdFrom(intent)?.toString()
                if (intent?.action == Intent.ACTION_VIEW &&
                    intent?.hasExtra(ReviewDeckIntentContract.EXTRA_DECK_ID) == true
                ) {
                    intent?.removeExtra(ReviewDeckIntentContract.EXTRA_DECK_ID)
                }
                result.success(deckId)
            }
            else -> result.notImplemented()
        }
    }

    private fun reviewDeckIdFrom(intent: Intent?): Long? {
        if (intent == null) return null
        return ReviewDeckIntentContract.deckId(
            intent.action,
            intent.hasExtra(ReviewDeckIntentContract.EXTRA_DECK_ID),
            intent.getLongExtra(ReviewDeckIntentContract.EXTRA_DECK_ID, 0L),
        )
    }

    companion object {
        private const val CHANNEL = "net.anki/shortcuts"
        private const val REVIEW_DECK_LAUNCH_METHOD = "reviewDeckLaunch"
    }
}
