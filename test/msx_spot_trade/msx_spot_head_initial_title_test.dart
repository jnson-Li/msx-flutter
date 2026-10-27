import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_head_market_widget.dart';

void main() {
  late bool previousNetworkBlocked;
  setUp(() {
    Lokalise.initMock();
    // 标题只读取传入配置，隔离共用组件的 ETF 后台配置请求，避免依赖网络和原生环境。
    previousNetworkBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
  });
  tearDown(() => MSXEnvironmentSwitchGate.blocked = previousNetworkBlocked);

  testWidgets('RWA cold start keeps a placeholder until real config arrives',
      (tester) async {
    await _pumpHead(tester);
    final initialState = tester.state(find.byType(MSXSpotHeadMarketWidget));
    expect(_title(tester), '--');
    expect(find.text('BTC/USDT'), findsNothing);

    // 复用首次加载的 State，模拟异步配置到达、刷新及配置清空，避免只验证静态文案。
    await _pumpHead(tester, config: _config());
    expect(tester.state(find.byType(MSXSpotHeadMarketWidget)), initialState);
    expect(_title(tester), 'AAPL.M/USDT');
    await _pumpHead(tester, config: _config(displayName: ''));
    expect(_title(tester), 'AAPL/USDT');
    await _pumpHead(tester);
    expect(_title(tester), '--');
    expect(find.text('BTC/USDT'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final config in [
    MSXSpotMarketConfig(),
    MSXSpotMarketConfig(symbol: 'aapl_usdt', displayName: 'AAPL.M/USDT'),
    _config()..state = MSXSpotMarketState.delisted,
    _config()..displayLevel = MSXSpotMarketDisplayLevel.none,
  ]) {
    testWidgets('RWA unusable config stays at placeholder: ${config.symbol}',
        (tester) async {
      await _pumpHead(tester, config: config);
      expect(_title(tester), '--');
      expect(tester.takeException(), isNull);
    });
  }

  for (final bizType in [MSXBizType.spot, MSXBizType.lever]) {
    testWidgets('ordinary ${bizType.name} keeps its BTC fallback',
        (tester) async {
      await _pumpHead(tester, product: MSXSpotProduct.spot, bizType: bizType);
      expect(_title(tester), 'BTC/USDT');
      await _pumpHead(tester,
          product: MSXSpotProduct.spot, bizType: bizType, config: _config());
      expect(_title(tester), 'AAPL.M/USDT');
      expect(tester.takeException(), isNull);
    });
  }
}

String? _title(WidgetTester tester) =>
    tester.widget<AutoSizeText>(find.byType(AutoSizeText)).data;

MSXSpotMarketConfig _config({String displayName = 'AAPL.M/USDT'}) =>
    MSXSpotMarketConfig(
      symbol: 'aapl_usdt',
      baseCurrency: 'aapl',
      quoteCurrency: 'usdt',
      displayName: displayName,
      state: MSXSpotMarketState.online,
      displayLevel: MSXSpotMarketDisplayLevel.full,
    );

Future<void> _pumpHead(
  WidgetTester tester, {
  MSXSpotProduct product = MSXSpotProduct.rwa,
  MSXSpotMarketConfig? config,
  MSXBizType bizType = MSXBizType.spot,
}) async {
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(
      body: MSXSpotHeadMarketWidget(
        product: product,
        bizType: bizType,
        symbolConfig: config,
        index: 0,
        jcMiniKlinePosition: MSXJCMiniKlinePosition.none,
        openSpotDrawer: (_) {},
        callback: () {},
        onMiniKlineClick: (_) {},
      ),
    ),
  ));
  await tester.pumpAndSettle();
}
