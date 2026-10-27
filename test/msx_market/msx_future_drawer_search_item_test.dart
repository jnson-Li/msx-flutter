import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_list_item.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  final theme = MSXAppThemeData.dark();

  Widget host(Widget child) {
    return MSXAppTheme(
      theme: theme,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
  }

  MSXFuturesQuotaListBean bean({
    String symbol = 'btc_usdt',
    String? change = '+0.06%',
    bool? isOptional = false,
  }) {
    return MSXFuturesQuotaListBean(
      symbol: symbol,
      baseCurrency: 'btc',
      close: '80409.8',
      cr: change,
      contractType: 'PERPETUAL',
      isOptional: isOptional,
      deliveryDate: DateTime.now().millisecondsSinceEpoch + 86400000,
      labels: const [],
    );
  }

  MSXFutureDrawerSearchController controller({
    MSXFuturesQuotaRepo? quotaRepository,
  }) {
    return MSXFutureDrawerSearchController(
      fromPageName: 'drawer',
      coinType: MSXKlineMarketType.uType,
      quotaRepository: quotaRepository,
    );
  }

  testWidgets('普通合约搜索结果行与弹层列表一致：透明底、收藏星、永续标签和 56 行高', (tester) async {
    await tester.pumpWidget(host(MSXFutureDrawerSearchListItem(
      infoItem: bean(),
      coinType: MSXKlineMarketType.uType,
      controller: controller(),
    )));
    await tester.pump();

    expect(tester.getSize(find.byType(MSXFutureDrawerSearchListItem)).height,
        msxFuturePopupRowHeight);
    final material = tester.widget<Material>(find.descendant(
      of: find.byType(MSXFutureDrawerSearchListItem),
      matching: find.byType(Material),
    ));
    expect(material.color, Colors.transparent);

    final row = tester.widget<Container>(find.descendant(
      of: find.byType(MSXFutureDrawerSearchListItem),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.padding == const EdgeInsets.symmetric(horizontal: 12),
      ),
    ));
    expect(row.padding, const EdgeInsets.symmetric(horizontal: 12));

    final tag = tester
        .widget<MSXPerpetualTagWidget>(find.byType(MSXPerpetualTagWidget));
    expect(tag.leftTitle, 'BTCUSDT');
    expect(tag.leftTextStyle?.fontSize, 15);
    expect(find.byType(MSXPerpetualBadge), findsOneWidget);
    expect(tester.widget<Text>(find.text('BTC')).style?.color,
        theme.colors.textSecond);

    expect(
      find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.width == 98),
      findsOneWidget,
    );
    expect(
      tester
          .widget<AutoSizeText>(find.widgetWithText(AutoSizeText, '+0.06%'))
          .style
          ?.color,
      theme.colors.positive,
    );
    expect(tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter,
        isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('跌幅使用负向色，已收藏使用实心星', (tester) async {
    await tester.pumpWidget(host(MSXFutureDrawerSearchListItem(
      infoItem: bean(change: '-0.65%', isOptional: true),
      coinType: MSXKlineMarketType.uType,
      controller: controller(),
    )));
    await tester.pump();

    expect(
      tester
          .widget<AutoSizeText>(find.widgetWithText(AutoSizeText, '-0.65%'))
          .style
          ?.color,
      theme.colors.negative,
    );
    expect(
        tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter, isNull);
  });

  testWidgets('合约搜索涨跌幅缺失或为 0 时使用 textDisable', (tester) async {
    Future<void> expectColor(String? change, Color color) async {
      await tester.pumpWidget(host(MSXFutureDrawerSearchListItem(
        infoItem: bean(change: change),
        coinType: MSXKlineMarketType.uType,
        controller: controller(),
      )));
      await tester.pump();
      final shown = msxPercentChangeDisplayText(change);
      expect(
        tester
            .widget<AutoSizeText>(find.widgetWithText(AutoSizeText, shown))
            .style
            ?.color,
        color,
      );
    }

    await expectColor(null, theme.colors.textDisable);
    await expectColor('--', theme.colors.textDisable);
    await expectColor('0%', theme.colors.textDisable);
    await expectColor('+0.00%', theme.colors.textDisable);
    await expectColor('-1.20%', theme.colors.negative);
  });

  testWidgets('未登录时搜索结果收藏在成功后切换星标，失败或空交易对不改状态', (tester) async {
    final repo = _FakeQuotaRepo();
    final searchController = controller(quotaRepository: repo);
    final item = bean();
    searchController.filterData.add(item);
    const contextKey = Key('favorite-context');
    await tester.pumpWidget(host(const SizedBox.shrink(key: contextKey)));
    await tester.pump();
    final context = tester.element(find.byKey(contextKey));

    await searchController.toggleFavorite(context: context, bean: item);
    expect(item.isOptional, isTrue);
    expect(repo.types, [0]);

    await searchController.toggleFavorite(context: context, bean: item);
    expect(item.isOptional, isFalse);
    expect(repo.types, [0, 1]);

    repo.failNext = true;
    await searchController.toggleFavorite(context: context, bean: item);
    expect(item.isOptional, isFalse);
    expect(repo.types, [0, 1, 0]);

    await searchController.toggleFavorite(
      context: context,
      bean: bean(symbol: ''),
    );
    expect(repo.types, [0, 1, 0]);
  });
}

class _FakeQuotaRepo extends MSXFuturesQuotaRepo {
  final List<int> types = [];
  bool failNext = false;

  @override
  Future<void> setOptional(
    String symbol, {
    required int type,
    int? symbolId,
    required MSXKlineMarketType marketType,
    String? contractType,
    String? cnName,
    String? enName,
  }) async {
    types.add(type);
    if (failNext) {
      failNext = false;
      throw StateError('favorite failed');
    }
  }
}
