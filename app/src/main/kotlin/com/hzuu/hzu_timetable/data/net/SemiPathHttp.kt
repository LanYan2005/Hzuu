package com.hzuu.hzu_timetable.data.net

import android.content.Context
import android.util.Log
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.Protocol
import okhttp3.Request
import okhttp3.Response
import okhttp3.ResponseBody.Companion.toResponseBody
import java.io.File
import java.util.concurrent.TimeUnit

/**
 * OkHttp / HttpURLConnection 对 `;jsessionid=` path 在部分机型会挂起。
 * 与 Flutter 侧相同：这些 hop 走系统 curl，把响应头/体写到应用缓存文件。
 */
object SemiPathHttp {
    private const val TAG = "HzUU"

    fun get(
        context: Context,
        url: String,
        headers: Map<String, String>,
    ): Response {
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
        return parseToResponse(
            url,
            hdr.readBytes(),
            if (body.exists()) body.readBytes() else ByteArray(0),
        )
    }

    private fun parseToResponse(
        url: String,
        rawHeader: ByteArray,
        bodyBytes: ByteArray,
    ): Response {
        val text = String(rawHeader, Charsets.ISO_8859_1)
        val split = text.indexOf("\r\n\r\n").let { if (it >= 0) it else text.indexOf("\n\n") }
        if (split < 0) throw IllegalStateException("no http header, bytes=${rawHeader.size}")
        val headerText = text.substring(0, split)
        val lines = headerText.split("\r\n", "\n")
        val status = lines.first().split(" ").getOrNull(1)?.toIntOrNull()
            ?: throw IllegalStateException("bad status: ${lines.first()}")

        val builder = Response.Builder()
            .request(Request.Builder().url(HttpClients.parseRequestUrl(url)).build())
            .protocol(Protocol.HTTP_1_1)
            .code(status)
            .message(lines.first())

        for (line in lines.drop(1)) {
            val idx = line.indexOf(':')
            if (idx <= 0) continue
            builder.addHeader(line.substring(0, idx).trim(), line.substring(idx + 1).trim())
        }

        val response = builder
            .body(bodyBytes.toResponseBody("application/octet-stream".toMediaType()))
            .build()
        Log.i(
            TAG,
            "rawGet status=$status location=${response.header("Location")?.substringBefore('?')}",
        )
        return response
    }
}
