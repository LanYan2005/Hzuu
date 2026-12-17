package com.hzuu.hzu_timetable.data.api

import com.hzuu.hzu_timetable.data.model.EmptyRoomItem
import com.hzuu.hzu_timetable.data.model.EmptyRoomPage
import com.hzuu.hzu_timetable.data.model.EmptyRoomQuery
import org.json.JSONObject

class EmptyRoomApi(
    private val client: CampusPagedClient = CampusPagedClient(),
) {
    suspend fun fetchEmptyRooms(
        sessionCookie: String,
        yearCode: String,
        semesterCode: String,
        query: EmptyRoomQuery,
    ): EmptyRoomPage {
        val week = query.week.coerceIn(1, 30)
        val weekday = query.weekday.coerceIn(1, 7)
        val periods = query.periods.filter { it in 1..12 }.toSortedSet()
        require(periods.isNotEmpty()) { "至少选择一节课" }

        val zcd = 1 shl (week - 1)
        val jcd = periods.fold(0) { acc, p -> acc or (1 shl (p - 1)) }

        val json = client.postPage(
            pathAndQuery = PATH,
            sessionCookie = sessionCookie,
            form = CampusPagedClient.pagingForm(
                page = query.page,
                pageSize = query.pageSize,
                sortName = "cdbh ",
                sortOrder = "asc",
                time = 0,
                extra = mapOf(
                    "xqh_id" to query.campusId,
                    "xnm" to yearCode,
                    "xqm" to semesterCode,
                    "cdlb_id" to "",
                    "cdejlb_id" to "",
                    "qszws" to "",
                    "jszws" to "",
                    "cdmc" to "",
                    "lh" to "",
                    "jyfs" to "0",
                    "cdjylx" to "",
                    "sfbhkc" to "",
                    "sfkpk" to "",
                    "sfkjy" to "",
                    "zcd" to zcd.toString(),
                    "xqj" to weekday.toString(),
                    "jcd" to jcd.toString(),
                ),
            ),
            serviceLabel = "空教室",
        )

        val itemsArr = CampusPagedClient.itemsOf(json)
        val items = buildList {
            for (i in 0 until itemsArr.length()) {
                val obj = itemsArr.optJSONObject(i) ?: continue
                add(parseItem(obj))
            }
        }
        val total = CampusPagedClient.totalOf(json)
        val page = json.optInt("currentPage", query.page)
        val pageSize = json.optInt("pageSize", query.pageSize)
        return EmptyRoomPage(
            items = items,
            total = total,
            page = page,
            pageSize = pageSize,
            query = query.copy(week = week, weekday = weekday, periods = periods),
        )
    }

    fun close() = client.close()

    companion object {
        const val PATH = "/jwglxt/cdjy/cdjy_cxKxcdlb.html?doType=query&gnmkdm=N2155"

        val campuses = listOf(
            "2" to "西校区",
            "1" to "东校区",
        )

        private fun parseItem(obj: JSONObject): EmptyRoomItem {
            return EmptyRoomItem(
                id = text(obj, "cd_id").ifBlank { text(obj, "cdbh") },
                name = text(obj, "cdmc").ifBlank { "未命名教室" },
                code = text(obj, "cdbh"),
                building = text(obj, "jxlmc"),
                seats = text(obj, "zws").toIntOrNull(),
                category = text(obj, "cdlbmc"),
                campus = text(obj, "xqmc"),
                borrowable = text(obj, "sfkjy") == "是",
            )
        }

        private fun text(obj: JSONObject, key: String): String {
            if (!obj.has(key) || obj.isNull(key)) return ""
            return obj.opt(key)?.toString()?.trim().orEmpty().let {
                if (it == "null") "" else it
            }
        }
    }
}
