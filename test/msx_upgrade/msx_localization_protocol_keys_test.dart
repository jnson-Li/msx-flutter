import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';

// 服务端错误码属于协议：固定旧名称，不能随内部 UI getter 命名一起迁移。
const protocolKeys = <String>[
  'JU3_ACTIVITY_1001',
  'JU3_ACTIVITY_1002',
  'JU3_ACTIVITY_1003',
  'JU3_ACTIVITY_1004',
  'JU3_ACTIVITY_1005',
  'JU3_ACTIVITY_1006',
  'JU3_ACTIVITY_1007',
  'JU3_ACTIVITY_1008',
  'JU3_ACTIVITY_1009',
  'JU3_ACTIVITY_1010',
  'JU3_ACTIVITY_1011',
  'JU3_ACTIVITY_1012',
  'JU3_USER_0001',
  'JU3_USER_0002',
  'JU3_USER_1001',
  'JU3_USER_1002',
  'JU3_USER_1003',
  'JU3_USER_1004',
  'JU3_USER_1005',
  'JU3_USER_1006',
  'JU3_USER_1007',
  'JU3_USER_1008',
  'JU3_USER_1010',
  'JU3_USER_1011',
  'JU3_USER_1012',
  'JU3_USER_1013',
  'JU3_USER_1014',
  'JU3_USER_1015',
  'JU3_USER_1016',
  'JU3_USER_1017',
  'JU3_USER_1018',
  'JU3_USER_1019',
  'JU3_USER_BUSINESS_OPENED',
  'JU3_USER_UNDER_AUDIT',
  'JUCARD_APPLYING_FAILURE_CARD_UP_LIMIT',
  'JUCARD_SYSTEM_ERROR',
  'JUCARD_TOO_MANY_REQUESTS',
  'OTC_JU_PAY_000',
  'OTC_JU_PAY_001',
  'OTC_JU_PAY_002',
  'OTC_JU_PAY_003',
  'OTC_JU_PAY_004',
  'OTC_JU_PAY_005',
  'OTC_JU_PAY_006',
  'OTC_JU_PAY_007',
  'OTC_JU_PAY_008',
  'OTC_JU_PAY_009',
  'OTC_JU_PAY_010',
  'OTC_JU_PAY_011',
  'OTC_JU_PAY_012',
  'OTC_JU_PAY_013',
  'OTC_JU_PAY_014',
  'OTC_JU_PAY_015',
  'OTC_JU_PAY_016',
  'OTC_JU_PAY_017',
  'OTC_JU_PAY_018',
  'OTC_JU_PAY_019',
  'OTC_JU_PAY_020',
  'OTC_JU_PAY_022',
  'OTC_JU_PAY_023',
  'OTC_JU_PAY_024',
  'OTC_JU_PAY_025',
  'OTC_JU_PAY_026',
  'OTC_JU_PAY_027',
  'OTC_JU_PAY_028',
  'OTC_JU_PAY_029',
  'OTC_JU_PAY_030',
  'OTC_JU_PAY_031',
  'OTC_JU_PAY_032',
  'OTC_JU_PAY_033',
  'OTC_JU_PAY_034',
  'OTC_JU_PAY_035',
  'OTC_JU_PAY_036',
  'OTC_JU_PAY_037',
  'OTC_JU_PAY_038',
  'OTC_JU_PAY_039',
  'OTC_JU_PAY_040',
  'OTC_JU_PAY_041',
  'OTC_JU_PAY_042',
  'OTC_JU_PAY_043',
  'OTC_JU_PAY_044',
  'OTC_JU_PAY_045',
  'OTC_JU_PAY_046',
  'OTC_JU_PAY_047',
  'OTC_JU_PAY_048',
  'OTC_JU_PAY_049',
  'OTC_JU_PAY_050',
  'OTC_JU_PAY_051',
  'OTC_JU_PAY_052',
  'OTC_JU_PAY_053',
  'OTC_JU_PAY_054',
  'OTC_JU_PAY_055',
  'OTC_JU_PAY_056',
  'OTC_JU_PAY_057',
  'OTC_JU_PAY_058',
  'OTC_JU_PAY_059',
  'OTC_JU_PAY_061',
  'OTC_JU_PAY_062',
  'OTC_JU_PAY_063',
  'OTC_JU_PAY_064',
  'OTC_JU_PAY_065',
  'OTC_JU_PAY_066',
  'OTC_JU_PAY_067',
  'OTC_JU_PAY_068',
  'OTC_JU_PAY_069',
  'OTC_JU_PAY_070',
  'OTC_JU_PAY_100',
  'OTC_JU_PAY_999',
  'OTC_JU_PAY_AEON_1',
  'OTC_JU_PAY_AEON_1000',
  'OTC_JU_PAY_AEON_1001',
  'OTC_JU_PAY_AEON_1006',
  'OTC_JU_PAY_AEON_1011',
  'OTC_JU_PAY_AEON_1016',
  'OTC_JU_PAY_AEON_1017',
  'OTC_JU_PAY_AEON_1018',
  'OTC_JU_PAY_AEON_1033',
  'OTC_JU_PAY_AEON_1062',
  'TC_JU_PAY_060',
];

