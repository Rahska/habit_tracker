package kg.ait.habit_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Виджет «Привычки на сегодня» на главном экране Android.
 *
 * - Данные присылает Flutter через MethodChannel (см. MainActivity).
 * - Нажатие на строку отмечает привычку прямо в виджете. Отметка
 *   запоминается в «marks», и при следующем открытии приложения
 *   Flutter переносит её в базу данных.
 * - Если наступил новый день, отметки сбрасываются сами.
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

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TOGGLE) {
            toggle(context, intent.getIntExtra(EXTRA_INDEX, -1))
            refresh(context)
        }
    }

    companion object {
        private const val PREFS = "habits_widget"
        private const val ACTION_TOGGLE = "kg.ait.habit_tracker.TOGGLE_HABIT"
        private const val EXTRA_INDEX = "index"

        /** Строки виджета: в нём помещается до 8 привычек. */
        private val ROWS = intArrayOf(
            R.id.row_0, R.id.row_1, R.id.row_2, R.id.row_3,
            R.id.row_4, R.id.row_5, R.id.row_6, R.id.row_7,
        )

        private fun prefs(context: Context): SharedPreferences =
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        private fun today(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        /** Данные из Flutter. Отметки из виджета, которые приложение ещё не забрало, важнее. */
        fun save(
            context: Context,
            date: String,
            ids: List<Long>,
            names: List<String>,
            done: List<Boolean>,
        ) {
            val prefs = prefs(context)
            val doneFlags = JSONArray(done)
            if (prefs.getString("marks_date", "") == date) {
                val marks = JSONObject(prefs.getString("marks", "{}") ?: "{}")
                ids.forEachIndexed { i, id ->
                    val key = id.toString()
                    if (marks.has(key)) doneFlags.put(i, marks.getBoolean(key))
                }
            }
            prefs.edit()
                .putString("date", date)
                .putString("ids", JSONArray(ids).toString())
                .putString("names", JSONArray(names).toString())
                .putString("done", doneFlags.toString())
                .apply()
        }

        /** Отдаёт Flutter отметки, сделанные в виджете за сегодня, и очищает их. */
        fun takeMarks(context: Context): Map<String, Boolean> {
            val prefs = prefs(context)
            val result = HashMap<String, Boolean>()
            if (prefs.getString("marks_date", "") == today()) {
                val marks = JSONObject(prefs.getString("marks", "{}") ?: "{}")
                for (key in marks.keys()) result[key] = marks.getBoolean(key)
            }
            prefs.edit().remove("marks").remove("marks_date").apply()
            return result
        }

        /** Нажатие на строку виджета: отметить / снять отметку. */
        private fun toggle(context: Context, index: Int) {
            val prefs = prefs(context)
            val ids = JSONArray(prefs.getString("ids", "[]") ?: "[]")
            if (index < 0 || index >= ids.length()) return
            val today = today()
            val sameDay = prefs.getString("date", "") == today
            val doneFlags =
                if (sameDay) JSONArray(prefs.getString("done", "[]") ?: "[]") else JSONArray()
            val marks =
                if (prefs.getString("marks_date", "") == today) {
                    JSONObject(prefs.getString("marks", "{}") ?: "{}")
                } else {
                    JSONObject()
                }
            val newValue = !doneFlags.optBoolean(index, false)
            for (i in 0 until ids.length()) {
                if (doneFlags.isNull(i)) doneFlags.put(i, false)
            }
            doneFlags.put(index, newValue)
            marks.put(ids.getLong(index).toString(), newValue)
            prefs.edit()
                .putString("date", today)
                .putString("done", doneFlags.toString())
                .putString("marks", marks.toString())
                .putString("marks_date", today)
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

        private fun buildViews(context: Context): RemoteViews {
            val prefs = prefs(context)
            val names = JSONArray(prefs.getString("names", "[]") ?: "[]")
            val doneFlags = JSONArray(prefs.getString("done", "[]") ?: "[]")
            val sameDay = prefs.getString("date", "") == today()
            val total = names.length()
            fun isDone(i: Int) = sameDay && doneFlags.optBoolean(i, false)

            // Сначала то, что ещё надо сделать, потом выполненное.
            val order = (0 until total).sortedBy { if (isDone(it)) 1 else 0 }
            val doneCount = (0 until total).count { isDone(it) }

            val views = RemoteViews(context.packageName, R.layout.habits_widget)
            views.setTextViewText(
                R.id.widget_title,
                when {
                    total == 0 -> context.getString(R.string.widget_empty)
                    doneCount == total -> "Все привычки выполнены 🎉"
                    else -> "Сегодня: $doneCount из $total"
                },
            )

            ROWS.forEachIndexed { row, viewId ->
                if (row < order.size) {
                    val index = order[row]
                    val name = names.getString(index)
                    val done = isDone(index)
                    views.setViewVisibility(viewId, View.VISIBLE)
                    views.setTextViewText(viewId, (if (done) "✓  " else "○  ") + name)
                    views.setContentDescription(
                        viewId,
                        (if (done) "Снять отметку: " else "Отметить: ") + name,
                    )
                    val toggle = Intent(context, HabitsWidgetProvider::class.java)
                        .setAction(ACTION_TOGGLE)
                        .putExtra(EXTRA_INDEX, index)
                    views.setOnClickPendingIntent(
                        viewId,
                        PendingIntent.getBroadcast(
                            context,
                            row,
                            toggle,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                        ),
                    )
                } else {
                    views.setViewVisibility(viewId, View.GONE)
                }
            }

            val hidden = total - ROWS.size
            views.setTextViewText(
                R.id.widget_hint,
                when {
                    total == 0 -> context.getString(R.string.widget_hint)
                    hidden > 0 -> "…и ещё $hidden. Нажми на строку, чтобы отметить"
                    else -> context.getString(R.string.widget_tap_hint)
                },
            )

            // Нажатие на заголовок открывает приложение.
            val openApp = PendingIntent.getActivity(
                context,
                100,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_title, openApp)
            views.setOnClickPendingIntent(R.id.widget_hint, openApp)
            return views
        }
    }
}
