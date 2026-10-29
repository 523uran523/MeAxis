package com.meaxis.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class MeAxisWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            appWidgetManager.updateAppWidget(appWidgetId, buildRemoteViews(context))
        }
    }

    private fun buildRemoteViews(context: Context): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.meaxis_widget)
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        views.setTextViewText(
            R.id.widget_title,
            prefs.getString(KEY_TITLE, null) ?: "MeAxis"
        )
        views.setTextViewText(
            R.id.widget_progress,
            prefs.getString(KEY_PROGRESS, null) ?: "0.00"
        )
        views.setTextViewText(
            R.id.widget_subtitle,
            prefs.getString(KEY_SUBTITLE, null) ?: "Откройте MeAxis"
        )

        val launch = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
            ?.apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP }
        if (launch != null) {
            val pending = PendingIntent.getActivity(
                context,
                0,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_title, pending)
            views.setOnClickPendingIntent(R.id.widget_progress, pending)
            views.setOnClickPendingIntent(R.id.widget_subtitle, pending)
        }
        return views
    }

    companion object {
        private const val PREFS_NAME = "HomeWidgetPreferences"
        private const val KEY_TITLE = "widget_title"
        private const val KEY_PROGRESS = "widget_progress"
        private const val KEY_SUBTITLE = "widget_subtitle"
    }
}
