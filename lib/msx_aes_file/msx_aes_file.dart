import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';
import 'package:path_provider/path_provider.dart';

class MSXEncryptionResult {
  final bool success;
  final String? errorMessage;
  final File? file;

  MSXEncryptionResult.success(this.file)
      : success = true,
        errorMessage = null;

  MSXEncryptionResult.failure(this.errorMessage)
      : success = false,
        file = null;
}

class MSXStringEncryptionResult {
  final bool success;
  final String? errorMessage;
  final String? result;

  MSXStringEncryptionResult.success(this.result)
      : success = true,
        errorMessage = null;

  MSXStringEncryptionResult.failure(this.errorMessage)
      : success = false,
        result = null;
}

class MSXDecryptionResult {
  final bool success;
  final String? errorMessage;
  final String? decryptedContent;

  MSXDecryptionResult.success(this.decryptedContent)
      : success = true,
        errorMessage = null;

  MSXDecryptionResult.failure(this.errorMessage)
      : success = false,
        decryptedContent = null;
}


class MSXFileCheckResult {
  final bool isValid;
  final String errorMessage;
  MSXFileCheckResult(this.isValid, this.errorMessage);
}


class MSXAESFileEncryptor {
  static const int _keyLength = 32;
  static const int _ivLength = 16;
  static const int _chunkSize = 1024; //为了流式写入

  final String _secretKey;
  late final Encrypter _encrypter;

  String _fileName = "encrypted_data.bin";

  String getFileName() => _fileName;

  void setFileName(String fileName) {
    _fileName = fileName;
  }

  MSXAESFileEncryptor(this._secretKey) {
    // 处理密钥长度
    final processedKey = _processKey(_secretKey);
    _encrypter = Encrypter(AES(processedKey, mode: AESMode.cbc));
    final name = md5.convert(utf8.encode(_secretKey)).toString();
    setFileName(name);
  }

  Key _processKey(String key) {
    final bytesSecretKey = utf8.encode(key);
    final secretKey = sha512.convert(bytesSecretKey).toString();
    final processed = secretKey.padRight(_keyLength, '0').substring(0, _keyLength);
    return Key.fromUtf8(processed);
  }

  IV _generateIV() {
    return IV.fromLength(_ivLength);
  }

  /// 加密字符串并写入文件，
  Future<MSXEncryptionResult> encryptAndWrite(String content) async {
    final file = await _getEncryptedFile();

    if (await file.exists()) {
      await file.delete();
    }

    final iv = _generateIV();
    final sink = file.openWrite();
    bool success = false;

    try {
      //写入钱16字节作为IV
      sink.add(iv.bytes);
      //分步写入
      final contentBytes = utf8.encode(content);
      for (var i = 0; i < contentBytes.length; i += _chunkSize) {
        final end = i + _chunkSize > contentBytes.length
            ? contentBytes.length
            : i + _chunkSize;
        final chunk = contentBytes.sublist(i, end);
        final encrypted = _encrypter.encryptBytes(chunk, iv: iv);
        sink.add(encrypted.bytes);
      }

      await sink.close();
      success = true;
      return MSXEncryptionResult.success(file);
    } catch (e) {
      await sink.close();
      // 如果写入失败，删除可能已部分写入的文件
      if (await file.exists() && !success) {
        await file.delete();
      }
      return MSXEncryptionResult.failure("加密失败: $e");
    }
  }


  /// 读取file并解密内容
  Future<MSXDecryptionResult> readAndDecrypt() async {
    final fileCheck = await _checkFileValid();
    if (!fileCheck.isValid) return MSXDecryptionResult.failure(fileCheck.errorMessage);

    try {
      final file = await _getEncryptedFile();
      final fileBytes = await file.readAsBytes();

      final iv = IV(fileBytes.sublist(0, _ivLength));
      final encrypted = Encrypted(fileBytes.sublist(_ivLength));
      final decrypted = _encrypter.decryptBytes(encrypted, iv: iv);

      return MSXDecryptionResult.success(utf8.decode(decrypted));
    } catch (e) {
      return MSXDecryptionResult.failure("解密过程出错: $e");
    }
  }

  ///抽取方法
  Future<File> _getEncryptedFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_fileName');
  }


  ///逻辑内部验证下
  Future<MSXFileCheckResult> _checkFileValid() async {
    final file = await _getEncryptedFile();
    if (!await file.exists()) return MSXFileCheckResult(false, "文件不存在");
    if ((await file.length()) < _ivLength) return MSXFileCheckResult(false, "文件已损坏");
    return MSXFileCheckResult(true, "");
  }


  /// 单纯加密字符串
  MSXStringEncryptionResult encrypt(String plaintext) {
    try {
      final iv = IV.fromSecureRandom(_ivLength);
      final encrypted = _encrypter.encrypt(plaintext, iv: iv);
      final combined = Uint8List.fromList([...iv.bytes, ...encrypted.bytes]);
      return MSXStringEncryptionResult.success(base64.encode(combined));
    } catch (e) {
      return MSXStringEncryptionResult.failure('加密失败: $e');
    }
  }

  /// 单纯解密字符串
  /// 参数必须是encrypt()方法返回的字符串
  MSXStringEncryptionResult decrypt(String encryptedText) {
    try {
      final combined = base64.decode(encryptedText);

      if (combined.length <= _ivLength) {
        return MSXStringEncryptionResult.failure('无效的加密数据');
      }

      final iv = IV(Uint8List.fromList(combined.sublist(0, _ivLength)));
      final encryptedData = Uint8List.fromList(combined.sublist(_ivLength));

      return MSXStringEncryptionResult.success(
          _encrypter.decrypt(Encrypted(encryptedData), iv: iv)
      );
    } catch (e) {
      return MSXStringEncryptionResult.failure('解密失败: $e');
    }
  }

}