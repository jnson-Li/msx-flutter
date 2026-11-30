import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_halt_controller.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_notice_banner.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_bottom_action_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_corporate_action_banner.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

const _bannerText = '公司行动停牌中';

const _halted = MSXCorporateActionHaltStatus(halted: true);

/// 未停牌但有拆股预告
const _upcomingSplit = MSXCorporateActionHaltStatus(
  halted: false,
  next: MSXCorporateActionHaltNext(
      type: 'SPLIT', ratioText: '1:10', exDate: '2026-11-20'),
);

/// 假的状态仓库：不访问网络，按交易对返回预置状态并记录请求参数。
class _FakeHaltRepository extends MSXCorporateActionRepository {
  _FakeHaltRepository({this.statuses = const {}, this.failing = false});

  Map<String, MSXCorporateActionHaltStatus> statuses;
  bool failing;
  final calls = <String>[];

  @override
  Future<Map<String, MSXCorporateActionHaltStatus>> getHaltStatus(
    String symbol,
  ) async {
    calls.add(symbol);
    if (failing) throw StateError('模拟状态接口失败');
    // 与后端一致：只返回请求的那一个交易对
    return {
      if (statuses.containsKey(symbol)) symbol: statuses[symbol]!,
    };
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  Future<void> mountBanner(
    WidgetTester tester, {
    required MSXCorporateActionHaltController controller,
    required String symbol,
    String? companyName,
    String? symbolCode,
  }) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Column(children: [
            MSXKlineCorporateActionBanner(
                controller: controller,
                symbol: symbol,
                companyName: companyName,
                symbolCode: symbolCode),
            const Expanded(child: SizedBox()),
          ]),
        ),
      ),
    ));
    await tester.pump();
  }

  /// 卸载并推进时间，让跑马灯的延迟与周期计时器全部结束
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  group('K 线公司行动横幅', () {
    testWidgets('未停牌但有拆股预告：用 next 与场景传入的公司名、代码生成文案', (tester) async {
      final controller = MSXCorporateActionHaltController(
          repository:
              _FakeHaltRepository(statuses: {'aapl_usdt': _upcomingSplit}));
      addTearDown(controller.dispose);
      await controller.load('aapl_usdt');
      await mountBanner(tester,
          controller: controller,
          symbol: 'aapl_usdt',
          companyName: '苹果',
          symbolCode: 'AAPL');

      expect(
          find.text('公司行动提醒：苹果（AAPL）将于美东时间 2026-11-20 执行 1:10 拆股。'
              '拆股期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。'),
          findsOneWidget);
      await finish(tester);
    });

    testWidgets('停牌：展示「公司行动停牌中」，高度 32', (tester) async {
      final controller = MSXCorporateActionHaltController(
          repository: _FakeHaltRepository(statuses: {'aapl_usdt': _halted}));
      addTearDown(controller.dispose);
      await controller.load('aapl_usdt');
      await mountBanner(tester, controller: controller, symbol: 'aapl_usdt');

      expect(
          find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsOneWidget);
      expect(find.text(_bannerText), findsOneWidget);
      expect(tester.getSize(find.byType(MSXCorporateActionNoticeBanner)).height,
          32);
      await finish(tester);
    });

    testWidgets('未停牌且无预告、没有数据：不占位', (tester) async {
      final cases = <String, Map<String, MSXCorporateActionHaltStatus>>{
        '未停牌': {'aapl_usdt': const MSXCorporateActionHaltStatus(halted: false)},
        '没有该交易对': {},
      };
      for (final entry in cases.entries) {
        final controller = MSXCorporateActionHaltController(
            repository: _FakeHaltRepository(statuses: entry.value));
        addTearDown(controller.dispose);
        await controller.load('aapl_usdt');
        await mountBanner(tester, controller: controller, symbol: 'aapl_usdt');

        expect(
            find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsNothing,
            reason: entry.key);
        expect(find.byType(MSXCorporateActionNoticeBanner), findsNothing,
            reason: entry.key);
        await finish(tester);
      }
    });

    testWidgets('状态接口失败：不展示横幅，不抛异常', (tester) async {
      final controller = MSXCorporateActionHaltController(
          repository: _FakeHaltRepository(failing: true));
      addTearDown(controller.dispose);
      await controller.load('aapl_usdt');
      await mountBanner(tester, controller: controller, symbol: 'aapl_usdt');

      expect(find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsNothing);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });

    testWidgets('状态返回后横幅才出现，只重建横幅区', (tester) async {
      final completer = Completer<void>();
      final repo = _GatedHaltRepository(
        completer.future,
        {'aapl_usdt': _halted},
      );
      final controller = MSXCorporateActionHaltController(repository: repo);
      addTearDown(controller.dispose);
      await mountBanner(tester, controller: controller, symbol: 'aapl_usdt');
      final loading = controller.load('aapl_usdt');

      expect(find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsNothing);
      completer.complete();
      await loading;
      await tester.pump();
      expect(
          find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsOneWidget);
      await finish(tester);
    });

    testWidgets('切换到另一个交易对：只显示当前交易对的横幅，不沿用上一个的', (tester) async {
      final controller = MSXCorporateActionHaltController(
          repository: _FakeHaltRepository(statuses: {
        'aapl_usdt': _halted,
        'tsla_usdt': const MSXCorporateActionHaltStatus(halted: false),
      }));
      addTearDown(controller.dispose);

      // 先加载 AAPL（停牌）：展示横幅
      await controller.load('aapl_usdt');
      await mountBanner(tester, controller: controller, symbol: 'aapl_usdt');
      expect(
          find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsOneWidget);
      await finish(tester);

      // 切到 TSLA（未停牌）重新加载：只请求一个交易对，状态被新结果替换，
      // 不沿用上一个交易对的横幅
      await controller.load('tsla_usdt');
      await mountBanner(tester, controller: controller, symbol: 'tsla_usdt');
      expect(find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsNothing);
      await mountBanner(tester, controller: controller, symbol: 'aapl_usdt');
      expect(find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsNothing);
      await finish(tester);
    });

    testWidgets('交易对大小写不影响匹配', (tester) async {
      final controller = MSXCorporateActionHaltController(
          repository: _FakeHaltRepository(statuses: {'aapl_usdt': _halted}));
      addTearDown(controller.dispose);
      await controller.load('aapl_usdt');
      await mountBanner(tester, controller: controller, symbol: 'AAPL_USDT');
      expect(
          find.byKey(MSXKlineCorporateActionBanner.bannerKey), findsOneWidget);
      await finish(tester);
    });
  });

  group('底部交易按钮由 session 接口判断，不依赖公司行动接口和行情 ss', () {
    const sessions = [
      null,
      MSXMarketSession.regular,
      MSXMarketSession.preMarket,
      MSXMarketSession.afterHours,
      MSXMarketSession.closed,
      MSXMarketSession.nonTrading,
    ];

    for (final market in [
      MSXKlineMarketType.stock,
      MSXKlineMarketType.rwaFutures
    ]) {
      test('${market.name}：session 为 halted 才停牌', () {
        expect(
            msxKlineTradeHalted(
                marketType: market, session: MSXMarketSession.halted),
            isTrue);
        for (final s in sessions) {
          expect(msxKlineTradeHalted(marketType: market, session: s), isFalse,
              reason: '$s');
        }
      });
    }

    test('其他市场即使 session 是 halted 也不受影响，保持原行为', () {
      for (final market in MSXKlineMarketType.values) {
        if (market == MSXKlineMarketType.stock ||
            market == MSXKlineMarketType.rwaFutures) {
          continue;
        }
        expect(
            msxKlineTradeHalted(
                marketType: market, session: MSXMarketSession.halted),
            isFalse,
            reason: market.name);
      }
    });

    testWidgets('C-4 返回停牌但 session 不是 HALTED：按钮保持可点，只展示横幅', (tester) async {
      // 横幅来自 C-4，按钮来自 session，两者互相独立
      final controller = MSXCorporateActionHaltController(
          repository: _FakeHaltRepository(statuses: {'aapl_usdt': _halted}));
      addTearDown(controller.dispose);
      await controller.load('aapl_usdt');
      expect(controller.isHalted(['aapl_usdt']), isTrue);

      final halted = msxKlineTradeHalted(
          marketType: MSXKlineMarketType.stock,
          session: MSXMarketSession.regular);
      final taps = <int>[];
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXKLineBottomActionWidget(
              marketType: MSXKlineMarketType.stock,
              symbol: 'aapl_usdt',
              isEnableWarning: false,
              tradeHalted: halted,
              onBuy: () => taps.add(1),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<MSXGeneralButton>(find.byType(MSXGeneralButton))
              .enabled,
          isTrue);
      await tester.tap(find.byType(MSXGeneralButton));
      expect(taps, hasLength(1));
    });

    testWidgets('session=HALTED 即使 C-4 没返回停牌：按钮置灰为「暂停交易」且点击无效', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXKLineBottomActionWidget(
              marketType: MSXKlineMarketType.stock,
              symbol: 'aapl_usdt',
              isEnableWarning: false,
              tradeHalted: msxKlineTradeHalted(
                  marketType: MSXKlineMarketType.stock,
                  session: MSXMarketSession.halted),
              onBuy: () => taps.add(1),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('暂停交易'), findsOneWidget);
      expect(
          tester
              .widget<MSXGeneralButton>(find.byType(MSXGeneralButton))
              .enabled,
          isFalse);
      await tester.tap(find.byType(MSXGeneralButton), warnIfMissed: false);
      expect(taps, isEmpty);
    });
  });
}

/// 状态请求挂起到 [gate] 完成后才返回，用来验证「返回前不展示、返回后才展示」。
class _GatedHaltRepository extends MSXCorporateActionRepository {
  _GatedHaltRepository(this.gate, this.statuses);

  final Future<void> gate;
  final Map<String, MSXCorporateActionHaltStatus> statuses;

  @override
  Future<Map<String, MSXCorporateActionHaltStatus>> getHaltStatus(
    String symbol,
  ) async {
    await gate;
    return statuses;
  }
}
