/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

package net.anki.anki_app

import android.appwidget.AppWidgetManager
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class HomeWidgetProviderManifestTest {
    @Test
    fun allWidgetProvidersAndConfigurationActivitiesArePackaged() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val providers = AppWidgetManager.getInstance(context)
            .getInstalledProvidersForPackage(context.packageName, null)
            .associateBy { it.provider.className }

        val expected = mapOf(
            "net.anki.anki_app.AddNoteWidgetProvider" to null,
            "net.anki.anki_app.DeckPickerWidgetProvider" to
                "net.anki.anki_app.DeckPickerWidgetConfigActivity",
            "net.anki.anki_app.CardAnalysisWidgetProvider" to
                "net.anki.anki_app.CardAnalysisWidgetConfigActivity",
        )
        expected.forEach { (providerName, configActivity) ->
            val info = providers[providerName]
            assertNotNull("Missing app widget provider $providerName", info)
            assertEquals(configActivity, info?.configure?.className)
            assertTrue(info!!.minWidth > 0)
            assertTrue(info.minHeight > 0)
        }

        val refreshReceiver = context.packageManager.getReceiverInfo(
            android.content.ComponentName(context, HomeWidgetRefreshReceiver::class.java),
            0,
        )
        assertNotNull(refreshReceiver)

        val refreshService = context.packageManager.getServiceInfo(
            android.content.ComponentName(context, HomeWidgetRefreshJobService::class.java),
            0,
        )
        assertNotNull(refreshService)
        assertEquals("android.permission.BIND_JOB_SERVICE", refreshService.permission)
    }
}
