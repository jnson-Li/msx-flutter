import 'dart:convert';
import 'dart:typed_data';

import 'package:dartx/dartx.dart';
import 'package:decimal/decimal.dart';
import 'package:encrypt/encrypt.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_untils/msx_rsa_util.dart';

extension MSXStringExt on String {
  String format(List<String> params) {
    String result = this;
    for (int i = 1; i < params.length + 1; i++) {
      result = result.replaceAll('%$i\$s', params[i - 1]);
    }
    return result;
  }

  String get formatRate {
    try {
      final num rate = double.tryParse(this) ?? 0.0;
      return '${(rate * 100).toStringAsFixed(2)}%';
    } catch (e) {
      return '';
    }
  }

  ///计算一个数的百分比
  String getPercentValue({int? digits = 2}) {
    var value100 = Decimal.parse(this) * Decimal.parse('100');
    if (digits == null) {
      return value100.toString().toDecimalString() ?? '0';
    } else {
      return value100
              .toString()
              .toDecimalString(minDigits: digits, scale: digits) ??
          '0.00';
    }
  }

  /// 移除数字字符串末尾的无效 0
  /// 兼容不同地区小数分隔符
  /// 目前兼容','和'.'
  String removeTrailingZeros() {
    if (this.isEmpty) return this;
    // 是否是逗号小数
    bool hasCommaDecimal = this.contains(',') &&
        (!this.contains('.') ||
            this.indexOf(',') < this.indexOf('.'));
    // 小数分隔符 逗号小数为','普通小数为'.'
    String decimalSeparator = hasCommaDecimal ? ',' : '.';

    if (!this.contains(decimalSeparator)) {
      // 不是小数直接返回0
      return this;
    }

    List<String> parts = this.split(decimalSeparator);
    if (parts.length != 2) return this;

    String integerPart = parts[0];
    // 小数部分去掉末尾无效0
    String decimalPart = parts[1].replaceAll(RegExp(r'0+$'), '');

    if (decimalPart.isEmpty) {
      // 小数部分去0后如果为空，则直接返回整数部分
      return integerPart;
    }

    return '$integerPart$decimalSeparator$decimalPart';
  }


  /// 安全账户 手机或邮箱中间部分替换为***
  String get faSecuredAccount {
    var result = '';
    if (isNotEmpty) {
      if (contains('@')) {
        final names = split('@');
        if (names.first.length > 2) {
          result = '${names.first.substring(0, 2)}***@${names.last}';
        } else if (names.first.length > 1) {
          result = '${names.first.substring(0, 1)}***@${names.last}';
        } else {
          result = this;
        }
      } else {
        if (length > 7) {
          result = '${substring(0, 3)}***${substring(length - 4)}';
        } else if (length > 4) {
          result = '${substring(0, 2)}***${substring(length - 2)}';
        } else {
          result = this;
        }
      }
    }
    return result;
  }
}

extension MSXNullableStringCompareExtension on String? {
  /// 忽略大小写比较（支持 null）
  bool equalsIgnoreCase(String? other) {
    if (this == null && other == null) return true;
    if (this == null || other == null) return false;
    return this!.toLowerCase() == other.toLowerCase();
  }

  /// 是否包含（忽略大小写，支持 null）
  bool containsIgnoreCase(String? other) {
    if (this == null || other == null) return false;
    return this!.toLowerCase().contains(other!.toLowerCase());
  }
}

extension MSXEncryptExt on String {
  /// 使用RSA的公钥进行加密字符串
  String? rsaEncryptBy(String key) {
    try {
      final keyText =
          '-----BEGIN PUBLIC KEY-----\n$key\n-----END PUBLIC KEY-----';
      dynamic publicKey = RSAKeyParser().parse(keyText);
      final encrypter = Encrypter(RSA(publicKey: publicKey));
      return encrypter.encrypt(this).base64;
    } catch (e) {
      return null;
    }
  }

  /// AES/ECB/PKCS5Padding 加密
  String? aesEncrypt() {
    try {
      var password = 'Test123454321';
      final key = Key.fromUtf8(password.padRight(32, '0'));
      final encrypter = Encrypter(AES(key, mode: AESMode.ecb)); // 创建AES加密器
      final encrypted = encrypter.encrypt(this); // 加密数据
      return encrypted.base16;
    } catch (e) {
      return null;
    }
  }

  /// AES/ECB/PKCS5Padding 解密
  String? aesDecrypt() {
    try {
      var password = 'Test123454321';
      final key = Key.fromUtf8(password.padRight(32, '0'));
      final encrypter = Encrypter(AES(key, mode: AESMode.ecb)); // 创建AES加密器
      if (isEmpty) return null;
      final decrypted = encrypter.decrypt16(this);
      return decrypted;
    } catch (e) {
      return null;
    }
  }
}

String uint8ListTob64(Uint8List uint8list) {
  String base64String = base64Encode(uint8list);
  String header = "data:image/png;base64,";
  return header + base64String;
}

/// 语言转换为zendesk
String mapToZendeskLang(String lang) {
  switch (lang) {
    case 'ja':
    case 'tr':
      return lang;
    // case 'ko':
    //   return 'ko-kr';
    case 'zh_TW':
      return 'zh-tw';
    case 'zh_CN':
      return 'zh-cn';
    default:
      return 'en-us';
  }
}

/// 语言转换为zendesk
String lendingStakingSeriveMapToZendeskLang(String lang) {
  switch (lang) {
    case 'zh_TW':
      return 'zh-tw';
    case 'zh_CN':
      return 'zh-cn';
    default:
      return 'en-us';
  }
}

/// 语言转换为 sumsub
String mapToSumsubLang(String lang) {
  switch (lang) {
    case 'en':
    case 'ko':
    case 'ja':
    case 'hi':
    case 'id':
    case 'ru':
    case 'es':
    case 'tr':
    case 'vi':
    case 'th':
    case 'in':
    case 'fil':
    case 'km':
    case 'ms':
      return lang;
    case 'zh_TW':
    case 'zh_CN':
      return 'zh';
    default:
      return 'en';
  }
}

/// sha1 加密
Future<String> sha1Encrypt({required String text, required String key}) {

  //新做的flutter 加密方法
  return sha1EncryptFlutter(text:text, key:key);
}


Future<String> sha1EncryptFlutter({required String text, required String key}) async {
  try {
    //避免阻塞 UI
    return await compute(_encryptInBackground, {
      'text': text,
      'key': key,
    });
  } catch (e) {
    throw Exception('加密异常');
  }
}


String _encryptInBackground(Map<String, String> params) {
  final text = params['text']!;
  final key = params['key']!;
  return MSXRSAUtils.encrypt(text, key);
}



/// 比较两个版本号的大小，返回值为：
/// 0：版本号相同
/// 1：version1 > version2
/// -1：version1 < version2
int compareVersions(String version1, String version2) {
  List<int> v1 = version1.split('.').map(int.parse).toList();
  List<int> v2 = version2.split('.').map(int.parse).toList();
  for (int i = 0; i < v1.length; i++) {
    if (v2.length <= i) {
      return 1;
    }
    if (v1[i] > v2[i]) {
      return 1;
    } else if (v1[i] < v2[i]) {
      return -1;
    }
  }
  if (v2.length > v1.length) {
    return -1;
  }
  return 0;
}

extension MSXStringDateExt on String {
  String toTimeString({String formate = 'yyyy-MM-dd HH:mm'}) {
    DateTime date = DateTime.fromMillisecondsSinceEpoch(toIntOrNull() ?? 0);
    String formattedDate = DateFormat(formate).format(date);

    return formattedDate;
  }
}
