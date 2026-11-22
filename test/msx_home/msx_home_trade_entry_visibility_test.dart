import 'dart:ffi';

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:mmkv/mmkv.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_card_storage_service.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_card_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  // 只验证卡片分发的实际结果，不挂载子视图，避免启动首页请求和埋点插件。
  testWidgets('首页金刚位卡片恢复构建功能区', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        final card = MSXHomeCardWidget(
          card: MSXHomeCardModel(id: 'vajra', type: MSXHomeCardType.vajra),
        );
        final result = card.build(context) as RepaintBoundary;
        expect(result.child, isA<MSXHomeVajraView>());
        return const SizedBox.shrink();
      }),
    ));
    expect(tester.takeException(), isNull);
  });

  test('金刚位默认可见并继续只在登录后展示', () {
    final card = MSXHomeCardStorageService()
        .getDefaultCards()
        .singleWhere((card) => card.type == MSXHomeCardType.vajra);
    expect(card.isVisible, isTrue);
    expect(card.showWhenLoggedIn, isTrue);
    expect(card.showWhenNotLoggedIn, isFalse);
  });

  testWidgets('已退役公告卡片不会从默认或历史配置渲染', (tester) async {
    expect(
      MSXHomeCardStorageService()
          .getDefaultCards()
          .where((card) => card.type == MSXHomeCardType.community),
      isEmpty,
    );
    final saved = MSXHomeCardModel.fromJson({
      'id': 'community',
      'type': 'MSXHomeCardType.community',
    });
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        final result = MSXHomeCardWidget(card: saved).build(context);
        expect(result, isA<SizedBox>());
        return result;
      }),
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('历史探索卡片保留类型解析，但渲染时不再提供编辑入口',
      (tester) async {
    await Lokalise.initMock();
    for (final type in [
      MSXHomeCardType.exploreJu,
      MSXHomeCardType.exploreJuNoLogin,
    ]) {
      final saved = MSXHomeCardModel.fromJson({
        'id': 'legacy_explore',
        'type': type.toString(),
      });
      expect(saved.type, type);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Builder(builder: (context) {
            final result = MSXHomeCardWidget(card: saved).build(context);
            expect(
              result,
              isA<SizedBox>()
                  .having((box) => box.width, 'width', 0)
                  .having((box) => box.height, 'height', 0),
            );
            return result;
          }),
        ),
      ));
      expect(tester.takeException(), isNull);
    }
  });

  test('历史首页配置按探索卡片类型和旧 ID 过滤，保留快捷入口', () async {
    const savedConfig = '['
        '{"id":"old_member_card","type":"MSXHomeCardType.exploreJu"},'
        '{"id":"old_guest_card","type":"exploreJuNoLogin"},'
        '{"id":"explore_ju","type":"search"},'
        '{"id":"vajra","type":"vajra"},'
        '{"id":"news","type":"news"}]';
    final original = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = _SavedHomeCardsMmkv(savedConfig);
    addTearDown(() => MMKVPluginPlatform.instance = original);
    await MMKV.initialize(rootDir: 'home-card-storage-test');

    final cards = await MSXHomeCardStorageService().loadCardConfig();
    expect(cards.map((card) => card.id), ['vajra', 'news']);
  });

  // 合约费率入口与自选状态无关；普通 U 本位、币本位及 RWA 使用相同菜单。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    for (final isFavorite in [false, true]) {
      test('${market.name} 更多设置包含合约费率，自选=$isFavorite', () {
        final items =
            MSXJCFuturesMoreType.getItemList(true, isFavorite, market);
        expect(items.where((item) => item == MSXJCFuturesMoreType.futuresFee),
            hasLength(1));
        expect(
          items.last,
          isFavorite
              ? MSXJCFuturesMoreType.cancelFavorites
              : MSXJCFuturesMoreType.favorites,
        );
      });
    }
  }

  for (final market in [MSXKlineMarketType.spot, MSXKlineMarketType.stock]) {
    test('${market.name} 更多设置不包含合约费率', () {
      final items = MSXJCFuturesMoreType.getItemList(false, false, market);
      expect(items, isNot(contains(MSXJCFuturesMoreType.futuresFee)));
    });
  }
}

class _SavedHomeCardsMmkv extends MMKVPluginPlatform {
  _SavedHomeCardsMmkv(this.config);

  final String config;

  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() => (_, key, length) {
            if (key.toDartString() != 'home_card_config') return nullptr;
            length.value = config.length;
            return config.toNativeUtf8().cast<Uint8>();
          };
}
