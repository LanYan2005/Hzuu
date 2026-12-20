import 'dart:convert';
import 'dart:math' as math;

import 'package:pointycastle/export.dart';

import '../auth/auth_exception.dart';

/// AES-CBC 密码加密，对齐 CAS 页面 `encrypt.js` / 原生 [CasPasswordEncryptor]。
abstract final class CasPasswordEncryptor {
  static const _alphabet =
      'ABCDEFGHJKMNPQRSTWXYZabcdefhijkmnprstwxyz2345678';

  static String encrypt(String password, String salt) {
    if (salt.isEmpty) return password;
    final key = utf8.encode(salt.trim());
    if (key.length != 16) {
      throw const AuthException('CAS 密码加密参数格式已变化，请更新登录适配。');
    }
    final random = math.Random.secure();
    final ivBuffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      ivBuffer.writeCharCode(_alphabet.codeUnitAt(random.nextInt(_alphabet.length)));
    }
    final prefixBuffer = StringBuffer();
    for (var i = 0; i < 64; i++) {
      prefixBuffer.writeCharCode(
        _alphabet.codeUnitAt(random.nextInt(_alphabet.length)),
      );
    }
    final iv = utf8.encode(ivBuffer.toString());
    final plain = utf8.encode('${prefixBuffer.toString()}$password');
    final cipher =
        PaddedBlockCipherImpl(PKCS7Padding(), CBCBlockCipher(AESEngine()))
          ..init(
            true,
            PaddedBlockCipherParameters<ParametersWithIV<KeyParameter>, Null>(
              ParametersWithIV<KeyParameter>(KeyParameter(key), iv),
              null,
            ),
          );
    return base64Encode(cipher.process(plain));
  }
}
