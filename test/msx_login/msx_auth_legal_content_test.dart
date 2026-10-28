import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

// RN 迁移后，ce6f405b 已更新公司名称，0c73a582 已更新韩语账号隐私说明。
// fd52ee5c 已移除隐私协议中不收集身份及联系信息的不实声明，同步更新对应隐私指纹。
// 40ffbad 起，协议改为说明登录通知、身份认证、钱包和诊断日志，指纹随之更新。
// 隐私政策更新至 6a379e61 的五语版本；服务条款保留 QA 原文。
// 指纹锁定完整章节、段落、标题和更新时间，避免漏译或截断。
const sourceFingerprints = {
  "zh": {
    "terms": "849402bb4739ba5b30f61e75baf0a68dc48f6f0919800c62bc2de7bd58ff9811",
    "privacy":
        "3c308f669faba7a9ccdc5b74d1bbf62a8d34ad53425238d60e480f5bc6366520"
  },
  "zh_TW": {
    "terms": "2aa6e3555c6c6782cd4fd27fb299cd156cb2c8f02379966557d161a54c79bf02",
    "privacy":
        "ba2166b5a22542869c05667986e58409b9e5c404cb7a818d014e2b613c5de532"
  },
  "en": {
    "terms": "361a5e3bd087cb752e712ca88796c6d9ad920724193bf23aa4d53458239374ca",
    "privacy":
        "bfb7e966771c9f5c614ad22d68e74ce1f9c6ce26a13ab5e2ff92a6d701a0eafe"
  },
  "ja": {
    "terms": "4be416db860006b45fd7d16ebb78f77ac744ab184c1030dfc55c964aedb0d6b1",
    "privacy":
        "a8485ec15c563999aaa3341d0069cfa9b0c782d6a0b2af196df064e8859f4d00"
  },
  "ko": {
    "terms": "ddd3cce37b6c00bb63cc8d551d71ffc425676f47d3a8a0ca2d658d134fa5c570",
    "privacy":
        "a53edcec8ae950083fa475ef5ef55185828d4c4268b9194b54259222b2d064ea"
  }
};

void main() {
  for (final locale in ['zh_CN', 'zh_TW', 'en', 'ja', 'ko']) {
    test('协议全文完整性与语言映射 $locale', () {
      final sourceLanguage = locale == 'zh_CN'
          ? 'zh'
          : locale;
      final resources =
          jsonDecode(File('lib/l10n/intl_$locale.arb').readAsStringSync())
              as Map<String, dynamic>;
      for (final kind in ['terms', 'privacy']) {
        final parts = ['title', 'updated', 'headings', 'body']
            .map((field) => resources['auth_${kind}_$field'] as String)
            .toList();
        expect(sha256.convert(utf8.encode(parts.join('\u0000'))).toString(),
            sourceFingerprints[sourceLanguage]![kind],
            reason: '$locale 的 auth_${kind}_* 内容与已确认的协议基准不一致');
        for (final heading in parts[2].split('\n')) {
          expect(parts[3], contains(heading));
        }
      }
    });
  }
}
