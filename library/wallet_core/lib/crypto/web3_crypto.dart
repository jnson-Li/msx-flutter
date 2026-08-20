import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';
import 'package:flutter/services.dart';
import 'package:pointycastle/asymmetric/api.dart';

const ch = 'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz';
const length = 32;
const length64 = 64;

class Web3Crypto {
  static String get getRandomString {
    return SecureRandom(length).base64;
  }

  static String get getRandomString64 {
    return SecureRandom(length64).base64;
  }

  static String sha256With(String msg) {
    return sha256.convert(utf8.encode(msg)).toString();
  }

  //敏感信息加密
  static String? encrypt(String msg, String password, String iv, String salt) {
    return _flutterEncrypt(msg, password, iv, salt);
  }

  //敏感信息加密
  static String? encryptWithKey(String msg, String key, String iv) {
    return _flutterEncryptWithKey(msg, key, iv);
  }

  //敏感信息解密
  static String? decrypt(String msg, String password, String iv, String salt) {
    return _flutterDecrypt(msg, password, iv, salt);
  }

  //敏感信息解密
  static String? decryptWithKey(String msg, String key, String iv) {
    return _flutterDecryptWithKey(msg, key, iv);
  }

  //敏感信息加密RSA主要加密password和iv等用于指纹面部解锁
  static String? encryptWithRSA(String msg, {required String rsaPublicKey}) {
    return _flutterEncryptWithRSA(msg, rsaPublicKey: rsaPublicKey);
  }

  //敏感信息解密密RSA主要加密password和iv等用于指纹面部解锁
  static String? decryptWithRSA(String msg, {required String rsaPrivateKey}) {
    return _flutterDecryptWithRSA(msg, rsaPrivateKey: rsaPrivateKey);
  }

  static String createAESKey() {
    return _flutterKey256().base64;
  }

  static String? _flutterEncryptWithRSA(String msg, {required String rsaPublicKey}) {
    final encrypter = _flutterRSAEncrypterPub(rsaPublicKey);
    List<int> sourceBytes = utf8.encode(msg);
    int inputLen = sourceBytes.length;
    int maxLen = 245;
    List<int> totalBytes = List.empty(growable: true);
    for (var i = 0; i < inputLen; i += maxLen) {
      int endLen = inputLen - i;
      List<int> item;
      if (endLen > maxLen) {
        item = sourceBytes.sublist(i, i + maxLen);
      } else {
        item = sourceBytes.sublist(i, i + endLen);
      }
      totalBytes.addAll(encrypter.encryptBytes(item).bytes);
    }
    return base64.encode(totalBytes);
  }

  static String? _flutterDecryptWithRSA(String msg, {required String rsaPrivateKey}) {
    final encrypter = _flutterRSAEncrypterPri(rsaPrivateKey);
    Uint8List sourceBytes = base64.decode(msg);
    int inputLen = sourceBytes.length;
    int maxLen = 256;
    List<int> totalBytes = List.empty(growable: true);
    for (var i = 0; i < inputLen; i += maxLen) {
      int endLen = inputLen - i;
      Uint8List item;
      if (endLen > maxLen) {
        item = sourceBytes.sublist(i, i + maxLen);
      } else {
        item = sourceBytes.sublist(i, i + endLen);
      }
      totalBytes.addAll(encrypter.decryptBytes(Encrypted(item)));
    }
    return utf8.decode(totalBytes);
  }

  static String? _flutterEncryptWithKey(String msg, String key, String iv) {
    final bytesIv = utf8.encode(iv);
    final ivMd5 = md5.convert(bytesIv).toString().substring(16);
    final ivStr = IV.fromUtf8(ivMd5);
    final encrypter = _flutterEncrypterWithBase64(key);
    final encrypted = encrypter.encrypt(msg, iv: ivStr);
    return encrypted.base64;
  }

  static String? _flutterDecryptWithKey(String msg, String key, String iv) {
    final bytesIv = utf8.encode(iv);
    final ivMd5 = md5.convert(bytesIv).toString().substring(16);
    final ivStr = IV.fromUtf8(ivMd5);
    final encrypter = _flutterEncrypterWithBase64(key);
    final encrypted = Encrypted.fromBase64(msg);
    final encryptedStr = encrypter.decrypt(encrypted, iv: ivStr);
    return encryptedStr;
  }

  static String? _flutterEncrypt(String msg, String password, String iv, String salt) {
    final bytesIv = utf8.encode(iv);
    final ivMd5 = md5.convert(bytesIv).toString().substring(16);
    final ivStr = IV.fromUtf8(ivMd5);
    final encrypter = _flutterEncrypter(password, salt);
    final encrypted = encrypter.encrypt(msg, iv: ivStr);
    return encrypted.base64;
  }

  static String? _flutterDecrypt(String msg, String password, String iv, String salt) {
    final bytesIv = utf8.encode(iv);
    final ivMd5 = md5.convert(bytesIv).toString().substring(16);
    final ivStr = IV.fromUtf8(ivMd5);
    final encrypter = _flutterEncrypter(password, salt);
    final encrypted = Encrypted.fromBase64(msg);
    final encryptedStr = encrypter.decrypt(encrypted, iv: ivStr);
    return encryptedStr;
  }

  static Encrypter _flutterRSAEncrypterPub(String rsaPublicKey) {
    final publicKey = RSAKeyParser().parse(rsaPublicKey) as RSAPublicKey;
    return Encrypter(RSA(publicKey: publicKey));
  }

  static Encrypter _flutterRSAEncrypterPri(String rsaPrivateKey) {
    final privateKey = RSAKeyParser().parse(rsaPrivateKey) as RSAPrivateKey;
    return Encrypter(RSA(privateKey: privateKey));
  }

  static Encrypter _flutterEncrypter(String password, String salt) {
    final bytesPassword = utf8.encode(password);
    final bytesSalt = utf8.encode(salt);
    final passwordMd5 = md5.convert(bytesPassword).toString();
    final saltMd5 = md5.convert(bytesSalt).toString();
    final saltList = Uint8List.fromList(utf8.encode(saltMd5));
    final key = Key.fromUtf8(passwordMd5).stretch(32, iterationCount: 5000, salt: saltList);
    final encrypter = Encrypter(AES(key));
    return encrypter;
  }

  static Encrypter _flutterEncrypterWithBase64(String base64String) {
    final key = Key.fromBase64(base64String);
    final encrypter = Encrypter(AES(key));
    return encrypter;
  }

  static Key _flutterKey256() {
    return Key.fromSecureRandom(length);
  }
}
