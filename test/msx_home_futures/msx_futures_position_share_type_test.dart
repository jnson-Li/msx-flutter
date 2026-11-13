import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_position_share_widget.dart';

/// 不同分享类型下海报标签与价格区的回归测试：
/// 海报改版后曾丢失按 type 区分的内容（history 的平均平仓价、leader/multiple 的专属文案）。
void main() {
  setUp(() async => Lokalise.initMock());

  MSXJCFuturesShareModel buildBean({MSXRecentDays? days, int positions = 0}) {
    final bean = MSXJCFuturesShareModel(
      positionSide: 'LONG',
      positionSideLabel: '做多',
      floatRealised: Decimal.parse('129.12'),
      title: 'AAPLUSD',
      futureType: '永续',
      leverage: 20,
      futuresRoiValue: '+18.52%',
      rawRoi: Decimal.parse('18.52'),
      value: '+129.12',
      buySymble: 'USDT',
      // history 场景下 openPrice 承载的是平均平仓价
      openPrice: '200.50',
      titleLabelName: '最新价格',
      newPriceText: '13.99',
      inviteCode: 'AVZNUFOL',
      inviteCodeImage: 'https://example.com/register?ref=AVZNUFOL',
      symbol: 'AAPLUSD',
      qrAddress: 'https://example.com/register?ref=AVZNUFOL',
      positions: positions,
    );
    bean.days = days;
    return bean;
  }

  Future<void> pumpPoster(
    WidgetTester tester,
    MSXFuturesShareType type,
    MSXJCFuturesShareModel bean, {
    String priceText = '180.25',
    bool showPNL = true,
    bool showRoi = false,
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Builder(
                builder: (context) => futuresPositionShareWidget(
                  context: context,
                  leverage: true,
                  type: type,
                  bean: bean,
                  shareTime: '2026-11-12 12:00',
                  priceText: priceText,
                  showPNL: showPNL,
                  showRoi: showRoi,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('position 展示开仓价与最新价，不展示平均平仓价', (tester) async {
    await pumpPoster(tester, MSXFuturesShareType.position, buildBean());

    expect(find.text('开仓价格 (USDT)'), findsOneWidget);
    expect(find.text('200.50'), findsOneWidget);
    expect(find.text('最新价格 (USDT)'), findsOneWidget);
    expect(find.text('13.99'), findsOneWidget);
    expect(find.textContaining('平仓均价'), findsNothing);
  });

  testWidgets('history 展示 priceText 作开仓价，并以 openPrice 作平均平仓价', (tester) async {
    await pumpPoster(tester, MSXFuturesShareType.history, buildBean());

    // 开仓价取历史委托开仓价 priceText，平均平仓价取 bean.openPrice
    expect(find.text('180.25'), findsOneWidget);
    expect(find.text('200.50'), findsOneWidget);
    // 不能再把 newPriceText 当作最新价展示
    expect(find.text('13.99'), findsNothing);
    expect(find.text('最新价格 (USDT)'), findsNothing);
    expect(find.text('开仓价格 (USDT)'), findsNothing);
  });

  testWidgets('multiple 展示总收益率与持仓数，没有币对名和价格区', (tester) async {
    // 只勾选收益率时，标题即收益率名称
    await pumpPoster(
        tester, MSXFuturesShareType.multiple, buildBean(positions: 7),
        showPNL: false, showRoi: true);

    expect(find.text('总收益率'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('AAPLUSD'), findsNothing);
    expect(find.text('最新价格 (USDT)'), findsNothing);
    expect(find.text('200.50'), findsNothing);
  });

  testWidgets('leader 展示跟单标题与近 N 天收益率，没有币对名和价格区', (tester) async {
    await pumpPoster(tester, MSXFuturesShareType.leader,
        buildBean(days: MSXRecentDays.lastSevenDay),
        showPNL: false, showRoi: true);

    expect(find.text('AAPLUSD'), findsNothing);
    expect(find.text('合约跟单'), findsOneWidget);
    expect(find.text('近7天收益率'), findsOneWidget);
    expect(find.text('最新价格 (USDT)'), findsNothing);
    expect(find.text('200.50'), findsNothing);
    expect(find.text('13.99'), findsNothing);
  });

  testWidgets('英文环境下方向与合约类型标签走本地化，不出现中文', (tester) async {
    // futureType 为空时使用本地化的永续兜底文案
    final bean = buildBean()..futureType = '';
    await pumpPoster(tester, MSXFuturesShareType.position, bean,
        locale: const Locale('en'));

    expect(find.text('L'), findsOneWidget);
    expect(find.text('Perp'), findsOneWidget);
    expect(find.text('多'), findsNothing);
    expect(find.text('永续'), findsNothing);
  });

  testWidgets('空单在英文环境显示 S，币对缺失时显示占位而非虚构标的', (tester) async {
    final bean = buildBean()
      ..positionSide = 'SHORT'
      ..title = ''
      ..symbol = '';
    await pumpPoster(tester, MSXFuturesShareType.position, bean,
        locale: const Locale('en'));

    expect(find.text('S'), findsOneWidget);
    expect(find.text('AAPLUSD'), findsNothing);
    expect(find.text('--'), findsOneWidget);
  });
}