void main() {
  setUpAll(() async => Lokalise.initMock());
  final arbs = Directory('lib/l10n')
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.arb'))
      .toList();

  test('所有语言保留原协议 key，纯内部 UI 使用 MSX key', () {
    for (final file in arbs) {
      final messages = jsonDecode(file.readAsStringSync()) as Map;
      for (final key in protocolKeys) {
        expect(messages.containsKey(key), isTrue, reason: '${file.path}: $key');
      }
      expect(messages.containsKey('home_explore_msx'), isTrue);
      expect(messages.containsKey('home_explore_ju'), isFalse);
      expect(messages.containsKey('msx_card_apply_mine'), isTrue);
      expect(
        messages.keys.cast<String>().where((key) =>
            key.startsWith('jucard_') || key.startsWith('@jucard_')),
        isEmpty,
        reason: file.path,
      );
      expect(
        messages.keys.cast<String>().where((key) =>
            key.startsWith('jupay_') || key.startsWith('@jupay_')),
        isEmpty,
        reason: file.path,
      );
      expect(messages.containsKey('@msxpay_home_banner_title_one'), isTrue);
    }
  });

  // 使用真实语言包验证原协议码；命名参数沿用生成方法的入参契约，普通码走动态查找。
  for (final file in arbs) {
    final language = file.uri.pathSegments.last
        .replaceFirst('intl_', '')
        .replaceFirst('.arb', '');
    final parts = language.split('_');
    final locale = Locale(parts.first, parts.length > 1 ? parts[1] : null);
    testWidgets('$language 支付和卡片文案可通过新键读取', (tester) async {
      final messages = jsonDecode(file.readAsStringSync()) as Map;
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: Lt.supportedLocales,
        localizationsDelegates: Lt.localizationsDelegates,
        home: Builder(builder: (context) {
          expect(Lt.of(context).msxpay_payment, messages['msxpay_payment']);
          expect(Lt.of(context).msx_card_type, messages['msx_card_type']);
          expect(
            MSXLocalizationUtils.getString(
                context, 'msxpay_home_banner_title_one'),
            messages['msxpay_home_banner_title_one'],
          );
          return const SizedBox.shrink();
        }),
      ));
      await tester.pumpAndSettle();
    });

    testWidgets('$language 后端原错误码直接显示翻译，无需别名映射', (tester) async {
      final messages = jsonDecode(file.readAsStringSync()) as Map;
      final values = <String, String>{};
      String? withArgs;
      String? unknown;
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: Lt.supportedLocales,
        localizationsDelegates: Lt.localizationsDelegates,
        home: Builder(builder: (context) {
          for (final key in protocolKeys) {
            if (key == 'OTC_JU_PAY_041') {
              values[key] = Lt.of(context).OTC_JU_PAY_041('1', '2');
            } else if (key == 'OTC_JU_PAY_100') {
              values[key] = Lt.of(context).OTC_JU_PAY_100('3');
            } else {
              values[key] = MSXLocalizationUtils.getString(context, key);
            }
          }
          withArgs = MSXLocalizationUtils.getString(
              context, 'JU3_ACTIVITY_1012',
              args: ['3']);
          unknown = MSXLocalizationUtils.getString(context, 'unknown-key/path');
          return const SizedBox.shrink();
        }),
      ));
      await tester.pumpAndSettle();
      for (final key in protocolKeys) {
        final expected = (messages[key] as String)
            .replaceAll('{minAmount}', '1')
            .replaceAll('{maxAmount}', '2')
            .replaceAll('{timeout}', '3');
        expect(values[key], expected, reason: '$language: $key');
      }
      expect(withArgs,
          (messages['JU3_ACTIVITY_1012'] as String).replaceAll('{0}', '3'));
      expect(unknown, 'unknown_key_path');
    });
  }
}
