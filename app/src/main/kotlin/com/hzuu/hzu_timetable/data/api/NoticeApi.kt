package com.hzuu.hzu_timetable.data.api

import com.hzuu.hzu_timetable.data.model.NoticeItem
import com.hzuu.hzu_timetable.data.model.NoticePage
import org.json.JSONObject

class NoticeApi(
    private val client: CampusPagedClient = CampusPagedClient(),
) {
    suspend fun fetchNotices(
        sessionCookie: String,
        page: Int = 1,
        pageSize: Int = 20,
    ): NoticePage {
        val json = client.postPage(
            pathAndQuery = PATH,
            sessionCookie = sessionCookie,
            form = CampusPagedClient.pagingForm(
                page = page,
                pageSize = pageSize,
                sortName = " ",
                sortOrder = "desc",
            ),
            serviceLabel = "教务通知",
        )
        val itemsArr = CampusPagedClient.itemsOf(json)
        val items = buildList {
            for (i in 0 until itemsArr.length()) {
                val obj = itemsArr.optJSONObject(i) ?: continue
                add(parseItem(obj))
            }
        }
        return NoticePage(
            items = items,
            total = CampusPagedClient.totalOf(json),
            page = json.optInt("currentPage", page),
            pageSize = json.optInt("pageSize", pageSize),
        )
    }

    fun close() = client.close()

    companion object {
        const val PATH = "/jwglxt/xtgl/xwck_cxMoreXwList.html?doType=query"

        private fun parseItem(obj: JSONObject): NoticeItem {
            val title = text(obj, "xwbtqc").ifBlank { text(obj, "xwbt") }
            val html = text(obj, "fbnr")
            return NoticeItem(
                id = text(obj, "xwbh").ifBlank { title + text(obj, "fbsj") },
                title = title.ifBlank { "无标题通知" },
                publishedAt = text(obj, "fbsj"),
                publisher = text(obj, "fbrxm").ifBlank { text(obj, "fbr") },
                source = text(obj, "ly"),
                pinned = text(obj, "sfzd") == "1",
                unread = text(obj, "sfyd") != "1",
                htmlBody = html,
                plainBody = htmlToPlain(html),
            )
        }

        private fun text(obj: JSONObject, key: String): String {
            if (!obj.has(key) || obj.isNull(key)) return ""
            return obj.opt(key)?.toString()?.trim().orEmpty().let {
                if (it == "null") "" else it
            }
        }

        /** 列表摘要用：去掉 HTML 标签，压缩空白。 */
        fun htmlToPlain(html: String): String {
            if (html.isBlank()) return ""
            return html
                .replace(Regex("(?is)<script[^>]*>.*?</script>"), " ")
                .replace(Regex("(?is)<style[^>]*>.*?</style>"), " ")
                .replace(Regex("(?i)<br\\s*/?>"), "\n")
                .replace(Regex("(?i)</p>"), "\n")
                .replace(Regex("(?i)</div>"), "\n")
                .replace(Regex("<[^>]+>"), " ")
                .replace(Regex("&nbsp;"), " ")
                .replace(Regex("&amp;"), "&")
                .replace(Regex("&lt;"), "<")
                .replace(Regex("&gt;"), ">")
                .replace(Regex("&quot;"), "\"")
                .replace(Regex("&#(\\d+);")) { m ->
                    m.groupValues[1].toIntOrNull()?.toChar()?.toString() ?: " "
                }
                .replace(Regex("[ \\t\\x0B\\f\\r]+"), " ")
                .replace(Regex("\n{3,}"), "\n\n")
                .trim()
        }
    }
}
