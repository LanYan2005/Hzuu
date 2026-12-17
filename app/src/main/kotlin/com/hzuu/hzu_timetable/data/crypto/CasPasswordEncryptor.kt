package com.hzuu.hzu_timetable.data.crypto

import android.util.Base64
import com.hzuu.hzu_timetable.data.model.AuthException
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.spec.IvParameterSpec
import javax.crypto.spec.SecretKeySpec

object CasPasswordEncryptor {
    private const val ALPHABET =
        "ABCDEFGHJKMNPQRSTWXYZabcdefhijkmnprstwxyz2345678"

    fun encrypt(password: String, salt: String): String {
        if (salt.isEmpty()) return password
        val keyBytes = salt.trim().toByteArray(Charsets.UTF_8)
        if (keyBytes.size != 16) {
            throw AuthException("CAS 密码加密参数格式已变化，请更新登录适配。")
        }
        val random = SecureRandom()
        val ivChars = CharArray(16) {
            ALPHABET[random.nextInt(ALPHABET.length)]
        }
        val prefixChars = CharArray(64) {
            ALPHABET[random.nextInt(ALPHABET.length)]
        }
        val iv = String(ivChars).toByteArray(Charsets.UTF_8)
        val plain = (String(prefixChars) + password).toByteArray(Charsets.UTF_8)
        val cipher = Cipher.getInstance("AES/CBC/PKCS5Padding")
        cipher.init(
            Cipher.ENCRYPT_MODE,
            SecretKeySpec(keyBytes, "AES"),
            IvParameterSpec(iv),
        )
        val encrypted = cipher.doFinal(plain)
        return Base64.encodeToString(encrypted, Base64.NO_WRAP)
    }
}
