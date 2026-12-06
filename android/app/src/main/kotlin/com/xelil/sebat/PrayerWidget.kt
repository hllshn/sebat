package com.xelil.sebat

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.TimeZone

/** Ana ekran widget'ı: bugünün namaz vakitleri ve sıradakine canlı geri sayım.
 *  Vakitleri uygulamanın Diyanet önbelleğinden (FlutterSharedPreferences) okur. */
class PrayerWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = refresh(context)

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TICK) refresh(context)
        if (intent.action == ACTION_WATER) {
            // Su sayısı uygulamayla aynı anahtarda; uygulama açılınca önbelleğini yeniden okur.
            val p = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val k = "flutter.water:${key(Calendar.getInstance(TR))}"
            p.edit().putLong(k, p.getLong(k, 0) + 1).apply()
            refresh(context)
        }
    }

    companion object {
        private const val ACTION_TICK = "com.xelil.sebat.PRAYER_WIDGET_TICK"
        private const val ACTION_WATER = "com.xelil.sebat.WATER_ADD"
        private val TR = TimeZone.getTimeZone("Europe/Istanbul")
        private val NAMES = listOf("İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı")
        private val KEYS = listOf("imsak", "gunes", "ogle", "ikindi", "aksam", "yatsi")
        private val CELLS = listOf(R.id.c0, R.id.c1, R.id.c2, R.id.c3, R.id.c4, R.id.c5)
        private val NAME_IDS = listOf(R.id.n0, R.id.n1, R.id.n2, R.id.n3, R.id.n4, R.id.n5)
        private val TIME_IDS = listOf(R.id.t0, R.id.t1, R.id.t2, R.id.t3, R.id.t4, R.id.t5)
        private val MONTHS = listOf("Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz",
            "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık")

        private fun key(c: Calendar) = "%04d-%02d-%02d".format(c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))

        /** O günün vakitleri (epoch ms) ve hicri tarih; önbellekte yoksa null. */
        private fun load(context: Context, day: Calendar): Pair<List<Long>, String?>? {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val raw = prefs.getString("flutter.diyanet:${key(day)}", null) ?: return null
            return try {
                val j = JSONObject(raw)
                val times = KEYS.map { k ->
                    // "2026-12-03T06:05:00.000+0300" → saat:dakika
                    val s = j.getString(k)
                    (day.clone() as Calendar).apply {
                        set(Calendar.HOUR_OF_DAY, s.substring(11, 13).toInt())
                        set(Calendar.MINUTE, s.substring(14, 16).toInt())
                        set(Calendar.SECOND, 0)
                        set(Calendar.MILLISECOND, 0)
                    }.timeInMillis
                }
                times to j.optString("hijri").takeIf { it.isNotEmpty() && it != "null" }
            } catch (_: Exception) {
                null
            }
        }

        /** Bugünkü bardak / hedef (hedefleri uygulama "waterTargets" anahtarına yazar) ve "+" düğmesi. */
        private fun water(context: Context, v: RemoteViews) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val day = key(Calendar.getInstance(TR))
            val n = prefs.getLong("flutter.water:$day", 0)
            val target = try {
                JSONObject(prefs.getString("flutter.waterTargets", "{}")!!).optInt(day, 0)
            } catch (_: Exception) {
                0
            }
            v.setTextViewText(R.id.water, when {
                target in 1..n -> "💧 $n / $target · hedef tamam!"
                target > 0 -> "💧 Su: $n / $target bardak"
                else -> "💧 Su: $n bardak"
            })
            v.setOnClickPendingIntent(R.id.water_plus, PendingIntent.getBroadcast(context, 2,
                Intent(context, PrayerWidget::class.java).setAction(ACTION_WATER),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
        }

        private fun hm(ms: Long): String {
            val c = Calendar.getInstance(TR).apply { timeInMillis = ms }
            return "%02d:%02d".format(c.get(Calendar.HOUR_OF_DAY), c.get(Calendar.MINUTE))
        }

        /** Programdaki şu anki madde ve sıradaki madde ("widgetPlan", uygulama yazar).
         *  Sıradakinin başlangıcını da döner ki widget o an yenilensin. */
        private fun program(context: Context, v: RemoteViews, now: Long): Long? {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val raw = prefs.getString("flutter.widgetPlan", null)
            val plan = try {
                raw?.let { r -> JSONArray(r).let { a -> (0 until a.length()).map { a.getJSONArray(it) } } }
            } catch (_: Exception) {
                null
            }
            if (plan.isNullOrEmpty()) {
                v.setTextViewText(R.id.now, "Programı görmek için Sebat'ı aç")
                v.setTextViewText(R.id.later, "")
                return null
            }
            val cur = plan.lastOrNull { it.getLong(0) <= now }
            val next = plan.firstOrNull { it.getLong(0) > now }
            v.setTextViewText(R.id.now, if (cur == null) "Şimdi: —" else {
                val min = cur.getInt(2)
                if (min > 0) "Şimdi: ${cur.getString(1)} · bitiş ${hm(cur.getLong(0) + min * 60_000L)}"
                else "Şimdi: ${cur.getString(1)}"
            })
            v.setTextViewText(R.id.later, if (next == null) "" else "Sonra ${hm(next.getLong(0))} ${next.getString(1)}")
            return next?.getLong(0)
        }

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PrayerWidget::class.java))
            if (ids.isEmpty()) return
            val views = build(context)
            manager.updateAppWidget(ids, views)
        }

        private fun build(context: Context): RemoteViews {
            val v = RemoteViews(context.packageName, R.layout.prayer_widget)
            val open = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            v.setOnClickPendingIntent(R.id.root, open)
            water(context, v)

            val now = System.currentTimeMillis()
            val nextItem = program(context, v, now)
            val today = Calendar.getInstance(TR).apply { timeInMillis = now }
            val tomorrow = (today.clone() as Calendar).apply { add(Calendar.DAY_OF_MONTH, 1) }
            v.setTextViewText(R.id.date, "${today.get(Calendar.DAY_OF_MONTH)} ${MONTHS[today.get(Calendar.MONTH)]}")

            val day = load(context, today)
            if (day == null) {
                v.setTextViewText(R.id.label, "Vakitler için Sebat'ı bir kez aç")
                v.setTextViewText(R.id.hijri, "")
                schedule(context, minOf(now + 30 * 60_000L, nextItem ?: Long.MAX_VALUE))
                return v
            }
            val (times, hijri) = day
            v.setTextViewText(R.id.hijri, hijri ?: "")

            val nextIdx = times.indexOfFirst { it > now }
            val target = if (nextIdx >= 0) times[nextIdx] else load(context, tomorrow)?.first?.get(0)
            val nextName = if (nextIdx >= 0) NAMES[nextIdx] else NAMES[0]

            for (i in 0 until 6) {
                val c = Calendar.getInstance(TR).apply { timeInMillis = times[i] }
                v.setTextViewText(TIME_IDS[i], "%02d:%02d".format(c.get(Calendar.HOUR_OF_DAY), c.get(Calendar.MINUTE)))
                val active = i == nextIdx
                v.setInt(CELLS[i], "setBackgroundResource", if (active) R.drawable.widget_cell_active else 0)
                val fg = if (active) Color.parseColor("#1F2937") else Color.WHITE
                v.setTextColor(TIME_IDS[i], fg)
                v.setTextColor(NAME_IDS[i], if (active) fg else Color.parseColor("#B3FFFFFF"))
            }

            if (target == null) {
                v.setTextViewText(R.id.label, "Yarının vakitleri için Sebat'ı aç")
                schedule(context, minOf(now + 30 * 60_000L, nextItem ?: Long.MAX_VALUE))
                return v
            }
            v.setTextViewText(R.id.label, "$nextName vaktine kalan")
            v.setChronometer(R.id.countdown, SystemClock.elapsedRealtime() + (target - now), null, true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) v.setChronometerCountDown(R.id.countdown, true)

            // Vakit girince, sıradaki madde başlayınca ya da gece yarısı, hangisi önceyse yenile.
            val midnight = (tomorrow.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 1)
            }.timeInMillis
            schedule(context, minOf(target + 1000, midnight, nextItem?.plus(1000) ?: Long.MAX_VALUE))
            return v
        }

        private fun schedule(context: Context, at: Long) {
            val am = context.getSystemService(AlarmManager::class.java)
            val pi = PendingIntent.getBroadcast(context, 1,
                Intent(context, PrayerWidget::class.java).setAction(ACTION_TICK),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
            if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC, at, pi)
            else am.setAndAllowWhileIdle(AlarmManager.RTC, at, pi)
        }
    }
}
