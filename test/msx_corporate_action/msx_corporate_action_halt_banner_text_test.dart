import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_halt_banner_text.dart';

MSXCorporateActionHaltStatus _status({
  bool halted = false,
  String type = 'SPLIT',
  String ratio = '1:10',
  String exDate = '2026-11-20',
  bool withNext = true,
}) =>
    MSXCorporateActionHaltStatus(
      halted: halted,
      next: withNext
          ? MSXCorporateActionHaltNext(
              type: type, ratioText: ratio, exDate: exDate)
          : null,
    );

MSXCorporateActionHaltStatus _dividend({
  String amount = '0.175',
  String exDate = '2026-11-20',
}) =>
    MSXCorporateActionHaltStatus(
      halted: false,
      next: MSXCorporateActionHaltNext(
          type: 'DIVIDEND',
          ratioText: '',
          exDate: exDate,
          dividendPerShare: amount),
    );

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  /// 在指定语言下计算横幅文案
  Future<String?> textOf(
    WidgetTester tester,
    MSXCorporateActionHaltStatus status, {
    String? companyName = '苹果',
    String? symbolCode = 'AAPL',
    Locale locale = const Locale('zh', 'CN'),
    bool includeDividend = true,
  }) async {
    String? result;
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (context) {
        result = msxCorporateActionHaltBannerText(context, status,
            companyName: companyName,
            symbolCode: symbolCode,
            includeDividend: includeDividend);
        return const SizedBox();
      }),
    ));
    // 本地化资源异步加载完成后才会构建 home
    await tester.pump();
    return result;
  }

  group('RWA 合约：不展示派息预告', () {
    testWidgets('派息 next 不展示横幅', (tester) async {
      expect(await textOf(tester, _dividend(), includeDividend: false), isNull);
    });

    testWidgets('停牌、拆股、合股仍正常展示', (tester) async {
      expect(
          await textOf(tester, _status(halted: true), includeDividend: false),
          '公司行动停牌中');
      expect(await textOf(tester, _status(), includeDividend: false),
          contains('1:10 拆股'));
      expect(
          await textOf(tester, _status(type: 'REVERSE_SPLIT', ratio: '10:1'),
              includeDividend: false),
          contains('10:1 合股'));
    });

    testWidgets('停牌时即使 next 是派息也展示停牌文案', (tester) async {
      const status = MSXCorporateActionHaltStatus(
          halted: true,
          next: MSXCorporateActionHaltNext(
              type: 'DIVIDEND',
              ratioText: '',
              exDate: '2026-11-20',
              dividendPerShare: '0.175'));
      expect(await textOf(tester, status, includeDividend: false), '公司行动停牌中');
    });
  });

  group('停牌优先', () {
    testWidgets('halted 为 true：展示「公司行动停牌中」', (tester) async {
      expect(await textOf(tester, _status(halted: true, withNext: false)),
          '公司行动停牌中');
    });

    testWidgets('halted 为 true 时即使有 next 也只展示停牌文案', (tester) async {
      expect(await textOf(tester, _status(halted: true)), '公司行动停牌中');
    });

    testWidgets('停牌文案随语言切换', (tester) async {
      expect(
          await textOf(tester, _status(halted: true, withNext: false),
              locale: const Locale('en')),
          'Trading halted due to corporate action');
    });
  });

  group('未停牌且有 next：预告文案', () {
    testWidgets('拆股：用 next 的比例和除权日，公司名和代码来自场景', (tester) async {
      expect(
          await textOf(tester, _status()),
          '公司行动提醒：苹果（AAPL）将于美东时间 2026-11-20 执行 1:10 拆股。'
          '拆股期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。');
    });

    testWidgets('合股：类型为 REVERSE_SPLIT 时使用合股文案', (tester) async {
      expect(
          await textOf(tester, _status(type: 'REVERSE_SPLIT', ratio: '10:1')),
          '公司行动提醒：苹果（AAPL）将于美东时间 2026-11-20 执行 10:1 合股。'
          '合股期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。');
    });

    testWidgets('派息：type 为 DIVIDEND 时用每股金额，单位固定 USD', (tester) async {
      expect(await textOf(tester, _dividend()),
          '公司行动提醒：苹果（AAPL）将于美东时间 2026-11-20 执行现金派息，每股 0.175 USD。');
    });

    testWidgets('派息文案随语言切换，金额与单位不变', (tester) async {
      final text = await textOf(tester, _dividend(),
          companyName: 'Apple', locale: const Locale('en'));
      expect(text, contains('Apple (AAPL)'));
      expect(text, contains('0.175 USD'));
      expect(text, contains('2026-11-20'));
      expect(text, isNot(contains('派息')));
      for (final locale in Lt.supportedLocales) {
        final localized = await textOf(tester, _dividend(), locale: locale);
        expect(localized, contains('0.175'), reason: '$locale');
        expect(localized, contains('USD'), reason: '$locale');
        expect(localized, contains('2026-11-20'), reason: '$locale');
        expect(localized, isNot(contains('{')), reason: '$locale');
      }
    });

    testWidgets('派息金额按十进制原样展示，不经过浮点', (tester) async {
      expect(await textOf(tester, _dividend(amount: '0.00005')),
          contains('每股 0.00005 USD'));
      expect(await textOf(tester, _dividend(amount: '12345678.123456789')),
          contains('每股 12345678.123456789 USD'));
    });

    testWidgets('预告文案随语言切换，值仍来自 next 和场景', (tester) async {
      final split = await textOf(tester, _status(),
          companyName: 'Apple', locale: const Locale('en'));
      expect(split, contains('Apple (AAPL)'));
      expect(split, contains('1:10'));
      expect(split, contains('2026-11-20'));
      expect(split, isNot(contains('拆股')));

      final reverse = await textOf(
          tester, _status(type: 'REVERSE_SPLIT', ratio: '10:1'),
          companyName: 'Apple', locale: const Locale('en'));
      expect(reverse, contains('10:1'));
      expect(reverse, contains('reverse'));
    });

    testWidgets('公司名为空或 -- 时用代码代替', (tester) async {
      for (final name in [null, '', '  ', '--']) {
        expect(await textOf(tester, _status(), companyName: name),
            contains('AAPL（AAPL）'),
            reason: '$name');
      }
    });
  });

  group('next 缺失数据项用 - 占位，仍展示横幅', () {
    testWidgets('拆股缺少比例：比例位置显示 -', (tester) async {
      expect(
          await textOf(tester, _status(ratio: '')),
          '公司行动提醒：苹果（AAPL）将于美东时间 2026-11-20 执行 - 拆股。'
          '拆股期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。');
    });

    testWidgets('合股缺少日期：日期位置显示 -', (tester) async {
      expect(
          await textOf(tester,
              _status(type: 'REVERSE_SPLIT', ratio: '10:1', exDate: '')),
          '公司行动提醒：苹果（AAPL）将于美东时间 - 执行 10:1 合股。'
          '合股期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。');
    });

    testWidgets('派息缺少每股金额：金额位置显示 -，单位仍是 USD', (tester) async {
      expect(await textOf(tester, _dividend(amount: '')),
          '公司行动提醒：苹果（AAPL）将于美东时间 2026-11-20 执行现金派息，每股 - USD。');
    });

    testWidgets('派息金额为零、负数或非法时同样用 - 占位', (tester) async {
      for (final amount in ['0', '-1', 'abc', 'NaN']) {
        expect(await textOf(tester, _dividend(amount: amount)),
            contains('每股 - USD'),
            reason: amount);
      }
    });

    testWidgets('多项同时缺失：每项各自占位', (tester) async {
      expect(await textOf(tester, _dividend(amount: '', exDate: '')),
          '公司行动提醒：苹果（AAPL）将于美东时间 - 执行现金派息，每股 - USD。');
      expect(await textOf(tester, _status(ratio: '', exDate: '')),
          contains('美东时间 - 执行 - 拆股'));
    });

    testWidgets('占位同样适用于其他语言', (tester) async {
      final text = await textOf(tester, _dividend(amount: ''),
          companyName: 'Apple', locale: const Locale('en'));
      expect(text, contains('- USD per share'));
    });

    testWidgets('拆股的比例缺失时不借用派息金额', (tester) async {
      const status = MSXCorporateActionHaltStatus(
        halted: false,
        next: MSXCorporateActionHaltNext(
            type: 'SPLIT',
            ratioText: '',
            exDate: '2026-11-20',
            dividendPerShare: '0.175'),
      );
      final text = await textOf(tester, status);
      expect(text, contains('执行 - 拆股'));
      expect(text, isNot(contains('0.175')));
    });
  });

  group('不展示横幅', () {
    testWidgets('没有 next 且未停牌', (tester) async {
      expect(await textOf(tester, _status(withNext: false)), isNull);
    });

    testWidgets('next 类型缺失或未知，无法选择文案，不展示', (tester) async {
      for (final type in ['', 'OTHER', 'CASH']) {
        expect(await textOf(tester, _status(type: type)), isNull, reason: type);
      }
    });

    testWidgets('场景没有提供代码时不展示预告', (tester) async {
      expect(await textOf(tester, _status(), symbolCode: null), isNull);
      expect(await textOf(tester, _status(), symbolCode: ' '), isNull);
    });

    testWidgets('没有任何公司行动', (tester) async {
      expect(await textOf(tester, MSXCorporateActionHaltStatus.none), isNull);
    });
  });
}
