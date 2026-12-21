package com.hzuu.hzu_timetable.data.model

/**
 * 贺州学院作息：一天 12 节。
 * 上午 1–5 · 下午 6–9 · 晚上 10–12
 */
object PeriodAxis {
    const val COUNT = 12

    val starts = listOf(
        "08:00", "08:50", "09:50", "10:40", "11:30",
        "14:30", "15:20", "16:20", "17:10",
        "19:00", "19:50", "20:40",
    )

    val ends = listOf(
        "08:40", "09:30", "10:30", "11:20", "12:10",
        "15:10", "16:00", "17:00", "17:50",
        "19:40", "20:30", "21:20",
    )

    /** 第 [period] 节（1-based）的起止时间。 */
    fun timeOf(period: Int): Pair<String, String>? {
        val i = period - 1
        if (i !in starts.indices) return null
        return starts[i] to ends[i]
    }

    fun startOf(firstPeriod: Int): String =
        timeOf(firstPeriod)?.first ?: starts.first()

    fun endOf(lastPeriod: Int): String =
        timeOf(lastPeriod)?.second ?: ends.last()

    fun isEvening(period: Int): Boolean = period >= 10
}
