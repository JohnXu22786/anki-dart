/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

/** Runs Core widget refreshes away from Android's broadcast thread. */
class HomeWidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (!HomeWidgetDayRollover.isRollover(intent) && intent.action != ACTION_REFRESH) return
        when (
            homeWidgetRefreshDisposition(
                hasInstalledHomeWidgets(context),
                refreshInProgress.get(),
            )
        ) {
            HomeWidgetRefreshDisposition.NO_WIDGETS -> {
                HomeWidgetDayRollover.cancel(context)
                return
            }
            HomeWidgetRefreshDisposition.ALREADY_RUNNING -> {
                HomeWidgetDayRollover.scheduleRetry(context.applicationContext)
                return
            }
            HomeWidgetRefreshDisposition.START -> Unit
        }
        val pendingResult = goAsync()
        if (!refreshInProgress.compareAndSet(false, true)) {
            HomeWidgetDayRollover.scheduleRetry(context.applicationContext)
            pendingResult.finish()
            return
        }

        val appContext = context.applicationContext
        val wakeLock = (appContext.getSystemService(Context.POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Anki:HomeWidgetRefresh")
        wakeLock.acquire(CALLBACK_TIMEOUT_MILLIS + 5_000L)
        val completed = AtomicBoolean(false)
        var engine: FlutterEngine? = null
        val handler = Handler(Looper.getMainLooper())
        fun finish(saved: Boolean) {
            if (!completed.compareAndSet(false, true)) return
            handler.removeCallbacksAndMessages(null)
            if (!saved) HomeWidgetDayRollover.scheduleRetry(appContext)
            engine?.destroy()
            if (wakeLock.isHeld) wakeLock.release()
            refreshInProgress.set(false)
            pendingResult.finish()
        }

        val timeout = Runnable {
            Log.w(TAG, "Widget refresh timed out")
            finish(false)
        }
        handler.postDelayed(timeout, CALLBACK_TIMEOUT_MILLIS)

        val liveChannel = MainActivity.homeWidgetRefreshChannel
        if (liveChannel != null) {
            liveChannel.invokeMethod(
                REFRESH_METHOD,
                null,
                object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        val snapshot = result as? Map<*, *>
                        finish(snapshot != null && saveHomeWidgetSnapshot(appContext, snapshot))
                    }

                    override fun error(code: String, message: String?, details: Any?) {
                        Log.w(TAG, "Foreground widget refresh failed: $message")
                        finish(false)
                    }

                    override fun notImplemented() = finish(false)
                },
            )
            return
        }

        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(appContext)
            loader.ensureInitializationComplete(appContext, null)
            engine = FlutterEngine(appContext)
            io.flutter.plugins.GeneratedPluginRegistrant.registerWith(engine!!)
            val channel = MethodChannel(
                engine!!.dartExecutor.binaryMessenger,
                BACKGROUND_CHANNEL,
            )
            var snapshotSaved = false
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "publishSnapshot" -> {
                        val snapshot = call.arguments as? Map<*, *>
                        snapshotSaved = snapshot != null && saveHomeWidgetSnapshot(appContext, snapshot)
                        result.success(snapshotSaved)
                    }
                    "complete" -> {
                        result.success(null)
                        finish(snapshotSaved)
                    }
                    else -> result.notImplemented()
                }
            }
            engine!!.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    loader.findAppBundlePath(),
                    "package:anki_app/android_home_widgets.dart",
                    "androidHomeWidgetBackgroundMain",
                ),
            )
        } catch (error: Throwable) {
            Log.e(TAG, "Headless widget refresh startup failed", error)
            finish(false)
        }
    }

    companion object {
        private const val TAG = "HomeWidgetRefresh"
        private const val ACTION_REFRESH = "net.anki.anki_app.HOME_WIDGET_REFRESH"
        private const val REFRESH_METHOD = "refreshHomeWidgetSnapshot"
        private const val BACKGROUND_CHANNEL = "net.anki/android_home_widgets_background"
        private const val CALLBACK_TIMEOUT_MILLIS = 25_000L
        private val refreshInProgress = AtomicBoolean(false)
        const val EXTRA_REASON = "refreshReason"

        fun request(context: Context, reason: String) {
            if (!hasInstalledHomeWidgets(context)) {
                HomeWidgetDayRollover.cancel(context)
                return
            }
            context.sendBroadcast(
                Intent(context, HomeWidgetRefreshReceiver::class.java)
                    .setAction(ACTION_REFRESH)
                    .putExtra(EXTRA_REASON, reason),
            )
        }
    }
}
