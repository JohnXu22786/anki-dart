/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import android.widget.FrameLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertSame
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class StatisticsPrintBridgeTest {
    @Test
    fun printWebViewIsAttachedBehindFlutterContent() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        InstrumentationRegistry.getInstrumentation().runOnMainSync {
            val context = InstrumentationRegistry.getInstrumentation().targetContext
            val content = FrameLayout(context)
            val flutterContent = View(context)
            val webView = WebView(context)
            content.addView(
                flutterContent,
                ViewGroup.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.MATCH_PARENT,
                ),
            )

            addPrintViewBehindFlutterContent(content, webView)

            assertSame(webView, content.getChildAt(0))
            assertSame(flutterContent, content.getChildAt(1))
            content.removeView(webView)
            webView.destroy()
        }
    }
}
