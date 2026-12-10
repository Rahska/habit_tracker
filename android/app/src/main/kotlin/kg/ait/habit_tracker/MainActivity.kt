package kg.ait.habit_tracker

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    /**
     * Platform channel: Flutter (lib/background/today_publisher.dart)
     * присылает сюда привычки на сегодня, а мы обновляем виджет.
     */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        HabitsWidgetProvider.save(
                            this,
                            call.argument<String>("date") ?: "",
                            (call.argument<List<Number>>("ids") ?: emptyList()).map { it.toLong() },
                            call.argument<List<String>>("names") ?: emptyList(),
                            call.argument<List<Boolean>>("done") ?: emptyList(),
                        )
                        HabitsWidgetProvider.refresh(this)
                        result.success(null)
                    }
                    // Отметки, сделанные прямо в виджете (id привычки → выполнено).
                    "takeMarks" -> result.success(HabitsWidgetProvider.takeMarks(this))
                    "pin" -> result.success(requestPinWidget())
                    else -> result.notImplemented()
                }
            }
    }

    /** Окно «Добавить виджет на главный экран?» (Android 8+). */
    private fun requestPinWidget(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = AppWidgetManager.getInstance(this)
        if (!manager.isRequestPinAppWidgetSupported) return false
        val provider = ComponentName(this, HabitsWidgetProvider::class.java)
        return manager.requestPinAppWidget(provider, null, null)
    }

    companion object {
        private const val CHANNEL = "habit_tracker/home_widget"
    }
}
