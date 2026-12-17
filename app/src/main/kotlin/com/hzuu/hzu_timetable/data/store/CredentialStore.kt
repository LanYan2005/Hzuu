package com.hzuu.hzu_timetable.data.store

import android.content.Context
import android.content.SharedPreferences
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey
import java.time.LocalDate
import java.time.format.DateTimeFormatter

class CredentialStore(context: Context) {
    private val prefs: SharedPreferences

    init {
        val masterKey = MasterKey.Builder(context.applicationContext)
            .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
            .build()
        prefs = EncryptedSharedPreferences.create(
            context.applicationContext,
            PREFS_NAME,
            masterKey,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM,
        )
    }

    fun readCredentials(): Pair<String, String>? {
        val account = prefs.getString(KEY_ACCOUNT, null) ?: return null
        val password = prefs.getString(KEY_PASSWORD, null) ?: return null
        return account to password
    }

    fun saveCredentials(account: String, password: String) {
        prefs.edit()
            .putString(KEY_ACCOUNT, account)
            .putString(KEY_PASSWORD, password)
            .apply()
    }

    fun clearCredentials() {
        prefs.edit()
            .remove(KEY_ACCOUNT)
            .remove(KEY_PASSWORD)
            .apply()
    }

    fun readSession(): Map<String, String>? {
        val values = linkedMapOf<String, String>()
        for (key in SESSION_KEYS) {
            val value = prefs.getString(key, null)
            if (value.isNullOrEmpty()) return null
            values[key] = value
        }
        return values
    }

    fun saveSession(
        cookie: String,
        yearCode: String,
        semesterCode: String,
        semesterStart: LocalDate,
        semesterWeeks: Int,
        termLabel: String,
    ) {
        prefs.edit()
            .putString(KEY_SESSION_COOKIE, cookie)
            .putString(KEY_YEAR, yearCode)
            .putString(KEY_SEMESTER, semesterCode)
            .putString(KEY_START, semesterStart.format(DateTimeFormatter.ISO_LOCAL_DATE))
            .putString(KEY_WEEKS, semesterWeeks.toString())
            .putString(KEY_TERM, termLabel)
            .apply()
    }

    fun clearSession() {
        val editor = prefs.edit()
        for (key in SESSION_KEYS) {
            editor.remove(key)
        }
        editor.apply()
    }

    companion object {
        private const val PREFS_NAME = "campus_secure_prefs"

        const val KEY_ACCOUNT = "campus_account"
        const val KEY_PASSWORD = "campus_password"
        const val KEY_SESSION_COOKIE = "campus_session_cookie"
        const val KEY_YEAR = "campus_session_year"
        const val KEY_SEMESTER = "campus_session_semester"
        const val KEY_START = "campus_session_start"
        const val KEY_WEEKS = "campus_session_weeks"
        const val KEY_TERM = "campus_session_term"

        val SESSION_KEYS = listOf(
            KEY_SESSION_COOKIE,
            KEY_YEAR,
            KEY_SEMESTER,
            KEY_START,
            KEY_WEEKS,
            KEY_TERM,
        )
    }
}
