import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 代理商中心语言包回归：此前非中文语言直接复制了英文文案，切换语言后界面仍显示英文。
const _prefix = 'partner_console_';
const _locales = <String>['ja', 'ko', 'vi', 'th', 'id', 'ms', 'es', 'tr'];

// 这些术语在部分语言中沿用英文或与英文写法一致（如 Futures、Status、Margin），允许与英文相同；
// 其余 key 若与英文一致，则视为漏翻译。
const _allowSameAsEnglish = <String>{
  'agent',
  'char_count',
  'coin',
  'contract_trade_status',
  'deposit',
  'edit',
  'futures_account',
  'futures_asset',
  'leverage',
  'long',
  'margin',
  'preview_email',
  'series_total_volume',
  'short',
  'spot_account',
  'spot_asset',
  'spot_trade_status',
  'status',
  'symbol',
  'tab_contract',
  'tab_spot',
  'trade_uid',
  'trader_count',
  'uid_value',
  'volume',
};

final _placeholder = RegExp(r'\{[A-Za-z0-9_]+\}');

Map<String, dynamic> _readArb(String locale) {
  final file = File('lib/l10n/intl_$locale.arb');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

Set<String> _placeholders(String text) =>
    _placeholder.allMatches(text).map((m) => m.group(0)!).toSet();

void main() {
  final en = _readArb('en');
  final keys = en.keys.where((k) => k.startsWith(_prefix)).toList();

  test('英文基准包含代理商中心文案', () {
    expect(keys, isNotEmpty);
  });

  for (final locale in _locales) {
    group('代理商中心 $locale', () {
      final messages = _readArb(locale);

      test('包含全部 key 且文案非空', () {
        for (final key in keys) {
          expect(messages[key], isA<String>(), reason: '$locale 缺少 $key');
          expect((messages[key] as String).trim(), isNotEmpty,
              reason: '$locale: $key 为空');
        }
      });

      test('不得把英文文案原样复制到非英文语言包', () {
        final untranslated = keys
            .where((key) => messages[key] == en[key])
            .map((key) => key.substring(_prefix.length))
            .where((short) => !_allowSameAsEnglish.contains(short))
            .toList();
        expect(untranslated, isEmpty, reason: '$locale 仍为英文: $untranslated');
      });

      test('占位符与英文保持一致', () {
        for (final key in keys) {
          expect(
            _placeholders(messages[key] as String),
            _placeholders(en[key] as String),
            reason: '$locale: $key 占位符不一致',
          );
        }
      });
    });
  }

  test('越南语抽样文案已本地化', () {
    final vi = _readArb('vi');
    expect(vi['${_prefix}rebate_title'], 'Tỷ lệ hoàn hoa hồng hiện tại');
    expect(vi['${_prefix}module_promotion'], 'Công cụ quảng bá');
    expect(vi['${_prefix}uid_value'], 'UID {uid}');
  });
}
