package com.hzuu.hzu_timetable

import android.content.Context
import android.util.Log
import java.io.File
import java.util.concurrent.TimeUnit

/**
 * `;jsessionid=` 写在 path 时，Dart HttpClient / 部分 HttpURLConnection 会挂起。
 * 与原生工程相同：这些 hop 走系统 curl（--path-as-is）。
 */
object SemiPathHttp {
    private const val TAG = "HzUU"

    data class Result(
        val status: Int,
        val body: ByteArray,
        val headers: Map<String, String>,
        val setCookies: List<String>,
    )

    fun get(
        context: Context,
        url: String,
        headers: Map<String, String>,
    ): Result {
        val dir = context.cacheDir
        val hdr = File(dir, "sso_hdr.txt")
        val body = File(dir, "sso_body.bin")
        val err = File(dir, "sso_err.txt")
        val out = File(dir, "sso_out.txt")
        listOf(hdr, body, err, out).forEach { it.delete() }

        val cmd = mutableListOf(
            "/system/bin/curl",
            "-sS",
            "-m", "30",
            "--http1.1",
            "--path-as-is",
            "-g",
            "-D", hdr.absolutePath,
            "-o", body.absolutePath,
            "-X", "GET",
        )
        headers.forEach { (key, value) ->
            cmd += listOf("-H", "$key: $value")
        }
        cmd += url

        Log.i(TAG, "curl hop semi=${url.contains(";jsessionid=", ignoreCase = true)}")
        val proc = ProcessBuilder(cmd)
            .redirectError(err)
            .redirectOutput(out)
            .start()
        if (!proc.waitFor(35, TimeUnit.SECONDS)) {
            proc.destroy()
            throw IllegalStateException("curl timeout")
        }
        val exit = proc.exitValue()
        if (exit != 0 || !hdr.exists() || hdr.length() == 0L) {
            val detail = if (err.exists()) err.readText().take(240) else "no stderr"
            throw IllegalStateException("curl exit=$exit $detail")
        }
        return parse(
            hdr.readBytes(),
            if (body.exists()) body.readBytes() else ByteArray(0),
        )
    }

    private fun parse(rawHeader: ByteArray, bodyBytes: ByteArray): Result {
        val text = String(rawHeader, Charsets.ISO_8859_1)
        val split = text.indexOf("\r\n\r\n").let { if (it >= 0) it else text.indexOf("\n\n") }
        if (split < 0) throw IllegalStateException("no http header, bytes=${rawHeader.size}")
        val headerText = text.substring(0, split)
        val lines = headerText.split("\r\n", "\n")
        val status = lines.first().split(" ").getOrNull(1)?.toIntOrNull()
            ?: throw IllegalStateException("bad status: ${lines.first()}")

        val headerMap = linkedMapOf<String, String>()
        val setCookies = mutableListOf<String>()
        for (line in lines.drop(1)) {
            val idx = line.indexOf(':')
            if (idx <= 0) continue
            val name = line.substring(0, idx).trim()
            val value = line.substring(idx + 1).trim()
            if (name.equals("Set-Cookie", ignoreCase = true)) {
                setCookies += value
            } else {
                headerMap[name.lowercase()] = value
            }
        }

        Log.i(TAG, "rawGet status=$status location=${headerMap["location"]?.substringBefore('?')}")
        return Result(status, bodyBytes, headerMap, setCookies)
    }
}
