import 'dart:async';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';
import '../msx_fee_deduction/msx_fee_deduction_model_test.dart' show feeOverviewJson;
import '../msx_fee_deduction/msx_fee_deduction_controller_test.dart' show FakeFeeSource;

Widget _host(Widget child) => MaterialApp(
  locale:const Locale('zh','CN'), localizationsDelegates:Lt.localizationsDelegates,
  supportedLocales:Lt.supportedLocales, home:Scaffold(body:child));

// 固定原值在左、折后值在右，直接断言删除线和高亮，避免仅检查文案遗漏状态反转。
void _expectComparison(WidgetTester tester, String id, String original,
    String discounted, bool enabling) {
  final before = find.byKey(ValueKey('fee-rate-$id-original'));
  final after = find.byKey(ValueKey('fee-rate-$id-discounted'));
  final beforeText = tester.widget<Text>(before);
  final afterText = tester.widget<Text>(after);
  expect(beforeText.data, original);
  expect(afterText.data, discounted);
  expect(beforeText.style!.decoration,
      enabling ? TextDecoration.lineThrough : TextDecoration.none);
  expect(afterText.style!.decoration,
      enabling ? TextDecoration.none : TextDecoration.lineThrough);
  final title = tester.widget<Text>(find.text('SOL/USDT费率信息').evaluate().isNotEmpty
      ? find.text('SOL/USDT费率信息') : find.text('SOLUSDT费率信息'));
  expect((enabling ? afterText : beforeText).style!.color, title.style!.color);
  expect((enabling ? beforeText : afterText).style!.color,
      isNot(title.style!.color));
  expect(tester.getTopLeft(before).dx, lessThan(tester.getTopLeft(after).dx));
  // 无论是短占位符还是长费率，两值整体的右边缘都应与该行及余额右边缘一致。
  final row = find.byKey(ValueKey('fee-rate-$id'));
  final balance = find.byWidgetPredicate((widget) =>
      widget is Text && (widget.data?.endsWith(' MSX') ?? false));
  expect(tester.getBottomRight(after).dx,
      closeTo(tester.getBottomRight(row).dx, 0.01));
  expect(tester.getBottomRight(after).dx,
      closeTo(tester.getBottomRight(balance).dx, 0.01));
}

