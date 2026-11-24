import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

/// 底部 Tab 的 5 个 Lottie key，与 `buildMSXMainNavTabs` 中的 lottieKey 保持一致
const _tabKeys = ['msx', 'market', 'trade', 'wallet', 'assets'];

/// 遍历全部 key × 亮暗 × 选中态，共 20 个资源路径
Iterable<String> _allTabLottiePaths() sync* {
  for (final key in _tabKeys) {
    for (final dark in [true, false]) {
      for (final active in [true, false]) {
        yield msxTabLottiePath(key, isDark: dark, isActive: active);
      }
    }
  }
}

/// 读取交易 Tab 资源中圆形底（「椭圆 1」组）的全部填充色，返回十六进制集合。
/// 关键帧动画取每个关键帧的起始色，静态颜色直接取 rgb；箭头组的填充色不在统计范围内。
Future<Set<String>> _tradeCircleFillColors(String path) async {
  final json =
      jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
  final colors = <String>{};
  String toHex(List rgb) =>
      '#${rgb.take(3).map((v) => ((v as num) * 255).round().toRadixString(16).padLeft(2, '0')).join()}';
  for (final layer in (json['layers'] as List).cast<Map<String, dynamic>>()) {
    for (final shape
        in (layer['shapes'] as List).cast<Map<String, dynamic>>()) {
      if (shape['nm'] != '椭圆 1') continue;
      for (final item in (shape['it'] as List).cast<Map<String, dynamic>>()) {
        if (item['ty'] != 'fl') continue;
        final k = (item['c'] as Map)['k'] as List;
        if (k.isNotEmpty && k.first is Map) {
          for (final frame in k) {
            final start = (frame as Map)['s'];
            if (start is List) colors.add(toHex(start));
          }
        } else {
          colors.add(toHex(k));
        }
      }
    }
  }
  return colors;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('底部 Tab Lottie 资源文件', () {
    test('20 个资源均为可被 Lottie 正常解析的动画，且不依赖外部图片', () async {
      final paths = _allTabLottiePaths().toList();
      expect(paths, hasLength(20));

      for (final path in paths) {
        final bytes = await File(path).readAsBytes();
        // 先校验是合法 JSON，再交给 Lottie 解析，能区分「文件损坏」与「内容不被支持」
        final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        final composition = await LottieComposition.fromBytes(bytes);

        expect(composition.duration, greaterThan(Duration.zero), reason: path);

        // 资源中若带有外部图片引用，运行时会因找不到图片而显示空白
        final assets = (json['assets'] as List?) ?? const [];
        final externalImages = assets.where((a) =>
            a is Map && a['p'] is String && (a['p'] as String).isNotEmpty);
        expect(externalImages, isEmpty, reason: '$path 不应引用外部图片');
      }
    });

    test('动画画布尺寸：交易为 144×144（按 34 缩放展示），其余为 72×72（展示 24）', () async {
      for (final path in _allTabLottiePaths()) {
        final composition =
            await LottieComposition.fromBytes(await File(path).readAsBytes());
        final isTrade = path.contains('msx_tab_trade_');
        final expected = isTrade ? 144.0 : 72.0;

        expect(composition.bounds.width, expected, reason: path);
        expect(composition.bounds.height, expected, reason: path);
      }
    });

    test('同一 Tab 的亮色与暗色资源互不相同，选中与未选中资源也互不相同', () async {
      for (final key in _tabKeys) {
        final contents = <String, String>{};
        for (final dark in [true, false]) {
          for (final active in [true, false]) {
            final path = msxTabLottiePath(key, isDark: dark, isActive: active);
            contents[path] = await File(path).readAsString();
          }
        }
        // 4 个资源内容两两不同，避免误把亮色资源拷贝为暗色资源（或相反）
        expect(contents.values.toSet(), hasLength(4),
            reason: '$key 的 4 个资源存在内容重复');
      }
    });

    test('交易 Tab 暗色资源：选中前后圆底均为浅灰 #f2f4f6，点击后不再变为荧光绿', () async {
      for (final active in [false, true]) {
        final path = msxTabLottiePath('trade', isDark: true, isActive: active);
        expect(
          await _tradeCircleFillColors(path),
          {'#f2f4f6'},
          reason: '$path 圆底应始终为 #f2f4f6，不含荧光绿 #bcff2f',
        );
      }
    });

    test('交易 Tab 亮色资源保持圆底 #0d0e0f，不受暗色资源更新影响', () async {
      for (final active in [false, true]) {
        final path = msxTabLottiePath('trade', isDark: false, isActive: active);
        expect(await _tradeCircleFillColors(path), {'#0d0e0f'}, reason: path);
      }
    });
  });

  group('MSXHomeTabWidget Lottie 展示', () {
    tearDown(() {
      // 还原全局主题信息，避免影响同进程内的其他测试
      MSXAppInfoManager().initAppInfo(null);
    });

    /// 挂载单个 Tab 并等待 Lottie 资源加载完成
    Future<void> pumpTab(
      WidgetTester tester, {
      required String lottieKey,
      required bool isActive,
      double iconSize = 24,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                MSXHomeTabWidget(
                  itemData: MSXNavItemData(
                    path: '',
                    activePath: '',
                    label: 'Tab',
                    iconSize: iconSize,
                    lottieKey: lottieKey,
                  ),
                  isActive: isActive,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder lottieOf(String path) => find.byKey(ValueKey(path));

    testWidgets('亮色主题：未选中用 light_normal，选中后切换为 light_hover', (tester) async {
      MSXAppInfoManager().initAppInfo(MSXAppInfo(themeMode: 'light'));

      await pumpTab(tester, lottieKey: 'msx', isActive: false);
      expect(lottieOf('assets/lottie/msx_tab_msx_light_normal.json'),
          findsOneWidget);
      expect(
          lottieOf('assets/lottie/msx_tab_msx_light_hover.json'), findsNothing);

      await pumpTab(tester, lottieKey: 'msx', isActive: true);
      expect(lottieOf('assets/lottie/msx_tab_msx_light_hover.json'),
          findsOneWidget);
      expect(lottieOf('assets/lottie/msx_tab_msx_light_normal.json'),
          findsNothing);
    });

    testWidgets('暗色主题：未选中用 dark_normal，选中后切换为 dark_hover', (tester) async {
      MSXAppInfoManager().initAppInfo(MSXAppInfo(themeMode: 'dark'));

      await pumpTab(tester, lottieKey: 'wallet', isActive: false);
      expect(lottieOf('assets/lottie/msx_tab_wallet_dark_normal.json'),
          findsOneWidget);

      await pumpTab(tester, lottieKey: 'wallet', isActive: true);
      expect(lottieOf('assets/lottie/msx_tab_wallet_dark_hover.json'),
          findsOneWidget);
      expect(lottieOf('assets/lottie/msx_tab_wallet_light_hover.json'),
          findsNothing);
    });

    testWidgets('五个 Tab 在亮暗色下均能加载对应资源且无异常', (tester) async {
      for (final theme in ['light', 'dark']) {
        MSXAppInfoManager().initAppInfo(MSXAppInfo(themeMode: theme));
        for (final key in _tabKeys) {
          for (final active in [false, true]) {
            await pumpTab(tester,
                lottieKey: key,
                isActive: active,
                iconSize: key == 'trade' ? kMSXMainTradeIconSize : 24);
            final path = msxTabLottiePath(key,
                isDark: theme == 'dark', isActive: active);
            expect(lottieOf(path), findsOneWidget, reason: path);
            expect(tester.takeException(), isNull, reason: path);
          }
        }
      }
    });

    testWidgets('普通 Tab 展示 24×24，交易 Tab 展示 34×34', (tester) async {
      MSXAppInfoManager().initAppInfo(MSXAppInfo(themeMode: 'light'));

      await pumpTab(tester, lottieKey: 'market', isActive: false);
      final normal = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
      expect(normal.width, kMSXTabLottieSize);
      expect(normal.height, kMSXTabLottieSize);
      expect(kMSXTabLottieSize, 24);

      await pumpTab(tester,
          lottieKey: 'trade', isActive: false, iconSize: kMSXMainTradeIconSize);
      final trade = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
      expect(trade.width, 34);
      expect(trade.height, 34);
    });
  });
}
