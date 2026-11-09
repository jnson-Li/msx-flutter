import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_content.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_skeleton.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 现货自选仓库：由测试决定何时、以何种结果返回。
class _SpotQuotaRepo extends MSXQuotaRepo {
  _SpotQuotaRepo(this.completer);

  final Completer<List<MSXSpotSymbolStar>?> completer;

  @override
  Future<List<MSXSpotSymbolStar>?> obtainOptionalList() => completer.future;
}

/// 现货自选仓库：调用即同步抛错，模拟请求在返回 Future 之前就失败。
class _ThrowingQuotaRepo extends MSXQuotaRepo {
  @override
  Future<List<MSXSpotSymbolStar>?> obtainOptionalList() {
    throw StateError('sync failure');
  }
}

class _Stars extends MSXRwaSpotStarRepository {
  _Stars(this.symbolsList) : super(isLoggedIn: () => false);

  final List<String> symbolsList;

  @override
  Future<List<String>> symbols() async => symbolsList;
}

/// RWA 现货目录：failure 为 true 时模拟接口失败。
class _Catalog extends MSXRwaSpotQuotaRepository {
  _Catalog({this.failure = false});

  final bool failure;

  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) async {
    if (failure) {
      throw StateError('catalog failed');
    }
    return [
      MSXSpotQuotaListModel()
        ..symbol = 'aapl_usdt'
        ..baseCurrencyDisplayName = 'AAPL'
        ..quoteCurrency = 'usdt',
    ];
  }
}

