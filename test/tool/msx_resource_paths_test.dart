import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_asset_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const svgIcons = [
    'msx_icons_icon_back',
    'msx_user_scan',
    'msx_user_settings',
    'msx_futures_share_icon',
    'msx_wallets_btc',
    'msx_wallets_usdt',
  ];
  for (final icon in svgIcons) {
    test('$icon 从 Flutter 资产包绘制出非透明像素', () async {
      final graphic = await vg.loadPicture(
        SvgAssetLoader('assets/msxImage/$icon.svg'),
        null,
      );
      addTearDown(graphic.picture.dispose);
      final image = await graphic.picture.toImage(
        graphic.size.width.ceil(),
        graphic.size.height.ceil(),
      );
      addTearDown(image.dispose);
      final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      var visiblePixels = 0;
      for (var offset = 3; offset < pixels.lengthInBytes; offset += 4) {
        if (pixels.getUint8(offset) != 0) visiblePixels++;
      }
      expect(visiblePixels, greaterThan(0));
    });
  }

  test('迁移后的资源进入 Flutter 资产清单并可加载，旧路径不再打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    // Card 模块前缀已经包含 card，不再打包重复的 jc_card 中间路径。
    expect(
        bundled.where((path) => path.contains('/msx_card_jc_card_')), isEmpty);
    // 逐一验证迁移资源的打包入口，避免仅修改生成常量而遗漏真实文件。
    const paths = <String, String>{
      'assets/msxImage/msx_jupay_currency_selected_circle.svg':
          'assets/msxImage/msx_currency_selected_circle.svg',
      'assets/msxImage/msx_jupay_transfer.svg':
          'assets/msxImage/msx_transfer.svg',
      'assets/msxImage/msx_jucard_jc_recharge.svg':
          'assets/msxImage/msx_card_jc_recharge.svg',
    };
    for (final entry in paths.entries) {
      expect(bundled, contains(entry.value), reason: entry.value);
      expect(bundled, isNot(contains(entry.key)), reason: entry.key);
      expect((await rootBundle.load(entry.value)).lengthInBytes, greaterThan(0),
          reason: entry.value);
      if (entry.key.contains('/msx_jupay_')) {
        final previousPath = entry.key.replaceFirst('/msx_jupay_', '/msx_pay_');
        expect(bundled, isNot(contains(previousPath)), reason: previousPath);
      }
    }
  });

  test('退役的启动、刷新、滑动确认、模式切换和旧底栏资源不再打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    const retired = [
      'msx_icons_more.png',
      'msx_k_alert.png',
      'msx_login_app_launch_lottie.json',
      'msx_rive_home_nav_tab.riv',
      'msx_rive_pull_to_refresh.riv',
      'msx_rive_ribbon.riv',
      'msx_slider_arrow.json',
      'msx_slider_button_success.json',
      'msx_jupay_slider_arrow.json',
      'msx_jupay_slider_button_success.json',
      'msx_pay_slider_arrow.json',
      'msx_pay_slider_button_success.json',
      'msx_web3_switch_exchange.json',
      'msx_web3_switch_exchange_cn.json',
      'msx_web3_switch_exchange_cn_dark.json',
      'msx_web3_switch_exchange_dark.json',
      'msx_web3_switch_pay.json',
      'msx_web3_switch_pay_cn.json',
      'msx_web3_switch_pay_cn_dark.json',
      'msx_web3_switch_pay_dark.json',
      'msx_web3_switch_wallet.json',
      'msx_web3_switch_wallet_cn.json',
      'msx_web3_switch_wallet_cn_dark.json',
      'msx_web3_switch_wallet_dark.json',
    ];
    final retiredPaths = retired.map((name) => 'assets/msxImage/$name').toSet();
    expect(bundled.intersection(retiredPaths), isEmpty);
    expect(bundled, contains('assets/msxImage/msx_k_liquidity_warning.svg'));
  });

  // 仍在用的精简命名资源继续验证打包、旧路径移除和明暗配对。
  test('仍在用的资源使用精简路径，旧路径不再打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    const renamed = <String, String>{
      'assets/images/icon/search_default_search.svg':
          'assets/images/icon/search_default.svg',
      'assets/msxImage/msx_futures_futuresFee.svg':
          'assets/msxImage/msx_futures_fee.svg',
      'assets/msxImage/msx_futures_futuresInfo.svg':
          'assets/msxImage/msx_futures_info.svg',
      'assets/msxImage/msx_futures_jc_futures_drawer_hot_icon.svg':
          'assets/msxImage/msx_futures_drawer_hot_icon.svg',
      'assets/msxImage/msx_futures_jc_futures_tips.svg':
          'assets/msxImage/msx_futures_tips.svg',
      'assets/msxImage/msx_third_ic_third_pay_seach.svg':
          'assets/msxImage/msx_third_pay_seach.svg',
      'assets/msxImage/msx_web3_ic_web3_more.svg':
          'assets/msxImage/msx_web3_more.svg',
    };
    expect(renamed, hasLength(7));
    for (final entry in renamed.entries) {
      expect(bundled, contains(entry.value), reason: entry.value);
      expect(bundled, isNot(contains(entry.key)), reason: entry.key);
      expect((await rootBundle.load(entry.value)).lengthInBytes, greaterThan(0),
          reason: entry.value);
      if (entry.value.endsWith('_dark.svg')) {
        expect(
            bundled, contains(entry.value.replaceFirst('_dark.svg', '.svg')));
      }
    }
  });

  test('红包共用关闭图标及印度国旗仍打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    for (final path in [
      'assets/msxImage/msx_home_close.svg',
      'assets/images/country/IN.png',
    ]) {
      expect(manifest.listAssets(), contains(path), reason: path);
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0),
          reason: path);
    }
  });

  test('在用基础图可加载且深色模式回退到基础图', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    MSXAssetCache.setMockAssets(bundled);
    addTearDown(MSXAssetCache.reset);
    const retained = <String>[
      'assets/msxImage/msx_wallets_wallet_account_onchain.svg',
      'assets/msxImage/msx_card_jc_recharge.svg',
      'assets/msxImage/msx_finance_back_to_top.svg',
      'assets/msxImage/msx_finance_info.svg',
      'assets/msxImage/msx_icons_tips.svg',
      'assets/msxImage/msx_transfer.svg',
      'assets/msxImage/msx_spot_buying_coins_icon.svg',
      'assets/msxImage/msx_spot_copy_icon.svg',
      'assets/msxImage/msx_staking_right_next.svg',
      'assets/msxImage/msx_user_arrow_right.svg',
      'assets/msxImage/msx_wallets_save_address_uncheck.svg',
      'assets/msxImage/msx_wallets_wallet_convert.svg',
    ];
    for (final path in retained) {
      expect(bundled, contains(path), reason: path);
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0),
          reason: path);
      expect(MSXAssetCache.getThemedAssetPath(path, isDark: true), path);
    }
  });

  test('首页在用图标可以从测试资产包解码', () async {
    const vectors = <String>[
      'assets/msxImage/msx_home_bar_new_label.svg',
      'assets/msxImage/msx_home_chat.svg',
      'assets/msxImage/msx_home_navigation_dropdown.svg',
      'assets/msxImage/msx_home_notice.svg',
      'assets/msxImage/msx_home_scan.svg',
      'assets/msxImage/msx_home_search.svg',
      'assets/msxImage/msx_home_user.svg',
      'assets/msxImage/msx_home_edit-line.svg',
      'assets/msxImage/msx_home_minus.svg',
      'assets/msxImage/msx_home_plus.svg',
      'assets/msxImage/msx_home_reset.svg',
      'assets/msxImage/msx_home_vajra_label_hot.svg',
      'assets/msxImage/msx_home_vajra_label_new.svg',
      'assets/msxImage/msx_home_vajra_more.svg',
      'assets/msxImage/msx_home_vajra_more_dark.svg',
      'assets/msxImage/msx_home_keep_your_safety_tip_one.svg',
      'assets/msxImage/msx_home_keep_your_safety_tip_one_dark.svg',
      'assets/msxImage/msx_home_keep_your_safety_tip_two.svg',
      'assets/msxImage/msx_home_keep_your_safety_tip_two_dark.svg',
      'assets/msxImage/msx_home_safety_tip_right_arrow.svg',
      'assets/msxImage/msx_home_balance_display.svg',
      'assets/msxImage/msx_home_balance_hiden.svg',
    ];
    for (final path in vectors) {
      final graphic = await vg.loadPicture(SvgAssetLoader(path), null);
      try {
        expect(graphic.size.width, greaterThan(0), reason: path);
        expect(graphic.size.height, greaterThan(0), reason: path);
      } finally {
        graphic.picture.dispose();
      }
    }
  });
}
