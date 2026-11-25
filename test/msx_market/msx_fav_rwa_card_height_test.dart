import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_futures_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_empty_card.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_futures_list.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_spot_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

// 固定推荐数据，隔离页面初始化、HTTP 和 WS，保留真实卡片勾选及提交入口。
class _Spot extends MSXFavRwaSpotController {
  int submissions = 0;
  @override
  void startWsFollow() {/* 不订阅外部行情。 */}
  @override
  void stopWsFollow() {/* 无外部订阅需要清理。 */}
  @override
  Future<MSXRwaFuturesRefreshResult> refreshData() async =>
      MSXRwaFuturesRefreshResult.success;
  @override
  Future<void> addSelected() async {
    submissions++;
  }
}

class _Futures extends MSXFavRwaFuturesController {
  int submissions = 0;
  @override
  void startWsFollow() {/* 不订阅外部行情。 */}
  @override
  void stopWsFollow() {/* 无外部订阅需要清理。 */}
  @override
  Future<MSXRwaFuturesRefreshResult> refreshData() async =>
      MSXRwaFuturesRefreshResult.success;
  @override
  Future<void> addSelected() async {
    submissions++;
  }
}

void main() {
  setUpAll(() async => Lokalise.initMock());
  setUp(Get.reset);
  tearDown(Get.reset);

  for (final futures in [false, true]) {
    testWidgets('RWA ${futures ? '合约' : '现货'}推荐卡片收窄后保持高度且可勾选提交',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(466, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final symbols = ['AAPL', 'GOOGL'];
      final spot = _Spot()
        ..isWaiting = false
        ..isOptionalEmpty = true
        ..listData = [
          for (final symbol in symbols)
            MSXSpotQuotaListModel(
              symbol: '${symbol}_USDT',
              baseCurrency: symbol,
              baseCurrencyDisplayName: '$symbol.M',
              quoteCurrency: 'USDT',
              close: '325.78',
              cr: '-5.24%',
            )
        ];
      final contract = _Futures()
        ..isWaiting = false
        ..isOptionalEmpty = true
        ..listData = [
          for (final symbol in symbols)
            MSXFuturesQuotaListBean(
              symbol: '${symbol}_USDT',
              baseCurrency: symbol,
              close: '325.78',
              cr: '-5.24%',
              deliveryDate: 0,
              labels: const [],
            )
        ];
      if (futures) {
        Get.put<MSXFavRwaFuturesController>(contract);
      } else {
        Get.put<MSXFavRwaSpotController>(spot);
      }

      // MediaQuery 保持窗口原宽，正文随系统侧边安全区及嵌套容器收窄。
      // 验证普通宽度、安全区收窄后的宽度及更窄的父级布局。
      for (final width in [466.0, 382.0, 340.0, 320.0]) {
        await tester.pumpWidget(MaterialApp(
          navigatorObservers: [defaultLifecycleObserver],
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(466, 900)),
            child: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  height: 700,
                  child: futures
                      ? const MSXFavRwaFuturesList(index: 1)
                      : const MSXFavRwaSpotList(index: 0),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final cards = find.byType(MSXFavRwaEmptyCard);
        expect(cards, findsNWidgets(2));
        for (var i = 0; i < 2; i++) {
          final card = tester.getRect(cards.at(i));
          expect(card.height, 86);
          expect(card.width, closeTo((width - 40) / 2, 0.001));
          final price = tester.getRect(
              find.descendant(of: cards.at(i), matching: find.text('325.78')));
          expect(price.bottom, lessThanOrEqualTo(card.bottom - 16));
        }
        expect(tester.takeException(), isNull);
      }

      final cards = find.byType(MSXFavRwaEmptyCard);
      await tester.tap(cards.first);
      await tester.pump();
      expect(tester.widget<MSXFavRwaEmptyCard>(cards.first).selected, isTrue);
      expect(
          futures
              ? contract.addToOptionalSymbolList
              : spot.addToOptionalSymbolList,
          ['AAPL_USDT']);
      await tester.tap(find.text('添加至自选'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(futures ? contract.submissions : spot.submissions, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
