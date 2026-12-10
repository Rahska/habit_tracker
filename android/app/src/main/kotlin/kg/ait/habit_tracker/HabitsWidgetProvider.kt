package kg.ait.habit_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Виджет «Привычки на сегодня» на главном экране Android.
 *
 * Данные присылает Flutter через MethodChannel (см. MainActivity).
 * Виджет хранит их у себя, поэтому работает, даже когда приложение
 * закрыто. Если наступил новый день, отметки сбрасываются сами.
 */
class HabitsWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context))
        }
    }

    companion object {
        private const val PREFS = "habits_widget"

        fun save(context: Context, date: String, names: List<String>, done: List<Boolean>) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("date", date)
                .putString("names", JSONArray(names).toString())
                .putString("done", JSONArray(done).toString())
                .apply()
        }

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, HabitsWidgetProvider::class.java),
            )
            for (id in ids) {
                manager.updateAppWidget(id, buildViews(context))
            }
        }

        private fun today(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        private fun buildViews(context: Context): RemoteViews {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val names = JSONArray(prefs.getString("names", "[]"))
            val doneFlags = JSONArray(prefs.getString("done", "[]"))
            val sameDay = prefs.getString("date", "") == today()

            val pending = mutableListOf<String>()
            val finished = mutableListOf<String>()
            for (i in 0 until names.length()) {
                val name = names.getString(i)
                if (sameDay && doneFlags.optBoolean(i, false)) {
                    finished.add("✓ $name")
                } else {
                    pending.add("○ $name")
                }
            }
            val total = names.length()
            val title = when {
                total == 0 -> context.getString(R.string.widget_empty)
                pending.isEmpty() -> "Все привычки выполнены 🎉"
                else -> "Сегодня: ${finished.size} из $total"
            }

            val views = RemoteViews(context.packageName, R.layout.habits_widget)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(
                R.id.widget_list,
                if (total == 0) context.getString(R.string.widget_hint)
                else (pending + finished).joinToString("\n"),
            )

            // Нажатие на виджет открывает приложение.
            val intent = Intent(context, MainActivity::class.java)
            val openApp = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, openApp)
            return views
        }
    }
}
