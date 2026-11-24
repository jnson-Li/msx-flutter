import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

// RN 迁移后，ce6f405b 已更新公司名称，0c73a582 已更新韩语账号隐私说明。
// fd52ee5c 已移除隐私协议中不收集身份及联系信息的不实声明，同步更新对应隐私指纹。
// 40ffbad 起，协议改为说明登录通知、身份认证、钱包和诊断日志，指纹随之更新。
// 隐私政策更新至 6a379e61 的五语版本；服务条款保留 QA 原文。
// 退役服务商移除后更新隐私指纹，保留服务条款指纹。
// 指纹锁定完整章节、段落、标题和更新时间，避免漏译或截断。
const sourceFingerprints = {
  "zh": {
    "terms": "849402bb4739ba5b30f61e75baf0a68dc48f6f0919800c62bc2de7bd58ff9811",
    "privacy":
        "ffd39db66a5261374b662a51474b208a1484a7541e1761500d0ebacb4a526c57"
  },
  "zh_TW": {
    "terms": "2aa6e3555c6c6782cd4fd27fb299cd156cb2c8f02379966557d161a54c79bf02",
    "privacy":
        "526ccf9fe2e489c9f736dca8118cc91f0f9748a5658bdbe23dfe6b305cd3359b"
  },
  "en": {
    "terms": "361a5e3bd087cb752e712ca88796c6d9ad920724193bf23aa4d53458239374ca",
    "privacy":
        "62fdb7c3bbec94840c907fb6b9e98f2491fac9566086d87709f02dcc539302d2"
  },
  "ja": {
    "terms": "4be416db860006b45fd7d16ebb78f77ac744ab184c1030dfc55c964aedb0d6b1",
    "privacy":
        "c5f94874f9961093ec18b18325e4b7ee50cfe636d1eda2ce6c5a8891e61cdcc5"
  },
  "ko": {
    "terms": "ddd3cce37b6c00bb63cc8d551d71ffc425676f47d3a8a0ca2d658d134fa5c570",
    "privacy":
        "1f2c8fa6e9fcabc895d58d0cf8b4f9a0ca1daa81b463a27b603c213bc49912a2"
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
