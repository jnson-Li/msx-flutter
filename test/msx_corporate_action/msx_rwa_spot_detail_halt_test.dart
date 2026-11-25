import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_rwa_spot_detail.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_halt_controller.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_notice_banner.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';

const _bannerText = '公司行动停牌中';

const _halted = MSXCorporateActionHaltStatus(halted: true);

/// 未停牌但有拆股预告
const _upcomingSplit = MSXCorporateActionHaltStatus(
  halted: false,
  next: MSXCorporateActionHaltNext(
      type: 'SPLIT', ratioText: '1:10', exDate: '2026-11-20'),
);

/// 交易对列表直接返回，不发真实请求。
class _FakeMarketRepository extends MSXWalletRepository {
  _FakeMarketRepository(this.markets);

  final List<MSXSpotTicker24h> markets;

  @override
  Future<List<MSXSpotTicker24h>> getSpotCoinMarketConfig(String coin,
          {MSXSpotProduct product = MSXSpotProduct.spot}) async =>
      markets;
}

/// 假的公司行动状态仓库：不访问网络，按交易对返回预置状态，并记录请求参数。
class _FakeHaltRepository extends MSXCorporateActionRepository {
  _FakeHaltRepository({this.statuses = const {}, this.failing = false});

  Map<String, MSXCorporateActionHaltStatus> statuses;
  bool failing;
  Completer<void>? gate;
  final calls = <String>[];

  @override
  Future<Map<String, MSXCorporateActionHaltStatus>> getHaltStatus(
    String symbol,
  ) async {
    calls.add(symbol);
    if (gate != null) await gate!.future;
    if (failing) throw StateError('模拟状态接口失败');
    // 与后端一致：只返回请求的那一个交易对
    return {
      if (statuses.containsKey(symbol)) symbol: statuses[symbol]!,
    };
  }
}

