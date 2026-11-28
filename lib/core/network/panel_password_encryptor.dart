import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as crypto_enc;
import 'package:pointycastle/asymmetric/api.dart' show RSAPublicKey;

/// 1Panel 登录密码加密工具，与服务端 `core/utils/encrypt/encrypt.go` 保持字节级兼容。
abstract final class PanelPasswordEncryptor {
  /// 从响应 Cookie 中的 `panel_public_key` 解析 PEM 公钥文本。
  static String? decodeCookiePublicKey(String? rawCookieValue) {
    if (rawCookieValue == null || rawCookieValue.trim().isEmpty) {
      return null;
    }
    final unquoted = rawCookieValue.replaceAll('"', '').trim();
    if (unquoted.isEmpty) {
      return null;
    }
    final normalized =
        unquoted.contains('%') ? Uri.decodeComponent(unquoted) : unquoted;
    final decoded = utf8.decode(base64.decode(normalized.trim())).trim();
    if (!decoded.contains('PUBLIC KEY')) {
      throw const FormatException('Invalid 1Panel RSA public key PEM');
    }
    return decoded;
  }

  /// 使用服务端 RSA PKIX 公钥 + 随机 32 位十六进制 AES-256 密钥加密密码，
  /// 输出格式为 `<base64(rsa(aesKey))>:<base64(iv)>:<base64(aesCbc(password))>`。
  static String encrypt({
    required String password,
    required String publicKeyPem,
    Random? random,
  }) {
    if (password.isEmpty) {
      throw ArgumentError.value(password, 'password', 'Password cannot be empty');
    }
    final rng = random ?? Random.secure();
    final keySeed = List<int>.generate(16, (_) => rng.nextInt(256));
    final aesKeyHex = keySeed
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    final ivBytes = Uint8List.fromList(
      List<int>.generate(16, (_) => rng.nextInt(256)),
    );

    final parsed = crypto_enc.RSAKeyParser().parse(publicKeyPem);
    if (parsed is! RSAPublicKey) {
      throw const FormatException('Parsed key is not an RSA public key');
    }

    final rsaEncrypter = crypto_enc.Encrypter(
      crypto_enc.RSA(publicKey: parsed, encoding: crypto_enc.RSAEncoding.PKCS1),
    );
    final keyCipher = rsaEncrypter.encrypt(aesKeyHex).base64;

    final aesEncrypter = crypto_enc.Encrypter(
      crypto_enc.AES(
        crypto_enc.Key.fromUtf8(aesKeyHex),
        mode: crypto_enc.AESMode.cbc,
        padding: 'PKCS7',
      ),
    );
    final passwordCipher = aesEncrypter
        .encrypt(password, iv: crypto_enc.IV(ivBytes))
        .base64;

    return '$keyCipher:${base64.encode(ivBytes)}:$passwordCipher';
  }
}
