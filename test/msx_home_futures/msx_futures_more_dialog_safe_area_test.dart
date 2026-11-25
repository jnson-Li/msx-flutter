import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_more_dialog.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previous = Global.channelConfigModel;
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideTransfer: false),
    );
    addTearDown(() => Global.channelConfigModel = previous);
  });

  Future<void> open(
    WidgetTester tester, {
    MSXKlineMarketType market = MSXKlineMarketType.uType,
    ValueChanged<MSXJCFuturesMoreType>? onSelected,
  }) async {
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showMoreWidget(
                  context: context,
                  coinType: market,
                  isFutures: true,
                  isOptional: false,
                  isShowPowerSubsidy: true,
                  onTapChanged: onSelected ?? (_) {},
                ),
                child: const Text('打开更多'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('打开更多'));
    await tester.pumpAndSettle();
  }

  Finder tile(WidgetTester tester, MSXJCFuturesMoreType item) {
    final dialog = find.byType(MSXJCFuturesMoreDialog);
    return find
        .ancestor(
          of: find.text(item.title(tester.element(dialog))),
          matching: find.byType(InkWell),
        )
        .first;
  }

  testWidgets('合约更多外屏和内屏操作完整可点，旋转和折叠重新分配宽度', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(951, 669);
    // 模拟交易页在内屏初始化后折叠，更多弹窗不应继续使用缓存的内屏宽度。
    MSXJCScreenUtil.get();
    tester.view.physicalSize = const Size(466, 678);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    final selected = <MSXJCFuturesMoreType>[];
    await open(tester, onSelected: selected.add);
    final items =
        MSXJCFuturesMoreType.getItemList(true, false, MSXKlineMarketType.uType);
    expect(items, contains(MSXJCFuturesMoreType.transfer));
    final dialog = tester.state(find.byType(MSXJCFuturesMoreDialog));

    void expectUsable(double left, double right, double bottom) {
      for (final item in items) {
        final finder = tile(tester, item);
        final rect = tester.getRect(finder);
        expect(rect.left, greaterThanOrEqualTo(left));
        expect(rect.right, lessThanOrEqualTo(right));
        expect(rect.bottom, lessThanOrEqualTo(bottom));
        expect(finder.hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }

    expectUsable(0, 382, 644);
    final foldedWidth = tester.getSize(tile(tester, items.first)).width;
    tester.view.physicalSize = const Size(951, 669);
    tester.view.padding = const FakeViewPadding(left: 64, right: 20);
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(MSXJCFuturesMoreDialog)), same(dialog));
    expectUsable(64, 931, 669);
    final first = tester.getRect(tile(tester, items.first));
    final fourth = tester.getRect(tile(tester, items[3]));
    expect(first.width, greaterThan(foldedWidth));
    expect(fourth.top, first.top);
    expect((first.left + fourth.right) / 2, closeTo((64 + 931) / 2, .01));

    tester.view.padding = const FakeViewPadding(left: 20, right: 64);
    await tester.pumpAndSettle();
    expectUsable(20, 887, 669);
    tester.view.physicalSize = const Size(669, 951);
    await tester.pumpAndSettle();
    expectUsable(20, 605, 951);
    tester.view.physicalSize = const Size(466, 678);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    await tester.pumpAndSettle();
    expectUsable(0, 382, 644);
    expect(tester.getSize(tile(tester, items.first)).width, foldedWidth);
    await tester.tap(tile(tester, MSXJCFuturesMoreType.futuresFee));
    await tester.pumpAndSettle();
    expect(selected, [MSXJCFuturesMoreType.futuresFee]);
    expect(find.byType(MSXJCFuturesMoreDialog), findsNothing);
  });

  testWidgets('RWA 合约更多在矮窗口可滚动至末项并保持原操作', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 250);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    final selected = <MSXJCFuturesMoreType>[];
    await open(tester,
        market: MSXKlineMarketType.rwaFutures, onSelected: selected.add);
    final last = tile(tester, MSXJCFuturesMoreType.favorites);
    await tester.ensureVisible(last);
    await tester.pumpAndSettle();
    expect(tester.getRect(last).right, lessThanOrEqualTo(382));
    expect(tester.getRect(last).bottom, lessThanOrEqualTo(216));
    expect(last.hitTestable(), findsOneWidget);
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(selected, [MSXJCFuturesMoreType.favorites]);
    expect(tester.takeException(), isNull);
  });
}
