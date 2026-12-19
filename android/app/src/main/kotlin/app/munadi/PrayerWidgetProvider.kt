package app.munadi

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

/**
 * ويدجت الشاشة الرئيسية: الصلاة القادمة مع عدّاد تنازلي وأوقات الصلوات الخمس.
 *
 * يعتمد على جدول يحفظه التطبيق (أوقات ونصوص بلغة الواجهة) فيعمل دون فتحه،
 * ويبقى صحيحاً حتى لو أوقف المستخدم إشعارات الأذان.
 */
class PrayerWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) refresh(context)
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = refresh(context)

    override fun onDisabled(context: Context) {
        alarmManager(context).cancel(refreshIntent(context))
    }

    companion object {
        private const val TAG = "PrayerWidget"
        private const val ACTION_REFRESH = "app.munadi.WIDGET_REFRESH"
        private const val KEY_WIDGET = "widget_json"
        private const val REQUEST_REFRESH = 9100
        private const val REQUEST_OPEN = 9101

        private val NAME_IDS = intArrayOf(R.id.w_name0, R.id.w_name1, R.id.w_name2, R.id.w_name3, R.id.w_name4)
        private val TIME_IDS = intArrayOf(R.id.w_time0, R.id.w_time1, R.id.w_time2, R.id.w_time3, R.id.w_time4)

        private fun prefs(context: Context) =
            context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)

        private fun alarmManager(context: Context) =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        private fun component(context: Context) = ComponentName(context, PrayerWidgetProvider::class.java)

        fun save(context: Context, json: String) {
            prefs(context).edit().putString(KEY_WIDGET, json).apply()
            refresh(context)
        }

        /** يطلب من المشغّل تثبيت الويدجت؛ يعيد false إن كان المشغّل لا يدعم ذلك. */
        fun requestPin(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val manager = AppWidgetManager.getInstance(context)
            return manager.isRequestPinAppWidgetSupported &&
                manager.requestPinAppWidget(component(context), null, null)
        }

        fun refresh(context: Context) {
            try {
                val manager = AppWidgetManager.getInstance(context) ?: return
                val ids = manager.getAppWidgetIds(component(context))
                if (ids.isEmpty()) return
                val now = System.currentTimeMillis()
                val data = prefs(context).getString(KEY_WIDGET, null)?.let { JSONObject(it) }
                val next = data?.getJSONArray("prayers")?.let { nextIndex(it, now) } ?: -1
                manager.updateAppWidget(ids, buildViews(context, data, next, now))
                if (data != null && next >= 0) {
                    val at = data.getJSONArray("prayers").getJSONObject(next).getLong("ms")
                    scheduleRefresh(context, at + 1000)
                }
            } catch (e: Exception) {
                Log.e(TAG, "refresh failed", e)
            }
        }

        private fun nextIndex(prayers: JSONArray, now: Long): Int {
            for (i in 0 until prayers.length()) {
                if (prayers.getJSONObject(i).getLong("ms") > now) return i
            }
            return -1
        }

        private fun buildViews(context: Context, data: JSONObject?, next: Int, now: Long): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_prayer)
            views.setOnClickPendingIntent(R.id.w_root, openAppIntent(context))
            // لا جدول محفوظ، أو انتهى الجدول لأن التطبيق لم يُفتح منذ مدة.
            if (data == null || next < 0) {
                views.setViewVisibility(R.id.w_content, View.GONE)
                views.setViewVisibility(R.id.w_empty, View.VISIBLE)
                return views
            }
            views.setViewVisibility(R.id.w_content, View.VISIBLE)
            views.setViewVisibility(R.id.w_empty, View.GONE)
            views.setInt(
                R.id.w_content, "setLayoutDirection",
                if (data.optBoolean("rtl")) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
            )

            val prayers = data.getJSONArray("prayers")
            val current = prayers.getJSONObject(next)
            views.setTextViewText(R.id.w_label, data.optString("label"))
            views.setTextViewText(R.id.w_next_name, current.getString("name"))
            views.setTextViewText(R.id.w_remaining_label, data.optString("remaining"))
            views.setChronometerCountDown(R.id.w_countdown, true)
            views.setChronometer(
                R.id.w_countdown,
                SystemClock.elapsedRealtime() + (current.getLong("ms") - now),
                null, true
            )

            // خمس صلوات لكل يوم بالترتيب، فأول صلاة في يوم الصلاة القادمة هي مضاعف الخمسة السابق.
            val dayStart = next - next % 5
            val highlight = context.resources.getColor(R.color.widget_accent, null)
            val normal = context.resources.getColor(R.color.widget_text, null)
            for (slot in 0 until 5) {
                val p = prayers.getJSONObject(dayStart + slot)
                val color = if (dayStart + slot == next) highlight else normal
                views.setTextViewText(NAME_IDS[slot], p.getString("name"))
                views.setTextViewText(TIME_IDS[slot], p.getString("short"))
                views.setTextColor(NAME_IDS[slot], color)
                views.setTextColor(TIME_IDS[slot], color)
            }
            return views
        }

        private fun openAppIntent(context: Context) = PendingIntent.getActivity(
            context, REQUEST_OPEN,
            Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        private fun refreshIntent(context: Context) = PendingIntent.getBroadcast(
            context, REQUEST_REFRESH,
            Intent(context, PrayerWidgetProvider::class.java).setAction(ACTION_REFRESH),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        /** RTC دون إيقاظ: يكفي أن يتحدث الويدجت عندما تضاء الشاشة. */
        private fun scheduleRefresh(context: Context, atMs: Long) {
            val am = alarmManager(context)
            val pending = refreshIntent(context)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                am.set(AlarmManager.RTC, atMs, pending)
            } else {
                am.setExact(AlarmManager.RTC, atMs, pending)
            }
        }
    }
}