void _expectPreviewRates(WidgetTester tester, String product, bool enabling) {
  // 开启弹窗不展示状态说明与底部备注，费率比较和确认交互保持可见。
  expect(find.text('开启后理论费率'), findsNothing);
  expect(find.text('关闭后费率'), findsNothing);
  expect(find.text('设置异步生效，实际手续费以成交结果为准。余额不足或报价不可用时按原方式收费。'),
      findsNothing);
  expect(find.text('确认'), findsOneWidget);
  if (product.endsWith('SPOT')) {
    expect(find.text('Buy Order'), findsOneWidget);
    expect(find.text('Sell Order'), findsOneWidget);
    expect(find.text('Taker'), findsNothing);
    expect(find.text('Maker'), findsNothing);
    _expectComparison(tester, 'buy', '0.3%', '0.225%', enabling);
    _expectComparison(tester, 'sell', '0.2%', '0.15%', enabling);
  } else {
    expect(find.text('Taker'), findsOneWidget);
    expect(find.text('Maker'), findsOneWidget);
    expect(find.text('Buy Order'), findsNothing);
    expect(find.text('Sell Order'), findsNothing);
    _expectComparison(tester, 'futures-taker', '0.4%', '0.3%', enabling);
    _expectComparison(tester, 'futures-maker', '0.2%', '0.15%', enabling);
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  // 四个交易模块开启需确认、关闭直提，两个入口在接口受理后同步服务端状态。
  for (final product in ['CRYPTO_SPOT','RWA_SPOT','CRYPTO_FUTURES','RWA_FUTURES']) {
    testWidgets('$product confirms enable and saves disable without a sheet',
        (tester) async {
      final source = FakeFeeSource();
      final controller = MSXFeeDeductionController(source:source,
          accountIdentity:()=> 'account-a');
      addTearDown(controller.dispose);
      await controller.load(MSXFeeDeductionTarget(productLine:product,
          symbolId:'640',symbol:'sol_usdt',scope:product));
      await tester.pumpWidget(_host(Column(children:[
        MSXTradeFeeDeduction(controller:controller),
        MSXTradeFeeDeduction(controller:controller),
      ])));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoSwitch),findsNWidgets(2));
      await tester.tap(find.byType(CupertinoSwitch).first);
      await tester.pumpAndSettle();
      expect(find.text('开启后理论费率'),findsNothing);
      _expectPreviewRates(tester, product, true);
      expect(find.text('128.56 MSX'),findsOneWidget);
      expect(controller.overview!.enabled,false);
      expect(source.keys,isEmpty);
      await tester.ensureVisible(find.text('确认'));
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      expect(controller.overview!.enabled,true);
      expect(tester.widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch))
          .every((widget)=>widget.value),true);
      expect(source.keys.length,1);
      await tester.tap(find.byType(CupertinoSwitch).first);
      await tester.pumpAndSettle();
      expect(find.text('确认'),findsNothing);
      expect(find.text('SOL/USDT费率信息'),findsNothing);
      expect(find.text('SOLUSDT费率信息'),findsNothing);
      expect(controller.overview!.enabled,false);
      expect(tester.widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch))
          .every((widget)=>!widget.value),true);
      expect(source.keys.length,2);
      expect(source.bodies.last, {
        'productLine': product, 'enabled': false, 'expectedVersion': '1',
      });
      expect(tester.takeException(),isNull);
    });
  }

  // 余额为零时仍需正常预览；取消不请求，确认后才由服务端接受或拒绝。
  for (final product in ['CRYPTO_SPOT', 'RWA_SPOT',
      'CRYPTO_FUTURES', 'RWA_FUTURES']) {
    for (final rejected in [false, true]) {
      testWidgets('$product zero-balance confirmation delegates saving: rejected=$rejected',
          (tester) async {
        final source = FakeFeeSource();
        final json = feeOverviewJson(productLine: product);
        (json['msx'] as Map)['available'] = '0';
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(json);
        if (rejected) {
          source.write = (_) async => throw MSXJCBizError.jc3(
            requestOptions: RequestOptions(path: '/preference'), code: '500', ma: [],
            reason: 'fee_deduction_msx_insufficient');
        }
        final controller = MSXFeeDeductionController(source: source,
            accountIdentity: () => 'account-a');
        addTearDown(controller.dispose);
        await controller.load(MSXFeeDeductionTarget(productLine: product,
            symbolId: '640', symbol: 'sol_usdt', scope: product));
        await tester.pumpWidget(_host(MSXTradeFeeDeduction(controller: controller)));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        _expectPreviewRates(tester, product, true);
        expect(source.keys, isEmpty);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(source.keys, isEmpty);
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('确认'));
        await tester.tap(find.text('确认'));
        await tester.pumpAndSettle();
        expect(source.keys, hasLength(1));
        expect(controller.overview!.enabled, !rejected);
        expect(find.text('MSX 可用余额不足，请先划入当前合约账户'), findsNothing);
        expect(find.text('MSX 可用余额不足，请先充值或划入 MSX'), findsNothing);
        if (rejected) {
          await tester.tap(find.byType(CupertinoSwitch));
          await tester.pumpAndSettle();
          expect(find.text('确认'), findsOneWidget);
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
          expect(source.keys, hasLength(1));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  // 缺少 MSX 元数据或资产用途不同，四类交易仍应先确认，再由保存接口处理。
  for (final product in ['CRYPTO_SPOT', 'RWA_SPOT',
      'CRYPTO_FUTURES', 'RWA_FUTURES']) {
    for (final msx in [null, <String, dynamic>{},
        {'available': '100'}, {'available': '100', 'assetUsage': 'MARGIN'}]) {
      testWidgets('$product confirms without local asset restrictions: $msx',
          (tester) async {
        final source = FakeFeeSource();
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(
          feeOverviewJson(productLine: product)..['msx'] = msx);
        final controller = MSXFeeDeductionController(source: source,
            accountIdentity: () => 'account-a');
        addTearDown(controller.dispose);
        await controller.load(MSXFeeDeductionTarget(productLine: product,
            symbolId: '640', symbol: 'sol_usdt', scope: product));
        await tester.pumpWidget(_host(MSXTradeFeeDeduction(controller: controller)));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        expect(find.text('确认'), findsOneWidget);
        expect(find.text('当前 MSX 资产不支持手续费抵扣，请联系客服'), findsNothing);
        expect(find.text('暂时无法确认 MSX 余额，请稍后重试'), findsNothing);
        expect(source.keys, isEmpty);
        await tester.ensureVisible(find.text('确认'));
        await tester.tap(find.text('确认'));
        await tester.pumpAndSettle();
        expect(source.keys, hasLength(1));
        expect(controller.overview!.enabled, true);
        expect(tester.takeException(), isNull);
      });
    }
  }

  // 现货买卖行固定取各自 Maker；Taker 和顶层费率故意不同，防止错误回退。
  for (final product in ['CRYPTO_SPOT', 'RWA_SPOT']) {
    for (final initiallyEnabled in [false, true]) {
      testWidgets('$product directional Maker preview only on enable: enabled=$initiallyEnabled',
          (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final source = FakeFeeSource();
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(
          feeOverviewJson(productLine: product, enabled: initiallyEnabled)
            ..['buy'] = {'makerRate': '0.001', 'discountedMakerRate': '0.00075',
              'takerRate': '0.009', 'discountedTakerRate': '0.00675'});
        final controller = MSXFeeDeductionController(source: source,
            accountIdentity: () => 'account-a');
        addTearDown(controller.dispose);
        await controller.load(MSXFeeDeductionTarget(productLine: product,
            symbolId: '640', symbol: 'sol_usdt', scope: product));
        await tester.pumpWidget(_host(MSXTradeFeeDeduction(controller: controller)));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        if (initiallyEnabled) {
          expect(find.text('确认'), findsNothing);
          expect(find.byKey(const ValueKey('fee-rate-buy')), findsNothing);
          expect(source.bodies.single['enabled'], false);
          expect(controller.overview!.enabled, false);
          expect(tester.takeException(), isNull);
          return;
        }
        _expectComparison(tester, 'buy', '0.1%', '0.075%', !initiallyEnabled);
        _expectComparison(tester, 'sell', '0.2%', '0.15%', !initiallyEnabled);
        expect(find.text('Buy Order'), findsOneWidget);
        expect(find.text('Sell Order'), findsOneWidget);
        expect(find.text('0.9%'), findsNothing);
        expect(find.text('0.675%'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      });
    }
  }

  for (final product in ['CRYPTO_SPOT', 'RWA_SPOT']) {
    testWidgets('$product missing Maker never falls back to Taker', (tester) async {
      final source = FakeFeeSource();
      source.read = (_) async => MSXFeeDeductionOverview.fromJson(
        feeOverviewJson(productLine: product)
          ..['buy'] = {'takerRate': '0.009', 'discountedTakerRate': '0.00675'});
      final controller = MSXFeeDeductionController(source: source,
          accountIdentity: () => 'account-a');
      addTearDown(controller.dispose);
      await controller.load(MSXFeeDeductionTarget(productLine: product,
          symbolId: '640', symbol: 'sol_usdt', scope: product));
      await tester.pumpWidget(_host(MSXTradeFeeDeduction(controller: controller)));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();
      _expectComparison(tester, 'buy', '--', '--', true);
      _expectComparison(tester, 'sell', '0.2%', '0.15%', true);
      expect(find.text('0.9%'), findsNothing);
      expect(find.text('0.675%'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    });
  }

  // 零费率仍显示两份，缺失费率保持未知；两者不能因值相同而省略比较状态。
  for (final product in ['CRYPTO_SPOT', 'RWA_SPOT',
      'CRYPTO_FUTURES', 'RWA_FUTURES']) {
    for (final initiallyEnabled in [false, true]) {
      testWidgets('$product zero and missing rates do not block toggling: enabled=$initiallyEnabled',
          (tester) async {
        final source = FakeFeeSource();
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(
          feeOverviewJson(productLine: product, enabled: initiallyEnabled)
            ..['buy'] = {'makerRate': '0', 'discountedMakerRate': '0',
              'takerRate': '-0.00001', 'discountedTakerRate': '-0.00001'}
            ..remove('sell')
            ..['makerRate'] = '0'
            ..['discountedMakerRate'] = '0'
            ..['takerRate'] = '-0.00001'
            ..['discountedTakerRate'] = '-0.00001');
        final controller = MSXFeeDeductionController(source: source,
            accountIdentity: () => 'account-a');
        addTearDown(controller.dispose);
        await controller.load(MSXFeeDeductionTarget(productLine: product,
            symbolId: '640', symbol: 'sol_usdt', scope: product));
        await tester.pumpWidget(_host(MSXTradeFeeDeduction(
            controller: controller)));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        if (initiallyEnabled) {
          expect(find.text('确认'), findsNothing);
          expect(find.byKey(const ValueKey('fee-rate-buy')), findsNothing);
          expect(find.byKey(const ValueKey('fee-rate-futures-taker')), findsNothing);
          expect(source.bodies.single['enabled'], false);
          expect(controller.overview!.enabled, false);
          expect(tester.takeException(), isNull);
          return;
        }
        if (product.endsWith('SPOT')) {
          _expectComparison(tester, 'buy', '0%', '0%', !initiallyEnabled);
          _expectComparison(tester, 'sell', '--', '--', !initiallyEnabled);
        } else {
          _expectComparison(tester, 'futures-maker', '0%', '0%', !initiallyEnabled);
          _expectComparison(tester, 'futures-taker', '-0.001%', '-0.001%',
              !initiallyEnabled);
        }
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      });
    }
  }

  // 合约缺失顶层费率时显示未知，即使 buy/sell 非空也不能套用方向费率。
  for (final product in ['CRYPTO_FUTURES', 'RWA_FUTURES']) {
    for (final initiallyEnabled in [false, true]) {
      testWidgets('$product missing top-level rates preview only on enable: enabled=$initiallyEnabled',
          (tester) async {
        final source = FakeFeeSource();
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(
          feeOverviewJson(productLine: product, enabled: initiallyEnabled)
            ..remove('makerRate')..remove('takerRate')
            ..remove('discountedMakerRate')..remove('discountedTakerRate'));
        final controller = MSXFeeDeductionController(source: source,
            accountIdentity: () => 'account-a');
        addTearDown(controller.dispose);
        await controller.load(MSXFeeDeductionTarget(productLine: product,
            symbolId: '640', symbol: 'sol_usdt', scope: product));
        await tester.pumpWidget(_host(MSXTradeFeeDeduction(controller: controller)));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        if (initiallyEnabled) {
          expect(find.text('确认'), findsNothing);
          expect(find.byKey(const ValueKey('fee-rate-futures-taker')), findsNothing);
          expect(source.bodies.single['enabled'], false);
          expect(controller.overview!.enabled, false);
          expect(tester.takeException(), isNull);
          return;
        }
        _expectComparison(tester, 'futures-taker', '--', '--', !initiallyEnabled);
        _expectComparison(tester, 'futures-maker', '--', '--', !initiallyEnabled);
        expect(find.text('Taker'), findsOneWidget);
        expect(find.text('Maker'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      });
    }
  }

  // 四类交易按运营配置显隐；已开启的偏好也不能绕过后台关闭状态。
  for (final product in ['CRYPTO_SPOT', 'RWA_SPOT',
      'CRYPTO_FUTURES', 'RWA_FUTURES']) {
    testWidgets('$product follows operator visibility configuration', (tester) async {
      final source = FakeFeeSource();
      final controller = MSXFeeDeductionController(source: source,
          accountIdentity: () => 'account-a');
      addTearDown(controller.dispose);
      final target = MSXFeeDeductionTarget(productLine: product, symbolId: '640',
          symbol: 'sol_usdt', scope: product);
      await tester.pumpWidget(_host(MSXTradeFeeDeduction(controller: controller)));
      for (final lineEnabled in [false, true, false]) {
        for (final enabled in [false, true]) {
          source.read = (_) async => MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(productLine: product, lineEnabled: lineEnabled, enabled: enabled)
              ..['discountRatio'] = '0');
          await controller.load(target);
          await tester.pumpAndSettle();
          if (lineEnabled) {
            expect(find.byType(CupertinoSwitch), findsOneWidget);
            final toggle = tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch));
            expect(toggle.value, enabled);
            expect(toggle.onChanged, isNotNull);
          } else {
            expect(find.byType(CupertinoSwitch), findsNothing);
            expect(find.text('手续费抵扣'), findsNothing);
          }
          expect(controller.overview!.enabled, enabled);
          expect(source.bodies, isEmpty);
        }
      }
      controller.clear();
      await tester.pump();
      expect(find.byType(CupertinoSwitch), findsNothing);
      expect(find.text('手续费抵扣'), findsNothing);
    });
  }

  // 后端 symbol 是协议标识，标题必须保留当前产品配置中的币对展示名。
  for (final entry in {
    'CRYPTO_SPOT': 'SOL/USDT',
    'RWA_SPOT': 'AAPL.M/USDT',
    'CRYPTO_FUTURES': 'SOLUSDT',
    'RWA_FUTURES': 'AAPLUSDT',
  }.entries) {
    testWidgets('${entry.key} fee sheet uses the current pair display name',
        (tester) async {
      final source = FakeFeeSource();
      final controller = MSXFeeDeductionController(
        source: source, accountIdentity: () => 'account-a');
      addTearDown(controller.dispose);
      await controller.load(MSXFeeDeductionTarget(productLine: entry.key,
        symbolId: '640', symbol: 'raw_protocol_symbol', scope: entry.key,
        displayName: entry.value));
      await tester.pumpWidget(_host(MSXTradeFeeDeduction(
        controller: controller)));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();
      expect(find.text('${entry.value}费率信息'), findsOneWidget);
      expect(find.text('sol_usdt费率信息'), findsNothing);
      expect(find.text('raw_protocol_symbol费率信息'), findsNothing);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    });
  }

  // 业务拒绝和超时均保留原状态；开启重试仍可确认/取消，关闭重试不再弹框。
  for (final product in ['CRYPTO_SPOT', 'RWA_SPOT',
      'CRYPTO_FUTURES', 'RWA_FUTURES']) {
    for (final initiallyEnabled in [false, true]) {
      for (final timedOut in [false, true]) {
        testWidgets('$product retries failed saves with enable-only confirmation: '
            'enabled=$initiallyEnabled timeout=$timedOut', (tester) async {
          final source = FakeFeeSource();
          source.read = (_) async => MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(productLine: product, enabled: initiallyEnabled));
          final controller = MSXFeeDeductionController(source: source,
            accountIdentity: () => 'account-a');
          addTearDown(controller.dispose);
          await controller.load(MSXFeeDeductionTarget(productLine: product,
            symbolId: '640', symbol: 'sol_usdt', scope: product));
          source.write = (_) async {
            if (timedOut) throw TimeoutException('save timeout');
            throw MSXJCBizError.jc3(
              requestOptions: RequestOptions(path: '/preference'),
              code: '500', ma: [], reason: product.endsWith('FUTURES')
                  ? 'fee_deduction_account_mismatch'
                  : 'FEE_DEDUCTION_USER_NOT_FOUND');
          };
          await tester.pumpWidget(_host(MSXTradeFeeDeduction(
            controller: controller)));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(CupertinoSwitch));
          await tester.pumpAndSettle();
          if (!initiallyEnabled) {
            expect(source.keys, isEmpty);
            await tester.ensureVisible(find.text('确认'));
            await tester.tap(find.text('确认'));
            await tester.pumpAndSettle();
          } else {
            expect(find.text('确认'), findsNothing);
          }
          expect(source.keys, hasLength(1));
          expect(controller.overview!.enabled, initiallyEnabled);
          expect(controller.retryPending, timedOut);

          source.write = null;
          await tester.tap(find.byType(CupertinoSwitch));
          await tester.pumpAndSettle();
          if (!initiallyEnabled) {
            _expectPreviewRates(tester, product, true);
            expect(source.keys, hasLength(1));
            await tester.tapAt(const Offset(10, 10));
            await tester.pumpAndSettle();
            expect(source.keys, hasLength(1));
            expect(controller.overview!.enabled, initiallyEnabled);

            await tester.tap(find.byType(CupertinoSwitch));
            await tester.pumpAndSettle();
            expect(find.text('确认'), findsOneWidget);
            await tester.ensureVisible(find.text('确认'));
            await tester.tap(find.text('确认'));
            await tester.pumpAndSettle();
          } else {
            expect(find.text('确认'), findsNothing);
            expect(find.byKey(const ValueKey('fee-rate-buy')), findsNothing);
            expect(find.byKey(const ValueKey('fee-rate-futures-taker')), findsNothing);
          }
          expect(source.keys, hasLength(2));
          if (timedOut) {
            expect(source.keys.last, source.keys.first);
          } else {
            expect(source.keys.last, isNot(source.keys.first));
          }
          expect(source.bodies.last, source.bodies.first);
          expect(controller.overview!.enabled, !initiallyEnabled);
          expect(controller.retryPending, false);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

}