void main() {
  final spotTag = MSXFavEditListController.tagOf(bizType: MSXBizType.spot);
  final rwaTag = MSXFavEditListController.tagOf(
    bizType: MSXBizType.spot,
    rwaMarket: MSXRwaOptionalMarket.spot,
  );

  setUp(() async {
    Get.testMode = true;
    Lokalise.initMock();
  });

  tearDown(Get.reset);

  Widget host({required MSXBizType bizType, MSXRwaOptionalMarket? market}) {
    return MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXFavEditListContent(bizType: bizType, rwaMarket: market),
        ),
      ),
    );
  }

  /// 挂载页面并多泵一帧，等本地化异步加载完成。骨架有无限扫光，不能 settle。
  Future<void> pumpHost(WidgetTester tester, Widget widget) async {
    await tester.pumpWidget(widget);
    await tester.pump();
  }

  testWidgets('现货：请求未返回时显示骨架，返回有数据后显示列表', (tester) async {
    final completer = Completer<List<MSXSpotSymbolStar>?>();
    final controller = Get.put(
      MSXFavEditListController(
        bizType: MSXBizType.spot,
        quotaRepository: _SpotQuotaRepo(completer),
      ),
      tag: spotTag,
    );
    await pumpHost(tester, host(bizType: MSXBizType.spot));

    // 请求仍在进行：只有骨架，不能先闪出“暂无记录”
    expect(controller.isLoading.value, isTrue);
    expect(find.byType(MSXFavEditListSkeleton), findsOneWidget);
    expect(find.byType(MSXEmptyDataWidget), findsNothing);

    completer.complete([
      MSXSpotSymbolStar(symbol: 'btc_usdt', symbolDisplayName: 'BTC_USDT'),
    ]);
    await tester.pump();
    await tester.pump();

    expect(controller.isLoading.value, isFalse);
    expect(controller.symbolList.length, 1);
    expect(find.byType(MSXFavEditListSkeleton), findsNothing);
    expect(find.byType(MSXEmptyDataWidget), findsNothing);
    expect(find.byType(ReorderableListView), findsOneWidget);
  });

  testWidgets('现货：请求成功但无数据时，骨架消失并显示暂无记录', (tester) async {
    final completer = Completer<List<MSXSpotSymbolStar>?>();
    final controller = Get.put(
      MSXFavEditListController(
        bizType: MSXBizType.spot,
        quotaRepository: _SpotQuotaRepo(completer),
      ),
      tag: spotTag,
    );
    await pumpHost(tester, host(bizType: MSXBizType.spot));
    expect(find.byType(MSXFavEditListSkeleton), findsOneWidget);

    completer.complete(<MSXSpotSymbolStar>[]);
    await tester.pump();
    await tester.pump();

    expect(controller.isLoading.value, isFalse);
    expect(find.byType(MSXFavEditListSkeleton), findsNothing);
    expect(find.byType(MSXEmptyDataWidget), findsOneWidget);
  });

  testWidgets('现货：请求抛错时同样结束加载，不会一直转骨架', (tester) async {
    final completer = Completer<List<MSXSpotSymbolStar>?>();
    final controller = Get.put(
      MSXFavEditListController(
        bizType: MSXBizType.spot,
        quotaRepository: _SpotQuotaRepo(completer),
      ),
      tag: spotTag,
    );
    await pumpHost(tester, host(bizType: MSXBizType.spot));
    expect(find.byType(MSXFavEditListSkeleton), findsOneWidget);

    completer.completeError(StateError('network down'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(MSXFavEditListSkeleton), findsNothing);
    expect(find.byType(MSXEmptyDataWidget), findsOneWidget);

    expect(controller.isLoading.value, isFalse);
  });

  testWidgets('RWA 现货：加载成功后按收藏顺序展示列表', (tester) async {
    final controller = Get.put(
      MSXFavEditListController(
        bizType: MSXBizType.spot,
        rwaMarket: MSXRwaOptionalMarket.spot,
        rwaSpotStarRepository: _Stars(['aapl_usdt']),
        rwaSpotQuotaRepository: _Catalog(),
      ),
      tag: rwaTag,
    );
    await pumpHost(
      tester,
      host(bizType: MSXBizType.spot, market: MSXRwaOptionalMarket.spot),
    );
    await tester.pump();
    await tester.pump();

    expect(controller.isLoading.value, isFalse);
    expect(
        controller.symbolList.map((e) => e?.symbolDisplayName), ['AAPL_USDT']);
    expect(find.byType(MSXFavEditListSkeleton), findsNothing);
    expect(find.byType(ReorderableListView), findsOneWidget);
  });

  testWidgets('RWA 现货：目录请求失败后结束加载并显示暂无记录', (tester) async {
    final controller = Get.put(
      MSXFavEditListController(
        bizType: MSXBizType.spot,
        rwaMarket: MSXRwaOptionalMarket.spot,
        rwaSpotStarRepository: _Stars(['aapl_usdt']),
        rwaSpotQuotaRepository: _Catalog(failure: true),
      ),
      tag: rwaTag,
    );
    await pumpHost(
      tester,
      host(bizType: MSXBizType.spot, market: MSXRwaOptionalMarket.spot),
    );
    await tester.pump();
    await tester.pump();

    expect(controller.isLoading.value, isFalse);
    expect(controller.symbolList, isEmpty);
    expect(find.byType(MSXFavEditListSkeleton), findsNothing);
    expect(find.byType(MSXEmptyDataWidget), findsOneWidget);
  });

  test('控制器在请求返回前销毁时，不再写入加载状态', () async {
    final completer = Completer<List<MSXSpotSymbolStar>?>();
    final controller = MSXFavEditListController(
      bizType: MSXBizType.spot,
      quotaRepository: _SpotQuotaRepo(completer),
    );
    controller.onInit();
    controller.onDelete();

    completer.complete(<MSXSpotSymbolStar>[]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.isLoading.value, isTrue);
  });

  test('请求同步抛错时也结束加载，且不会让 onInit 抛出', () async {
    final controller = MSXFavEditListController(
      bizType: MSXBizType.spot,
      quotaRepository: _ThrowingQuotaRepo(),
    );

    expect(controller.onInit, returnsNormally);
    await Future<void>.delayed(Duration.zero);

    expect(controller.isLoading.value, isFalse);
    expect(controller.symbolList, isEmpty);
  });

  test('控制器销毁后请求才返回，不再写入列表', () async {
    final completer = Completer<List<MSXSpotSymbolStar>?>();
    final controller = MSXFavEditListController(
      bizType: MSXBizType.spot,
      quotaRepository: _SpotQuotaRepo(completer),
    );
    controller.onInit();
    controller.onDelete();

    completer.complete([MSXSpotSymbolStar(symbol: 'btc_usdt')]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.symbolList, isEmpty);
  });
}
