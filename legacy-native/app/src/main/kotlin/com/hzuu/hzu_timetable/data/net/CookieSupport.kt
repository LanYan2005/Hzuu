package com.hzuu.hzu_timetable.data.net

import okhttp3.Headers
import okhttp3.Response

object CookieSupport {
    private val SET_COOKIE_SPLIT = Regex(",(?=\\s*[^;,=]+=)")

    fun absorbSetCookieHeaders(
        setCookieHeaders: Iterable<String>,
        jar: MutableMap<String, String>,
    ) {
        for (header in setCookieHeaders) {
            for (raw in header.split(SET_COOKIE_SPLIT)) {
                val pair = raw.split(';').first().trim()
                val separator = pair.indexOf('=')
                if (separator <= 0) continue
                val name = pair.substring(0, separator).trim()
                val value = pair.substring(separator + 1).trim()
                if (value.isEmpty()) {
                    jar.remove(name)
                } else {
                    jar[name] = value
                }
            }
        }
    }

    /**
     * OkHttp 在部分链路上 `headers("Set-Cookie")` 可能不全；
     * 逐条扫描 name，并回退到 [Response.networkResponse]。
     */
    fun setCookieValues(response: Response): List<String> {
        val values = linkedSetOf<String>()
        fun collect(headers: Headers) {
            for (i in 0 until headers.size) {
                if (headers.name(i).equals("Set-Cookie", ignoreCase = true)) {
                    values += headers.value(i)
                }
            }
        }
        collect(response.headers)
        response.networkResponse?.headers?.let(::collect)
        response.priorResponse?.headers?.let(::collect)
        return values.toList()
    }

    fun absorb(response: Response, jar: MutableMap<String, String>) {
        absorbSetCookieHeaders(setCookieValues(response), jar)
    }

    fun absorb(headers: Headers, jar: MutableMap<String, String>) {
        val values = mutableListOf<String>()
        for (i in 0 until headers.size) {
            if (headers.name(i).equals("Set-Cookie", ignoreCase = true)) {
                values += headers.value(i)
            }
        }
        absorbSetCookieHeaders(values, jar)
    }

    fun cookieHeader(jar: Map<String, String>): String =
        jar.entries.joinToString("; ") { "${it.key}=${it.value}" }
}