void main() {
  // 构造行情模型会初始化开盘价单例，跳过其网络、时区和本地存储依赖。
  MSXOpenPriceManager.debugSkipPlatformBindings = true;

  setUp(() async {
    await Lokalise.initMock();
  });

  Future<void> mount(
    WidgetTester tester, {
    required _FakeHaltRepository halt,
    String currency = 'aapl',
    List<MSXSpotTicker24h>? markets,
  }) async {
    final repository = _FakeMarketRepository(
        markets ?? [MSXSpotTicker24h(symbol: 'aapl_usdt', close: '1')]);
    final controller = MSXWalletRwaController(MSXWalletRwaAccountType.spot,
        repository: repository)
      ..balanceKind.value = MSXNewFundingBalanceKind.success;
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletRwaSpotDetail(
          currency: currency,
          controller: controller,
          repository: repository,
          corporateActionRepository: halt,
        ),
      ),
    ));
    // 跑马灯带周期计时器，不能 pumpAndSettle；多推进几帧让异步请求完成
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// 卸载并推进时间，让跑马灯的延迟与周期计时器全部结束
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  Finder tradeButton(WidgetTester tester) => find.ancestor(
      of: find.text(Lt.of(tester.element(find.byType(MSXWalletRwaSpotDetail)))
          .home_trade),
      matching: find.byType(MSXGeneralButton));

  bool tradeEnabled(WidgetTester tester) =>
      tester
          .widget<GestureDetector>(find.descendant(
              of: tradeButton(tester),
              matching: find.byKey(MSXGeneralButton.tapKey)))
          .onTap !=
      null;

  const bannerKey = ValueKey('rwa_spot_detail_halt_banner');

  group('RWA 现货详情：公司行动停牌', () {
    testWidgets('未停牌但有拆股预告：展示本地化预告文案，代码取自币种', (tester) async {
      final halt = _FakeHaltRepository(statuses: {'aapl_usdt': _upcomingSplit});
      await mount(tester, halt: halt);

      expect(find.byKey(bannerKey), findsOneWidget);
      // 页面没有公司全称时公司名退回代码
      expect(find.textContaining('AAPL（AAPL）将于美东时间 2026-11-20 执行 1:10 拆股'),
          findsOneWidget);
      expect(tradeEnabled(tester), isTrue);
      await finish(tester);
    });

    testWidgets('停牌：顶部展示「公司行动停牌中」，交易按钮保持可点，不置灰', (tester) async {
      final halt = _FakeHaltRepository(statuses: {'aapl_usdt': _halted});
      await mount(tester, halt: halt);

      expect(find.byKey(bannerKey), findsOneWidget);
      expect(find.text(_bannerText), findsOneWidget);
      // C-4 halted 只影响横幅，不再禁用交易按钮
      expect(tradeEnabled(tester), isTrue);
      // 按钮颜色是正常态，不是禁用态背景
      final colors = tester.element(tradeButton(tester)).cvColors();
      final enabledVisual = MSXGeneralButtonVisual.resolve(
        colors: colors,
        style: MSXGeneralButtonStyle.primary,
        enabled: true,
        pressed: false,
      );
      final box = tester.widget<AnimatedContainer>(find.descendant(
          of: tradeButton(tester), matching: find.byType(AnimatedContainer)));
      expect((box.decoration as BoxDecoration).color, enabledVisual.background);
      await finish(tester);
    });

    testWidgets('横幅位于标题栏下方、资产内容上方', (tester) async {
      final halt = _FakeHaltRepository(statuses: {'aapl_usdt': _halted});
      await mount(tester, halt: halt);

      final banner = find.byType(MSXCorporateActionNoticeBanner);
      final appBarBottom = tester.getBottomLeft(find.byType(MSXJCAppBar)).dy;
      expect(tester.getTopLeft(banner).dy, appBarBottom);
      expect(tester.getSize(banner).height, 32);
      expect(tester.getTopLeft(banner).dy,
          lessThan(tester.getTopLeft(find.text('总资产')).dy));
      await finish(tester);
    });

    testWidgets('未停牌：不展示横幅，交易按钮可点', (tester) async {
      final halt = _FakeHaltRepository(statuses: {
        'aapl_usdt': const MSXCorporateActionHaltStatus(halted: false),
      });
      await mount(tester, halt: halt);

      expect(find.byKey(bannerKey), findsNothing);
      expect(tradeEnabled(tester), isTrue);
      await finish(tester);
    });

    testWidgets('接口没有返回该交易对时按未停牌处理', (tester) async {
      await mount(tester, halt: _FakeHaltRepository());
      expect(find.byKey(bannerKey), findsNothing);
      expect(tradeEnabled(tester), isTrue);
      await finish(tester);
    });

    testWidgets('状态接口失败：不展示横幅，也不误禁用交易', (tester) async {
      final halt = _FakeHaltRepository(failing: true);
      await mount(tester, halt: halt);

      expect(halt.calls, isNotEmpty);
      expect(find.byKey(bannerKey), findsNothing);
      expect(tradeEnabled(tester), isTrue);
      await finish(tester);
    });

    testWidgets('未停牌且预告类型未知：无法选择文案，不展示横幅', (tester) async {
      final halt = _FakeHaltRepository(statuses: {
        'aapl_usdt': const MSXCorporateActionHaltStatus(
          halted: false,
          next: MSXCorporateActionHaltNext(
              type: 'OTHER', ratioText: '', exDate: '2026-11-20'),
        ),
      });
      await mount(tester, halt: halt);

      expect(find.byKey(bannerKey), findsNothing);
      expect(tradeEnabled(tester), isTrue);
      await finish(tester);
    });

    testWidgets('未停牌的派息预告缺少每股金额：仍展示横幅，金额用 - 占位', (tester) async {
      final halt = _FakeHaltRepository(statuses: {
        'aapl_usdt': const MSXCorporateActionHaltStatus(
          halted: false,
          next: MSXCorporateActionHaltNext(
              type: 'DIVIDEND', ratioText: '', exDate: '2026-11-20'),
        ),
      });
      await mount(tester, halt: halt);

      expect(find.byKey(bannerKey), findsOneWidget);
      expect(find.textContaining('执行现金派息，每股 - USD'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('请求参数是详情页交易对名，只请求一次且不在 build 中重复请求', (tester) async {
      final halt = _FakeHaltRepository(statuses: {'aapl_usdt': _halted});
      await mount(tester, halt: halt);
      expect(halt.calls, ['aapl_usdt']);

      // 多次重建界面（如切换可见性、滚动）不再重复请求
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(halt.calls.length, 1);
      await finish(tester);
    });

    testWidgets('币种下有多个交易对：只请求当前（第一个）交易对，只看它的停牌状态', (tester) async {
      // 第二个交易对停牌、第一个没有记录：当前交易对未停牌，不能展示横幅
      final halt = _FakeHaltRepository(statuses: {'aapl_usdc': _halted});
      await mount(tester, halt: halt, markets: [
        MSXSpotTicker24h(symbol: 'aapl_usdt', close: '1'),
        MSXSpotTicker24h(symbol: 'aapl_usdc', close: '1'),
      ]);

      // 只发一次请求，参数是第一个交易对，没有把其他交易对一并带上
      expect(halt.calls, ['aapl_usdt']);
      expect(find.byKey(bannerKey), findsNothing);
      expect(tradeEnabled(tester), isTrue);
      await finish(tester);
    });

    testWidgets('没有交易对时不请求状态，交易按钮本来就置灰', (tester) async {
      final halt = _FakeHaltRepository(statuses: {'aapl_usdt': _halted});
      await mount(tester, halt: halt, markets: []);

      expect(halt.calls, isEmpty);
      expect(find.byKey(bannerKey), findsNothing);
      expect(tradeEnabled(tester), isFalse);
      await finish(tester);
    });

    testWidgets('状态返回之前不展示横幅，返回后出现横幅，交易按钮始终可点', (tester) async {
      final halt = _FakeHaltRepository(statuses: {'aapl_usdt': _halted})
        ..gate = Completer<void>();
      await mount(tester, halt: halt);

      expect(find.byKey(bannerKey), findsNothing);
      expect(tradeEnabled(tester), isTrue);

      halt.gate!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(bannerKey), findsOneWidget);
      expect(tradeEnabled(tester), isTrue);
      await finish(tester);
    });

    testWidgets('页面销毁后在途状态请求返回，不再更新界面，也不抛异常', (tester) async {
      final halt = _FakeHaltRepository(statuses: {'aapl_usdt': _halted})
        ..gate = Completer<void>();
      await mount(tester, halt: halt);

      await tester.pumpWidget(const SizedBox());
      halt.gate!.complete();
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });
  });

  group('MSXCorporateActionHaltController', () {
    test('旧请求晚于新请求返回时被丢弃，不覆盖新结果', () async {
      final repo = _FakeHaltRepository(statuses: {'aapl_usdt': _halted})
        ..gate = Completer<void>();
      final controller = MSXCorporateActionHaltController(repository: repo);
      addTearDown(controller.dispose);

      // 第一次请求被挂起，第二次请求返回未停牌
      final first = controller.load('aapl_usdt');
      final gate = repo.gate!;
      repo.gate = null;
      repo.statuses = {
        'aapl_usdt': const MSXCorporateActionHaltStatus(halted: false),
      };
      await controller.load('aapl_usdt');
      expect(controller.isHalted(['aapl_usdt']), isFalse);

      repo.statuses = {'aapl_usdt': _halted};
      gate.complete();
      await first;
      // 旧请求晚到，不能把已更新的状态改回停牌
      expect(controller.isHalted(['aapl_usdt']), isFalse);
    });

    test('请求失败时保留上一次的状态，不清掉已展示的横幅', () async {
      final repo = _FakeHaltRepository(statuses: {'aapl_usdt': _halted});
      final controller = MSXCorporateActionHaltController(repository: repo);
      addTearDown(controller.dispose);

      await controller.load('aapl_usdt');
      expect(controller.isHalted(['aapl_usdt']), isTrue);

      repo.failing = true;
      await controller.load('aapl_usdt');
      expect(controller.isHalted(['aapl_usdt']), isTrue);
    });

    test('交易对为空时清空状态，不发请求', () async {
      final repo = _FakeHaltRepository(statuses: {'aapl_usdt': _halted});
      final controller = MSXCorporateActionHaltController(repository: repo);
      addTearDown(controller.dispose);

      await controller.load('aapl_usdt');
      expect(controller.isHalted(['aapl_usdt']), isTrue);
      await controller.load(null);
      expect(controller.isHalted(['aapl_usdt']), isFalse);
      await controller.load('  ');
      expect(controller.isHalted(['aapl_usdt']), isFalse);
      // 空交易对不发请求：只有第一次 load 请求过
      expect(repo.calls.length, 1);
    });

    test('交易对名大小写不敏感；多个交易对里任意一个停牌即视为停牌', () async {
      final repo = _FakeHaltRepository(statuses: {
        'aapl_usdt': const MSXCorporateActionHaltStatus(halted: false),
        'aapl_usdc': _halted,
      });
      final controller = MSXCorporateActionHaltController(repository: repo);
      addTearDown(controller.dispose);

      await controller.load('aapl_usdc');
      expect(controller.statusOf('AAPL_USDC').halted, isTrue);
      expect(controller.isHalted(['aapl_usdt']), isFalse);
      expect(controller.isHalted(['aapl_usdt', 'aapl_usdc']), isTrue);
      expect(controller.isHalted([null, '']), isFalse);
    });
  });
}
