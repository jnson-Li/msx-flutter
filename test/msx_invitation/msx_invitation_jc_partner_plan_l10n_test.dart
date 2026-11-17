import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 合伙人页返佣计划文案回归：返佣比例由 50% 调整为 30%，需保证所有语言同步。
const _keys = <String>[
  'partner_jc_plan_title_one',
  'partner_jc_plan_title_one_des',
];

const _locales = <String>[
  'zh_CN',
  'zh_TW',
  'en',
  'ja',
  'ko',
  'vi',
  'th',
  'id',
  'ms',
  'es',
  'tr',
];

// 各语言使用的百分比写法：半角 % 或全角 ％
final _percentRegExp = RegExp(r'30\s*[%％]|%30');
final _anyPercentRegExp = RegExp(r'[%％]');

Map<String, dynamic> _readArb(String locale) {
  final file = File('lib/l10n/intl_$locale.arb');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

void main() {
  group('合伙人返佣计划文案比例', () {
    for (final locale in _locales) {
      final messages = _readArb(locale);

      test('$locale 返佣比例统一为 30%', () {
        for (final key in _keys) {
          final text = messages[key];
          expect(text, isA<String>(), reason: '$locale 缺少 $key');
          final value = text as String;
          expect(value.trim(), isNotEmpty, reason: '$locale: $key 为空');
          expect(value.contains('50'), isFalse,
              reason: '$locale: $key 仍残留旧比例 50%: $value');
        }

        // 描述文案所有语言都必须体现 30% 返佣比例
        expect(
          _percentRegExp.hasMatch(
            messages['partner_jc_plan_title_one_des'] as String,
          ),
          isTrue,
          reason: '$locale: partner_jc_plan_title_one_des 未包含 30%',
        );

        // 标题仅在本身含百分比时校验，日/韩/越/泰标题为纯文案描述
        final title = messages['partner_jc_plan_title_one'] as String;
        if (_anyPercentRegExp.hasMatch(title)) {
          expect(_percentRegExp.hasMatch(title), isTrue,
              reason: '$locale: partner_jc_plan_title_one 未包含 30%: $title');
        }
      });
    }

    test('中文与英文基准文案为 30%', () {
      expect(_readArb('zh_CN')['partner_jc_plan_title_one'], '30%高额返佣');
      expect(
        _readArb('zh_CN')['partner_jc_plan_title_one_des'],
        '现货/合约交易手续费返佣高达30%',
      );
      expect(_readArb('en')['partner_jc_plan_title_one'], '30% Rebate');
      expect(
        _readArb('en')['partner_jc_plan_title_one_des'],
        'Spot/Futures transaction fee rebate up to 30%',
      );
    });
  });
}
