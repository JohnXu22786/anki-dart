/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

/** Broadcast entry point only hands refresh work to JobScheduler. */
class HomeWidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (!HomeWidgetDayRollover.isRollover(intent) && intent.action != ACTION_REFRESH) return
        when (
            homeWidgetRefreshDisposition(
                hasInstalledHomeWidgets(context),
                HomeWidgetRefreshJobService.isRefreshInProgress(),
            )
        ) {
            HomeWidgetRefreshDisposition.NO_WIDGETS -> {
                HomeWidgetDayRollover.cancel(context)
                HomeWidgetRefreshJobService.cancel(context)
                return
            }
            HomeWidgetRefreshDisposition.ALREADY_RUNNING -> return
            HomeWidgetRefreshDisposition.START -> Unit
        }
        HomeWidgetRefreshJobService.enqueue(
            context.applicationContext,
            intent.getStringExtra(EXTRA_REASON) ?: "day-rollover",
        )
    }

    companion object {
        private const val ACTION_REFRESH = "net.anki.anki_app.HOME_WIDGET_REFRESH"
        const val EXTRA_REASON = "refreshReason"

        fun request(context: Context, reason: String) {
            if (!hasInstalledHomeWidgets(context)) {
                HomeWidgetDayRollover.cancel(context)
                HomeWidgetRefreshJobService.cancel(context)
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

/** Keeps Core/Flutter refresh work inside a scheduled job, outside receiver time limits. */
class HomeWidgetRefreshJobService : JobService() {
    private var activeRefresh: RefreshExecution? = null

    override fun onStartJob(params: JobParameters): Boolean {
        if (!hasInstalledHomeWidgets(this)) {
            HomeWidgetDayRollover.cancel(this)
            return false
        }
        if (!refreshInProgress.compareAndSet(false, true)) {
            HomeWidgetDayRollover.scheduleRetry(this)
            return false
        }
        val execution = RefreshExecution(this, params)
        activeRefresh = execution
        // Return from onStartJob before Flutter initialization or a Core callback.
        Handler(Looper.getMainLooper()).post { execution.start() }
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        val execution = activeRefresh
        activeRefresh = null
        execution?.stop()
        val widgetsRemain = hasInstalledHomeWidgets(this)
        if (!widgetsRemain) HomeWidgetDayRollover.cancel(this)
        return widgetsRemain
    }

    private fun clearExecution(execution: RefreshExecution) {
        if (activeRefresh === execution) activeRefresh = null
        refreshInProgress.set(false)
    }

    private class RefreshExecution(
        private val service: HomeWidgetRefreshJobService,
        private val parameters: JobParameters,
    ) {
        private val finishGate = HomeWidgetRefreshFinishGate()
        private val handler = Handler(Looper.getMainLooper())
        private var engine: FlutterEngine? = null

        fun start() {
            if (finishGate.isFinished()) return
            handler.postDelayed(timeout, CALLBACK_TIMEOUT_MILLIS)
            val appContext = service.applicationContext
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
                            snapshotSaved = snapshot != null &&
                                saveHomeWidgetSnapshot(appContext, snapshot)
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

        fun stop() {
            if (!finishGate.claimFinish()) return
            cleanup()
        }

        private val timeout = Runnable {
            Log.w(TAG, "Widget refresh job timed out")
            finish(false)
        }

        private fun finish(saved: Boolean) {
            if (!finishGate.claimFinish()) return
            if (!saved) HomeWidgetDayRollover.scheduleRetry(service)
            cleanup()
            service.jobFinished(parameters, false)
        }

        private fun cleanup() {
            handler.removeCallbacksAndMessages(null)
            engine?.destroy()
            engine = null
            service.clearExecution(this)
        }
    }

    companion object {
        private const val TAG = "HomeWidgetRefreshJob"
        private const val JOB_ID = 9015
        private const val REFRESH_METHOD = "refreshHomeWidgetSnapshot"
        private const val BACKGROUND_CHANNEL = "net.anki/android_home_widgets_background"
        private const val CALLBACK_TIMEOUT_MILLIS = 2 * 60 * 1000L
        private val refreshInProgress = AtomicBoolean(false)

        fun enqueue(context: Context, reason: String): Boolean {
            if (!hasInstalledHomeWidgets(context)) {
                cancel(context)
                return false
            }
            if (refreshInProgress.get()) return true
            val scheduler = context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler
            if (scheduler.getPendingJob(JOB_ID) != null) return true
            val job = JobInfo.Builder(
                JOB_ID,
                ComponentName(context, HomeWidgetRefreshJobService::class.java),
            )
                .setMinimumLatency(0L)
                .setExtras(android.os.PersistableBundle().apply {
                    putString(HomeWidgetRefreshReceiver.EXTRA_REASON, reason)
                })
                .build()
            if (scheduler.schedule(job) != JobScheduler.RESULT_SUCCESS) {
                HomeWidgetDayRollover.scheduleRetry(context)
                return false
            }
            return true
        }

        fun cancel(context: Context) {
            (context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler)
                .cancel(JOB_ID)
        }

        fun isRefreshInProgress(): Boolean = refreshInProgress.get()
    }
}

internal class HomeWidgetRefreshFinishGate {
    private val finished = AtomicBoolean(false)

    fun claimFinish(): Boolean = finished.compareAndSet(false, true)

    fun isFinished(): Boolean = finished.get()
}
