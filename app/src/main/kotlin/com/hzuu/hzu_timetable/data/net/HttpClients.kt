package com.hzuu.hzu_timetable.data.net

import okhttp3.Dns
import okhttp3.HttpUrl
import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.OkHttpClient
import okhttp3.Request
import java.net.Inet4Address
import java.net.InetAddress
import java.util.concurrent.TimeUnit

object HttpClients {
    const val BROWSER_UA =
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 " +
            "(KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36 NetType/"

    val ipv4Dns: Dns = object : Dns {
        override fun lookup(hostname: String): List<InetAddress> {
            val addresses = Dns.SYSTEM.lookup(hostname)
                .filterIsInstance<Inet4Address>()
            if (addresses.isEmpty()) {
                throw java.net.UnknownHostException("No IPv4 address for $hostname")
            }
            // Prefer the first A record only (match Flutter lookup(...).first).
            return listOf(addresses.first())
        }
    }

    private fun baseBuilder(dns: Dns? = null): OkHttpClient.Builder {
        val builder = OkHttpClient.Builder()
            .followRedirects(false)
            .followSslRedirects(false)
            .connectTimeout(8, TimeUnit.SECONDS)
            .readTimeout(18, TimeUnit.SECONDS)
            .callTimeout(18, TimeUnit.SECONDS)
            .addInterceptor { chain ->
                val original = chain.request()
                val withUa = if (original.header("User-Agent").isNullOrBlank()) {
                    original.newBuilder()
                        .header("User-Agent", BROWSER_UA)
                        .build()
                } else {
                    original
                }
                chain.proceed(withUa)
            }
        if (dns != null) builder.dns(dns)
        return builder
    }

    fun createIpv4Client(): OkHttpClient = baseBuilder(ipv4Dns).build()

    fun createPlainClient(): OkHttpClient = baseBuilder().build()

    /**
     * Build a Request URL from the full string so `;jsessionid=` stays in the
     * path. Never use [HttpUrl.Builder.addPathSegment] for jsessionid paths.
     */
    fun parseRequestUrl(url: String): HttpUrl = url.toHttpUrl()

    fun getRequest(url: String): Request.Builder =
        Request.Builder().url(parseRequestUrl(url))

    fun getRequest(url: HttpUrl): Request.Builder = Request.Builder().url(url)
}
