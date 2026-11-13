import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_copy_trade_share_widget.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_position_share_widget.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// 跟单海报背景，使用真实资源避免空路径加载异常。
const kCopyTradeBg = 'assets/msxImage/msx_futures_share_poster_bg_1.webp';

/// 弹窗高度超过测试视口时，先把目标滚动到可见区域再点击，避免点击落空。
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

void main() {
  setUp(() async => Lokalise.initMock());

  Widget buildTestApp(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  MSXJCFuturesShareModel createMockShareModel({
    String title = 'AAPLUSD',
    String positionSide = 'LONG',
    int leverage = 20,
    String floatRealised = '129.12',
    String rawRoi = '18.52',
    String value = '+129.12',
    String futuresRoiValue = '+18.52%',
    String openPrice = '12893.99',
    String newPriceText = '13.99',
    String inviteCode = 'AVZNUFOL',
    String qrAddress = 'https://test.msxzcun.click/register?ref=AVZNUFOL',
  }) {
    return MSXJCFuturesShareModel(
      positionSide: positionSide,
      positionSideLabel: positionSide == 'LONG' ? '做多' : '做空',
      floatRealised: Decimal.parse(floatRealised),
      title: title,
      futureType: '永续',
      leverage: leverage,
      futuresRoiValue: futuresRoiValue,
      rawRoi: Decimal.parse(rawRoi),
      value: value,
      buySymble: 'USDT',
      openPrice: openPrice,
      titleLabelName: '最新价格',
      newPriceText: newPriceText,
      inviteCode: inviteCode,
      inviteCodeImage: qrAddress,
      symbol: title,
      qrAddress: qrAddress,
    );
  }

  group('futuresPositionShareWidget 海报卡片测试', () {
    testWidgets('正常渲染标的、永续/多/20x标签、盈亏与价格信息', (tester) async {
      final model = createMockShareModel();

      await tester.pumpWidget(
        buildTestApp(
          Builder(builder: (context) {
            return futuresPositionShareWidget(
              context: context,
              leverage: true,
              type: MSXFuturesShareType.position,
              bean: model,
              shareTime: '2026-11-12 12:00',
              priceText: '12893.99',
              showRoi: false,
            );
          }),
        ),
      );
      await tester.pump();

      // 标的名与标签
      expect(find.text('AAPLUSD'), findsOneWidget);
      expect(find.textContaining('永续'), findsOneWidget);
      expect(find.textContaining('多'), findsOneWidget);
      expect(find.textContaining('20x'), findsOneWidget);

      // 默认展示盈亏数值与开仓/最新价格
      expect(find.text('盈亏 (USDT)'), findsOneWidget);
      expect(find.text('开仓价格 (USDT)'), findsOneWidget);
      expect(find.text('最新价格 (USDT)'), findsOneWidget);
      expect(find.text('+129.12'), findsOneWidget);
      expect(find.text('12893.99'), findsOneWidget);
      expect(find.text('13.99'), findsOneWidget);

      // 底部邀请码及奖励文案与二维码
      expect(find.textContaining('AVZNUFOL'), findsOneWidget);
      // 第二行为组件默认的扫码提示，纯文本、无奖励高亮
      expect(find.text('扫码下载MSX，随时随地开启交易'), findsOneWidget);
      expect(find.textContaining(r'$10,000'), findsNothing);
      expect(find.byType(QrImageView), findsOneWidget);
    });

    testWidgets('只勾选收益率时海报以收益率为主值', (tester) async {
      final model = createMockShareModel();

      await tester.pumpWidget(
        buildTestApp(
          Builder(builder: (context) {
            return futuresPositionShareWidget(
              context: context,
              leverage: true,
              type: MSXFuturesShareType.position,
              bean: model,
              shareTime: '2026-11-12 12:00',
              priceText: '12893.99',
              showPNL: false,
              showRoi: true,
            );
          }),
        ),
      );
      await tester.pump();

      // 展示收益率数值，而不是金额
      expect(find.text('+18.52%'), findsOneWidget);
      expect(find.text('收益率'), findsOneWidget);
      expect(find.text('+129.12'), findsNothing);
    });

    testWidgets('同时勾选盈亏和收益率时，盈亏为主值、收益率在下方，并分别按正负着色', (tester) async {
      // 盈利但收益率为负，验证两行颜色各自按自身正负取值
      final model = createMockShareModel(
        floatRealised: '915629.12',
        value: '+915,629.12',
        rawRoi: '-1.5',
        futuresRoiValue: '-1.50%',
      );

      late BuildContext ctx;
      await tester.pumpWidget(
        buildTestApp(
          Builder(builder: (context) {
            ctx = context;
            return futuresPositionShareWidget(
              context: context,
              leverage: true,
              type: MSXFuturesShareType.position,
              bean: model,
              shareTime: '2026-11-12 12:00',
              priceText: '12893.99',
              showPNL: true,
              showRoi: true,
            );
          }),
        ),
      );
      await tester.pump();

      expect(find.text('盈亏/收益率 (USDT)'), findsOneWidget);
      final pnl = tester.widget<Text>(find.text('+915,629.12'));
      final roi = tester.widget<Text>(find.text('-1.50%'));
      expect(pnl.style?.fontSize, greaterThan(roi.style!.fontSize!));
      expect(pnl.style?.color, ctx.cvColors().positive);
      expect(roi.style?.color, ctx.cvColors().negative);
    });

    testWidgets('长币对名在窄宽度下省略显示，不产生布局溢出', (tester) async {
      final model = createMockShareModel(title: '1000PEPEUSDT1000PEPEUSDT');

      await tester.pumpWidget(
        buildTestApp(
          SizedBox(
            width: 320,
            child: Builder(builder: (context) {
              return futuresPositionShareWidget(
                context: context,
                leverage: true,
                type: MSXFuturesShareType.position,
                bean: model,
                shareTime: '2026-11-12 12:00',
                priceText: '12893.99',
              );
            }),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('20x'), findsOneWidget);
    });

    testWidgets('空单与负收益时正常渲染空标签与负数数值', (tester) async {
      final model = createMockShareModel(
        positionSide: 'SHORT',
        floatRealised: '-50.0',
        rawRoi: '-5.2',
        value: '-50.00',
        futuresRoiValue: '-5.20%',
      );

      await tester.pumpWidget(
        buildTestApp(
          Builder(builder: (context) {
            return futuresPositionShareWidget(
              context: context,
              leverage: true,
              type: MSXFuturesShareType.position,
              bean: model,
              shareTime: '2026-11-12 12:00',
              priceText: '100.0',
              showRoi: false,
            );
          }),
        ),
      );
      await tester.pump();

      expect(find.textContaining('空'), findsOneWidget);
      expect(find.text('-50.00'), findsOneWidget);
    });

    testWidgets('copyTradeShareWidget 展示跟单海报专属字段，并按开关隐藏杠杆、收益额和价格',
        (tester) async {
      final model = createMockShareModel();

      Future<void> pumpPoster({
        required bool showLeverage,
        required bool showPNL,
        required bool showPrice,
      }) async {
        await tester.pumpWidget(
          buildTestApp(
            Builder(builder: (context) {
              return copyTradeShareWidget(
                context: context,
                leverage: true,
                type: MSXFuturesShareType.position,
                bean: model,
                priceText: '12893.99',
                bg: kCopyTradeBg,
                showLeverage: showLeverage,
                showPNL: showPNL,
                showPrice: showPrice,
                showRoi: false,
              );
            }),
          ),
        );
        await tester.pump();
      }

      await pumpPoster(showLeverage: true, showPNL: true, showPrice: true);
      // 跟单海报：币对+合约类型、多空+杠杆、收益率、收益额、持仓均价与最新价
      expect(find.text('AAPLUSD 永续'), findsOneWidget);
      expect(find.textContaining('20X'), findsOneWidget);
      expect(find.text('+18.52%'), findsOneWidget);
      expect(find.text('+129.12 USDT'), findsOneWidget);
      expect(find.text('12893.99'), findsOneWidget);
      expect(find.text('13.99'), findsOneWidget);
      // 跟单海报标题，且不出现持仓海报的「盈亏 (USDT)」标签
      expect(find.text('合约跟单'), findsOneWidget);
      expect(find.text('盈亏 (USDT)'), findsNothing);

      await pumpPoster(showLeverage: false, showPNL: false, showPrice: false);
      expect(find.textContaining('20X'), findsNothing);
      expect(find.text('+129.12 USDT'), findsNothing);
      expect(find.text('12893.99'), findsNothing);
      // 收益率始终展示
      expect(find.text('+18.52%'), findsOneWidget);
    });

    testWidgets('copyTradeShareWidget 带单员海报按开关展示总收益', (tester) async {
      final model = createMockShareModel();

      Future<void> pumpPoster(bool showRoi) async {
        await tester.pumpWidget(
          buildTestApp(
            Builder(builder: (context) {
              return copyTradeShareWidget(
                context: context,
                leverage: true,
                type: MSXFuturesShareType.leader,
                bean: model,
                priceText: '--',
                bg: kCopyTradeBg,
                showLeverage: true,
                showPNL: true,
                showPrice: true,
                showRoi: showRoi,
              );
            }),
          ),
        );
        await tester.pump();
      }

      await pumpPoster(true);
      expect(find.text('+18.52%'), findsOneWidget);
      expect(find.text('总收益(USDT)'), findsOneWidget);
      expect(find.text('+129.12'), findsOneWidget);

      await pumpPoster(false);
      expect(find.text('总收益(USDT)'), findsNothing);
      expect(find.text('+129.12'), findsNothing);
      expect(find.text('+18.52%'), findsOneWidget);
    });
  });

  group('MSXFuturesSharePage 弹窗整体交互测试', () {
    testWidgets('顶部展示分享大标题，默认只选盈亏，盈亏与收益率可双选并独立切换', (tester) async {
      final model = createMockShareModel();

      await tester.pumpWidget(
        buildTestApp(
          MSXFuturesSharePage(
            MSXFuturesShareType.position,
            model,
            '2026-11-12 12:00',
            '12893.99',
            null,
            isCopyTrade: false,
          ),
        ),
      );
      await tester.pump();

      final pnlBox = find.byKey(const Key('msx_futures_share_checkbox_pnl'));
      final roiBox = find.byKey(const Key('msx_futures_share_checkbox_roi'));

      // 顶部标题与分享的信息选择栏
      expect(find.text('分享'), findsOneWidget);
      expect(find.text('分享的信息'), findsOneWidget);
      expect(find.text('亏盈'), findsOneWidget);

      // 默认只选中盈亏
      expect(find.text('盈亏 (USDT)'), findsOneWidget);
      expect(find.text('+129.12'), findsOneWidget);
      expect(find.text('+18.52%'), findsNothing);

      // 勾选收益率：双选，同时展示盈亏和收益率
      await tapVisible(tester, roiBox);
      await tester.pump();
      expect(find.text('盈亏/收益率 (USDT)'), findsOneWidget);
      expect(find.text('+129.12'), findsOneWidget);
      expect(find.text('+18.52%'), findsOneWidget);

      // 取消收益率：只剩盈亏
      await tapVisible(tester, roiBox);
      await tester.pump();
      expect(find.text('盈亏 (USDT)'), findsOneWidget);
      expect(find.text('+129.12'), findsOneWidget);
      expect(find.text('+18.52%'), findsNothing);

      // 盈亏已是唯一选项，再取消无效，海报保持盈亏
      await tapVisible(tester, pnlBox);
      await tester.pump();
      expect(find.text('+129.12'), findsOneWidget);
      expect(find.text('+18.52%'), findsNothing);

      // 重新勾选收益率后再取消盈亏：只剩收益率
      await tapVisible(tester, roiBox);
      await tester.pump();
      expect(find.text('+18.52%'), findsOneWidget);
      await tapVisible(tester, pnlBox);
      await tester.pump();
      expect(find.text('+129.12'), findsNothing);
      expect(find.text('+18.52%'), findsOneWidget);

      // 收益率为唯一选项时取消无效
      await tapVisible(tester, roiBox);
      await tester.pump();
      expect(find.text('+18.52%'), findsOneWidget);
    });

    testWidgets('仓位历史分享同样默认选中盈亏并支持双选', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          MSXFuturesSharePage(
            MSXFuturesShareType.history,
            createMockShareModel(),
            '2026-11-12 12:00',
            '12893.99',
            null,
            isCopyTrade: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('+129.12'), findsOneWidget);
      expect(find.text('+18.52%'), findsNothing);
      await tapVisible(
          tester, find.byKey(const Key('msx_futures_share_checkbox_roi')));
      await tester.pump();
      expect(find.text('+129.12'), findsOneWidget);
      expect(find.text('+18.52%'), findsOneWidget);
      await tapVisible(
          tester, find.byKey(const Key('msx_futures_share_checkbox_pnl')));
      await tester.pump();
      expect(find.text('+129.12'), findsNothing);
      expect(find.text('+18.52%'), findsOneWidget);
    });

    testWidgets('底部分享动作栏渲染 5 个按钮（Telegram、X、复制、下载、更多）', (tester) async {
      final model = createMockShareModel();

      await tester.pumpWidget(
        buildTestApp(
          MSXFuturesSharePage(
            MSXFuturesShareType.position,
            model,
            '2026-11-12 12:00',
            '12893.99',
            null,
            isCopyTrade: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);
      expect(find.text('Telegram'), findsOneWidget);
      expect(find.text('X'), findsOneWidget);
      expect(find.text('复制'), findsOneWidget);
      expect(find.text('下载'), findsOneWidget);
      expect(find.text('更多'), findsOneWidget);

      // 点击各个按钮均能正常触发且不报错
      await tapVisible(tester, find.text('Telegram'));
      await tester.pump();
      await tapVisible(tester, find.text('X'));
      await tester.pump();
      await tapVisible(tester, find.text('复制'));
      await tester.pump();
    });
  });

  group('MSXFuturesSharePage 跟单入口', () {
    Future<void> pumpCopyTradePage(WidgetTester tester,
        {MSXFuturesShareType type = MSXFuturesShareType.position}) async {
      await tester.pumpWidget(
        buildTestApp(
          MSXFuturesSharePage(
            type,
            createMockShareModel(),
            '2026-11-12 12:00',
            '12893.99',
            null,
            isCopyTrade: true,
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('isCopyTrade 为 true 时展示跟单海报和跟单员专属选项', (tester) async {
      await pumpCopyTradePage(tester);

      expect(find.text('合约跟单'), findsOneWidget);
      expect(find.text('盈亏 (USDT)'), findsNothing);
      // 跟单员选项替代普通持仓的亏盈/收益率切换
      expect(find.text('展示杠杆倍数'), findsOneWidget);
      expect(find.text('展示收益额'), findsOneWidget);
      expect(find.text('展示价格'), findsOneWidget);
      expect(find.text('分享的信息'), findsNothing);
      expect(find.byKey(const Key('msx_futures_share_checkbox_roi')),
          findsNothing);
      // 底部动作栏仍复用
      expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);
    });

    testWidgets('跟单员选项相互独立地隐藏杠杆、收益额和价格', (tester) async {
      await pumpCopyTradePage(tester);
      expect(find.textContaining('20X'), findsOneWidget);
      expect(find.text('+129.12 USDT'), findsOneWidget);
      expect(find.text('12893.99'), findsOneWidget);

      await tester
          .tap(find.byKey(const Key('msx_copy_trade_share_checkbox_leverage')));
      await tester.pump();
      expect(find.textContaining('20X'), findsNothing);
      expect(find.text('+129.12 USDT'), findsOneWidget);
      expect(find.text('12893.99'), findsOneWidget);

      await tester
          .tap(find.byKey(const Key('msx_copy_trade_share_checkbox_pnl')));
      await tester.pump();
      expect(find.text('+129.12 USDT'), findsNothing);
      expect(find.text('12893.99'), findsOneWidget);

      await tester
          .tap(find.byKey(const Key('msx_copy_trade_share_checkbox_price')));
      await tester.pump();
      expect(find.text('12893.99'), findsNothing);
      // 收益率始终保留
      expect(find.text('+18.52%'), findsOneWidget);

      // 再次点击恢复展示
      await tester
          .tap(find.byKey(const Key('msx_copy_trade_share_checkbox_leverage')));
      await tester.pump();
      expect(find.textContaining('20X'), findsOneWidget);
    });

    testWidgets('带单员分享只提供总收益开关', (tester) async {
      await pumpCopyTradePage(tester, type: MSXFuturesShareType.leader);

      expect(find.text('总收益'), findsOneWidget);
      expect(find.text('展示杠杆倍数'), findsNothing);
      expect(find.text('总收益(USDT)'), findsOneWidget);

      await tester
          .tap(find.byKey(const Key('msx_copy_trade_share_checkbox_roi')));
      await tester.pump();
      expect(find.text('总收益(USDT)'), findsNothing);
      expect(find.text('+129.12'), findsNothing);
    });
  });
}
