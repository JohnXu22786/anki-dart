/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.app.Activity
import android.content.Context
import android.graphics.Color
import android.os.Handler
import android.os.Looper
import android.print.PrintAttributes
import android.print.PrintJob
import android.print.PrintManager
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebViewClient
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

/** Android PrintManager adapter for the Flutter Core statistics report. */
internal class StatisticsPrintBridge(private val activity: Activity) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val activeViews = mutableMapOf<String, WebView>()
    private val activeJobs = mutableMapOf<String, PrintJob>()

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "printReport") {
            result.notImplemented()
            return
        }
        val args = call.arguments as? Map<*, *> ?: run {
            result.error("invalid_arguments", "Missing statistics report", null)
            return
        }
        val jobName = args["jobName"] as? String
        val html = args["html"] as? String
        if (jobName.isNullOrBlank() || jobName.length > 128 ||
            html.isNullOrBlank() || html.length > MAX_HTML_CHARACTERS
        ) {
            result.error("invalid_arguments", "Invalid statistics report", null)
            return
        }
        if (activeViews.isNotEmpty() ||
            activeJobs.values.any { it.isQueued || it.isStarted }
        ) {
            result.error("print_in_progress", "A statistics print is already active", null)
            return
        }

        val printManager = activity.getSystemService(Context.PRINT_SERVICE) as? PrintManager
            ?: run {
                result.error("print_unavailable", "Android printing is unavailable", null)
                return
            }
        val jobKey = UUID.randomUUID().toString()
        val webView = WebView(activity).apply {
            setBackgroundColor(Color.WHITE)
            settings.javaScriptEnabled = false
            settings.domStorageEnabled = false
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
            isFocusable = false
            isClickable = false
        }
        activeViews[jobKey] = webView
        try {
            val content = activity.findViewById<ViewGroup>(android.R.id.content)
                ?: error("Android content root is unavailable")
            addPrintViewBehindFlutterContent(content, webView)
        } catch (error: Throwable) {
            dispose(jobKey)
            result.error("print_unavailable", error.message, null)
            return
        }

        var printStarted = false
        webView.webViewClient = object : WebViewClient() {
            override fun onReceivedError(
                view: WebView,
                request: WebResourceRequest,
                error: WebResourceError,
            ) {
                if (!request.isForMainFrame || printStarted) return
                dispose(jobKey)
                result.error("report_load_failed", error.description.toString(), null)
            }

            override fun onPageFinished(view: WebView, url: String?) {
                if (printStarted || activity.isFinishing || activity.isDestroyed) return
                printStarted = true
                try {
                    val job = printManager.print(
                        jobName,
                        view.createPrintDocumentAdapter(jobName),
                        PrintAttributes.Builder().build(),
                    )
                    activeJobs[jobKey] = job
                    result.success(null)
                    watchJob(jobKey)
                } catch (error: Throwable) {
                    dispose(jobKey)
                    result.error("print_failed", error.message, null)
                }
            }
        }
        webView.loadDataWithBaseURL(
            "https://anki.invalid/",
            html,
            "text/html",
            "UTF-8",
            null,
        )
    }

    fun dispose() {
        mainHandler.removeCallbacksAndMessages(null)
        activeJobs.clear()
        activeViews.keys.toList().forEach(::dispose)
    }

    private fun watchJob(key: String) {
        val job = activeJobs[key] ?: return
        if (job.isCompleted || job.isCancelled || job.isFailed) {
            dispose(key)
        } else {
            mainHandler.postDelayed({ watchJob(key) }, POLL_INTERVAL_MS)
        }
    }

    private fun dispose(key: String) {
        mainHandler.removeCallbacksAndMessages(null)
        activeJobs.remove(key)
        activeViews.remove(key)?.let { webView ->
            (webView.parent as? ViewGroup)?.removeView(webView)
            webView.stopLoading()
            webView.destroy()
        }
    }

    private companion object {
        const val MAX_HTML_CHARACTERS = 2 * 1024 * 1024
        const val POLL_INTERVAL_MS = 1000L
    }
}

internal fun addPrintViewBehindFlutterContent(content: ViewGroup, webView: WebView) {
    content.addView(
        webView,
        0,
        ViewGroup.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT,
        ),
    )
}
