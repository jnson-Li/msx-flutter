import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_asset_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('迁移后的资源进入 Flutter 资产清单并可加载，旧路径不再打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    // Card 模块前缀已经包含 card，不再打包重复的 jc_card 中间路径。
    expect(
        bundled.where((path) => path.contains('/msx_card_jc_card_')), isEmpty);
    // 逐一验证迁移资源的打包入口，避免仅修改生成常量而遗漏真实文件。
    const paths = <String, String>{
      'assets/msxImage/msx_jupay_currency_selected_circle.svg':
          'assets/msxImage/msx_pay_currency_selected_circle.svg',
      'assets/msxImage/msx_jupay_slider_button_success.json':
          'assets/msxImage/msx_pay_slider_button_success.json',
      'assets/msxImage/msx_jupay_transfer.svg':
          'assets/msxImage/msx_pay_transfer.svg',
      'assets/msxImage/msx_jucard_jc_recharge.svg':
          'assets/msxImage/msx_card_jc_recharge.svg',
      'assets/msxImage/msx_jupay_slider_arrow.json':
          'assets/msxImage/msx_pay_slider_arrow.json',
    };
    for (final entry in paths.entries) {
      expect(bundled, contains(entry.value), reason: entry.value);
      expect(bundled, isNot(contains(entry.key)), reason: entry.key);
      expect((await rootBundle.load(entry.value)).lengthInBytes, greaterThan(0),
          reason: entry.value);
    }
  });

  // 仍在用的精简命名资源继续验证打包、旧路径移除和明暗配对。
  test('仍在用的资源使用精简路径，旧路径不再打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    const renamed = <String, String>{
      'assets/images/icon/search_default_search.svg':
          'assets/images/icon/search_default.svg',
      'assets/msxImage/msx_finance_new_finance_icon_record.svg':
          'assets/msxImage/msx_finance_new_record.svg',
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
    expect(renamed, hasLength(8));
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

  test('退役资源的迁移前后路径均不打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    expect(bundled, isNot(contains('assets/images/currency/INR.svg')));
    const retired = <String, String>{
      'assets/msxImage/msx_jucard_jc_right_arrow_icon.svg':
          'assets/msxImage/msx_card_jc_right_arrow_icon.svg',
      'assets/msxImage/msx_jupay_transfer_dark.svg':
          'assets/msxImage/msx_pay_transfer_dark.svg',
      'assets/msxImage/msx_jucard_jc_recharge_dark.svg':
          'assets/msxImage/msx_card_jc_recharge_dark.svg',
      'assets/imageRes/coinvex_icons_inr_icon.svg':
          'assets/msxImage/msx_icons_inr_icon.svg',
      'assets/imageRes/coinvex_home_red_packet_empty_error.webp':
          'assets/msxImage/msx_home_red_packet_empty_error.webp',
      'assets/imageRes/coinvex_home_red_packet_expire_error.webp':
          'assets/msxImage/msx_home_red_packet_expire_error.webp',
      'assets/imageRes/coinvex_home_red_packet_limit_error.webp':
          'assets/msxImage/msx_home_red_packet_limit_error.webp',
      'assets/imageRes/coinvex_home_red_packet_repeat_error.webp':
          'assets/msxImage/msx_home_red_packet_repeat_error.webp',
      'assets/imageRes/coinvex_home_red_packet_take_success.webp':
          'assets/msxImage/msx_home_red_packet_take_success.webp',
      'assets/imageRes/coinvex_invitation_red_packet_arrow_icon.webp':
          'assets/msxImage/msx_invitation_red_packet_arrow_icon.webp',
      'assets/imageRes/coinvex_home_edit_logo.png':
          'assets/msxImage/msx_home_edit_logo.png',
      'assets/imageRes/coinvex_home_eye-show-close.svg':
          'assets/msxImage/msx_home_eye-show-close.svg',
      'assets/imageRes/coinvex_home_eye-show-visible.svg':
          'assets/msxImage/msx_home_eye-show-visible.svg',
      'assets/imageRes/coinvex_home_home-menu-burger.svg':
          'assets/msxImage/msx_home_menu_burger.svg',
      'assets/msxImage/msx_home_home-menu-burger.svg':
          'assets/msxImage/msx_home_menu_burger.svg',
      'assets/msxImage/msx_jupay_red_packet_dark.svg':
          'assets/msxImage/msx_pay_red_packet_dark.svg',
      'assets/msxImage/msx_jupay_software_del.svg':
          'assets/msxImage/msx_pay_software_del.svg',
      'assets/msxImage/msx_jupay_recevie.svg':
          'assets/msxImage/msx_pay_recevie.svg',
      'assets/msxImage/msx_jupay_processs.svg':
          'assets/msxImage/msx_pay_processs.svg',
      'assets/msxImage/msx_jupay_financial_dark.svg':
          'assets/msxImage/msx_pay_financial_dark.svg',
      'assets/msxImage/msx_jupay_fail.svg': 'assets/msxImage/msx_pay_fail.svg',
      'assets/msxImage/msx_jupay_info.svg': 'assets/msxImage/msx_pay_info.svg',
      'assets/msxImage/msx_jupay_global_redemption.svg':
          'assets/msxImage/msx_pay_global_redemption.svg',
      'assets/msxImage/msx_jupay_recevie_dark.svg':
          'assets/msxImage/msx_pay_recevie_dark.svg',
      'assets/msxImage/msx_jupay_financial.svg':
          'assets/msxImage/msx_pay_financial.svg',
      'assets/msxImage/msx_jupay_dialog_waring.svg':
          'assets/msxImage/msx_pay_dialog_waring.svg',
      'assets/msxImage/msx_jupay_processs_dark.svg':
          'assets/msxImage/msx_pay_processs_dark.svg',
      'assets/msxImage/msx_jupay_global_redemption_dark.svg':
          'assets/msxImage/msx_pay_global_redemption_dark.svg',
      'assets/msxImage/msx_jupay_success.svg':
          'assets/msxImage/msx_pay_success.svg',
      'assets/msxImage/msx_jupay_red_packet.svg':
          'assets/msxImage/msx_pay_red_packet.svg',
      'assets/msxImage/msx_jupay_ju_pay_card_del.svg':
          'assets/msxImage/msx_pay_card_del.svg',
      'assets/msxImage/msx_jupay_ju_pay_arrow_next.svg':
          'assets/msxImage/msx_pay_arrow_next.svg',
      'assets/msxImage/msx_jupay_copy.svg': 'assets/msxImage/msx_pay_copy.svg',
      'assets/msxImage/msx_jupay_category_dropdown.svg':
          'assets/msxImage/msx_pay_category_dropdown.svg',
      'assets/msxImage/msx_jupay_right_arrow.svg':
          'assets/msxImage/msx_pay_right_arrow.svg',
      'assets/msxImage/msx_jupay_category_dropdown_dark.svg':
          'assets/msxImage/msx_pay_category_dropdown_dark.svg',
      'assets/msxImage/msx_jupay_ju_pay_card_del_dark.svg':
          'assets/msxImage/msx_pay_card_del_dark.svg',
      'assets/msxImage/msx_jupay_savo_deposit_record.svg':
          'assets/msxImage/msx_pay_savo_deposit_record.svg',
      'assets/msxImage/msx_jupay_bank_edit.svg':
          'assets/msxImage/msx_pay_bank_edit.svg',
      'assets/msxImage/msx_jupay_more_info.svg':
          'assets/msxImage/msx_pay_more_info.svg',
      'assets/msxImage/msx_jupay_right_arrow_16x16_with_padding_min.svg':
          'assets/msxImage/msx_pay_right_arrow_16x16_with_padding_min.svg',
      'assets/msxImage/msx_jupay_right_arrow_16x16_with_padding.svg':
          'assets/msxImage/msx_pay_right_arrow_16x16_with_padding.svg',
      'assets/msxImage/msx_jupay_ic_remittance_bank.png':
          'assets/msxImage/msx_pay_ic_remittance_bank.png',
      'assets/msxImage/msx_jupay_bank_card_edit.svg':
          'assets/msxImage/msx_pay_bank_card_edit.svg',
      'assets/msxImage/msx_jucard_jc_record_transfer_icon.svg':
          'assets/msxImage/msx_card_jc_record_transfer_icon.svg',
      'assets/msxImage/msx_jupay_right_arrow_20x20_with_padding.svg':
          'assets/msxImage/msx_pay_right_arrow_20x20_with_padding.svg',
      'assets/msxImage/msx_jupay_fiat_deposit_dark.svg':
          'assets/msxImage/msx_pay_fiat_deposit_dark.svg',
      'assets/msxImage/msx_jupay_fiat_deposit.svg':
          'assets/msxImage/msx_pay_fiat_deposit.svg',
      'assets/msxImage/msx_jupay_usercenter_order_record_dark.svg':
          'assets/msxImage/msx_pay_usercenter_order_record_dark.svg',
      'assets/msxImage/msx_jupay_scan.svg': 'assets/msxImage/msx_pay_scan.svg',
      'assets/msxImage/msx_jucard_jc_record_common_icon.svg':
          'assets/msxImage/msx_card_jc_record_common_icon.svg',
      'assets/msxImage/msx_jupay_home_right_arrow.svg':
          'assets/msxImage/msx_pay_home_right_arrow.svg',
      'assets/msxImage/msx_jucard_jc_record_financial_management_icon.svg':
          'assets/msxImage/msx_card_jc_record_financial_management_icon.svg',
      'assets/msxImage/msx_jupay_arrow_last.svg':
          'assets/msxImage/msx_pay_arrow_last.svg',
      'assets/msxImage/msx_jupay_home_navigation_setting.svg':
          'assets/msxImage/msx_pay_home_navigation_setting.svg',
      'assets/msxImage/msx_jucard_jc_record_refund_icon.svg':
          'assets/msxImage/msx_card_jc_record_refund_icon.svg',
      'assets/msxImage/msx_jupay_usercenter_order_record.svg':
          'assets/msxImage/msx_pay_usercenter_order_record.svg',
      'assets/msxImage/msx_jupay_payment_order_drag.svg':
          'assets/msxImage/msx_pay_payment_order_drag.svg',
      'assets/msxImage/msx_jucard_jc_record_deposit_icon.svg':
          'assets/msxImage/msx_card_jc_record_deposit_icon.svg',
      'assets/msxImage/msx_jupay_scan_dark.svg':
          'assets/msxImage/msx_pay_scan_dark.svg',
      'assets/msxImage/msx_jucard_jc_record_sell_icon.svg':
          'assets/msxImage/msx_card_jc_record_sell_icon.svg',
      'assets/msxImage/msx_jupay_usercenter_transfer.svg':
          'assets/msxImage/msx_pay_usercenter_transfer.svg',
      'assets/msxImage/msx_jupay_card_management_navigation_edit.svg':
          'assets/msxImage/msx_pay_card_management_navigation_edit.svg',
      'assets/msxImage/msx_jucard_jc_record_recharge_icon.svg':
          'assets/msxImage/msx_card_jc_record_recharge_icon.svg',
      'assets/msxImage/msx_jupay_remittance_alipay.png':
          'assets/msxImage/msx_pay_remittance_alipay.png',
      'assets/msxImage/msx_jucard_jc_record_receipt_icon.svg':
          'assets/msxImage/msx_card_jc_record_receipt_icon.svg',
      'assets/msxImage/msx_jupay_card_management_navigation_edit_dark.svg':
          'assets/msxImage/msx_pay_card_management_navigation_edit_dark.svg',
      'assets/msxImage/msx_jupay_usercenter_transfer_dark.svg':
          'assets/msxImage/msx_pay_usercenter_transfer_dark.svg',
      'assets/msxImage/msx_jupay_home_navigation_setting_dark.svg':
          'assets/msxImage/msx_pay_home_navigation_setting_dark.svg',
      'assets/msxImage/msx_jupay_info_dark.svg':
          'assets/msxImage/msx_pay_info_dark.svg',
      'assets/msxImage/msx_c2c_ic_c2c_bill_grey.svg':
          'assets/msxImage/msx_c2c_bill_grey.svg',
      'assets/msxImage/msx_c2c_ic_c2c_bill_primary.svg':
          'assets/msxImage/msx_c2c_bill_primary.svg',
      'assets/msxImage/msx_c2c_ic_c2c_bill_primary_dark.svg':
          'assets/msxImage/msx_c2c_bill_primary_dark.svg',
      'assets/msxImage/msx_c2c_ic_c2c_cc_trade_grey.svg':
          'assets/msxImage/msx_c2c_cc_trade_grey.svg',
      'assets/msxImage/msx_c2c_ic_c2c_cc_trade_primary.svg':
          'assets/msxImage/msx_c2c_cc_trade_primary.svg',
      'assets/msxImage/msx_c2c_ic_c2c_cc_trade_primary_dark.svg':
          'assets/msxImage/msx_c2c_cc_trade_primary_dark.svg',
      'assets/msxImage/msx_c2c_ic_c2c_mine_grey.svg':
          'assets/msxImage/msx_c2c_mine_grey.svg',
      'assets/msxImage/msx_c2c_ic_c2c_mine_primary.svg':
          'assets/msxImage/msx_c2c_mine_primary.svg',
      'assets/msxImage/msx_c2c_ic_c2c_mine_primary_dark.svg':
          'assets/msxImage/msx_c2c_mine_primary_dark.svg',
      'assets/msxImage/msx_c2c_ic_c2c_msg_grey.svg':
          'assets/msxImage/msx_c2c_msg_grey.svg',
      'assets/msxImage/msx_c2c_ic_c2c_msg_primary.svg':
          'assets/msxImage/msx_c2c_msg_primary.svg',
      'assets/msxImage/msx_c2c_ic_c2c_msg_primary_dark.svg':
          'assets/msxImage/msx_c2c_msg_primary_dark.svg',
      'assets/msxImage/msx_card_ic_card_appling.svg':
          'assets/msxImage/msx_card_applying.svg',
      'assets/msxImage/msx_icons_share_share_icon.svg':
          'assets/msxImage/msx_icons_share.svg',
      'assets/msxImage/msx_jucard_ic_jucard_appling.svg':
          'assets/msxImage/msx_card_applying.svg',
      'assets/msxImage/msx_jucard_jc_add_pic.svg':
          'assets/msxImage/msx_card_jc_add_pic.svg',
      'assets/msxImage/msx_jucard_jc_apply_success.svg':
          'assets/msxImage/msx_card_jc_apply_success.svg',
      'assets/msxImage/msx_jucard_jc_cancel_phone.svg':
          'assets/msxImage/msx_card_jc_cancel_phone.svg',
      'assets/msxImage/msx_jucard_jc_cancel_phone_dark.svg':
          'assets/msxImage/msx_card_jc_cancel_phone_dark.svg',
      'assets/msxImage/msx_jucard_jc_entity_card_menu.svg':
          'assets/msxImage/msx_card_jc_entity_card_menu.svg',
      'assets/msxImage/msx_jucard_jc_entity_card_menu_dark.svg':
          'assets/msxImage/msx_card_jc_entity_card_menu_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_3ds.svg':
          'assets/msxImage/msx_card_3ds.svg',
      'assets/msxImage/msx_jucard_jc_jucard_3ds_dark.svg':
          'assets/msxImage/msx_card_3ds_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_apply_failed.svg':
          'assets/msxImage/msx_card_apply_failed.svg',
      'assets/msxImage/msx_jucard_jc_jucard_brand.svg':
          'assets/msxImage/msx_card_brand.svg',
      'assets/msxImage/msx_jucard_jc_jucard_daily_quota_icon.svg':
          'assets/msxImage/msx_card_daily_quota_icon.svg',
      'assets/msxImage/msx_jucard_jc_jucard_daily_quota_icon_dark.svg':
          'assets/msxImage/msx_card_daily_quota_icon_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_info.svg':
          'assets/msxImage/msx_card_info.svg',
      'assets/msxImage/msx_jucard_jc_jucard_info_dark.svg':
          'assets/msxImage/msx_card_info_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_menu_more.svg':
          'assets/msxImage/msx_card_menu_more.svg',
      'assets/msxImage/msx_jucard_jc_jucard_menu_more_dark.svg':
          'assets/msxImage/msx_card_menu_more_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_pre_fee_icon.svg':
          'assets/msxImage/msx_card_pre_fee_icon.svg',
      'assets/msxImage/msx_jucard_jc_jucard_pre_fee_icon_dark.svg':
          'assets/msxImage/msx_card_pre_fee_icon_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_qa_expand.svg':
          'assets/msxImage/msx_card_qa_expand.svg',
      'assets/msxImage/msx_jucard_jc_jucard_qa_unexpand.svg':
          'assets/msxImage/msx_card_qa_unexpand.svg',
      'assets/msxImage/msx_jucard_jc_jucard_recharge_fee_icon.svg':
          'assets/msxImage/msx_card_recharge_fee_icon.svg',
      'assets/msxImage/msx_jucard_jc_jucard_recharge_fee_icon_dark.svg':
          'assets/msxImage/msx_card_recharge_fee_icon_dark.svg',
      'assets/msxImage/msx_jucard_jc_landing_linear_gradient_bg.png':
          'assets/msxImage/msx_card_jc_landing_linear_gradient_bg.png',
      'assets/msxImage/msx_jucard_jc_question_circle.svg':
          'assets/msxImage/msx_card_jc_question_circle.svg',
      'assets/msxImage/msx_jucard_jc_record_remittance_icon.svg':
          'assets/msxImage/msx_card_jc_record_remittance_icon.svg',
      'assets/msxImage/msx_jucard_jc_select_circle_icon.svg':
          'assets/msxImage/msx_card_jc_select_circle_icon.svg',
      'assets/msxImage/msx_jucard_jc_select_icon.svg':
          'assets/msxImage/msx_card_jc_select_icon.svg',
      'assets/msxImage/msx_jucard_jc_unselect_circle_icon.svg':
          'assets/msxImage/msx_card_jc_unselect_circle_icon.svg',
      'assets/msxImage/msx_jucard_jc_unselect_icon.svg':
          'assets/msxImage/msx_card_jc_unselect_icon.svg',
      'assets/msxImage/msx_jucard_jc_update_phone.svg':
          'assets/msxImage/msx_card_jc_update_phone.svg',
      'assets/msxImage/msx_jucard_jc_update_phone_dark.svg':
          'assets/msxImage/msx_card_jc_update_phone_dark.svg',
      'assets/msxImage/msx_jucard_landing_advantage_one.svg':
          'assets/msxImage/msx_card_landing_advantage_one.svg',
      'assets/msxImage/msx_jucard_landing_advantage_three.svg':
          'assets/msxImage/msx_card_landing_advantage_three.svg',
      'assets/msxImage/msx_jucard_landing_advantage_two.svg':
          'assets/msxImage/msx_card_landing_advantage_two.svg',
      'assets/msxImage/msx_jucard_landing_binding.png':
          'assets/msxImage/msx_card_landing_binding.png',
      'assets/msxImage/msx_jucard_landing_consume.png':
          'assets/msxImage/msx_card_landing_consume.png',
      'assets/msxImage/msx_jucard_landing_future_assure.png':
          'assets/msxImage/msx_card_landing_future_assure.png',
      'assets/msxImage/msx_jucard_landing_future_four.png':
          'assets/msxImage/msx_card_landing_future_four.png',
      'assets/msxImage/msx_jucard_landing_future_funds.png':
          'assets/msxImage/msx_card_landing_future_funds.png',
      'assets/msxImage/msx_jucard_landing_future_one.png':
          'assets/msxImage/msx_card_landing_future_one.png',
      'assets/msxImage/msx_jucard_landing_future_three.png':
          'assets/msxImage/msx_card_landing_future_three.png',
      'assets/msxImage/msx_jucard_landing_future_two.png':
          'assets/msxImage/msx_card_landing_future_two.png',
      'assets/msxImage/msx_jucard_landing_future_visa.png':
          'assets/msxImage/msx_card_landing_future_visa.png',
      'assets/msxImage/msx_jucard_landing_recharge.png':
          'assets/msxImage/msx_card_landing_recharge.png',
      'assets/msxImage/msx_jucard_landing_start_card.png':
          'assets/msxImage/msx_card_landing_start_card.png',
      'assets/msxImage/msx_jucard_trade_hint_icon.svg':
          'assets/msxImage/msx_card_trade_hint_icon.svg',
      'assets/msxImage/msx_jupay_c2c.svg':
          'assets/msxImage/msx_pay_c2c.svg',
      'assets/msxImage/msx_jupay_c2c_buy.svg':
          'assets/msxImage/msx_pay_c2c_buy.svg',
      'assets/msxImage/msx_jupay_c2c_buy_dark.svg':
          'assets/msxImage/msx_pay_c2c_buy_dark.svg',
      'assets/msxImage/msx_jupay_c2c_dark.svg':
          'assets/msxImage/msx_pay_c2c_dark.svg',
      'assets/msxImage/msx_jupay_c2c_sell.svg':
          'assets/msxImage/msx_pay_c2c_sell.svg',
      'assets/msxImage/msx_jupay_c2c_sell_dark.svg':
          'assets/msxImage/msx_pay_c2c_sell_dark.svg',
      'assets/msxImage/msx_jupay_deposit.svg':
          'assets/msxImage/msx_pay_deposit.svg',
      'assets/msxImage/msx_jupay_deposit_dark.svg':
          'assets/msxImage/msx_pay_deposit_dark.svg',
      'assets/msxImage/msx_jupay_fast_buy.svg':
          'assets/msxImage/msx_pay_fast_buy.svg',
      'assets/msxImage/msx_jupay_fast_buy_dark.svg':
          'assets/msxImage/msx_pay_fast_buy_dark.svg',
      'assets/msxImage/msx_jupay_fast_sell.svg':
          'assets/msxImage/msx_pay_fast_sell.svg',
      'assets/msxImage/msx_jupay_fast_sell_dark.svg':
          'assets/msxImage/msx_pay_fast_sell_dark.svg',
      'assets/msxImage/msx_jupay_home.svg':
          'assets/msxImage/msx_pay_home.svg',
      'assets/msxImage/msx_jupay_home_card.svg':
          'assets/msxImage/msx_pay_home_card.svg',
      'assets/msxImage/msx_jupay_home_discover.svg':
          'assets/msxImage/msx_pay_home_discover.svg',
      'assets/msxImage/msx_jupay_home_transfer.svg':
          'assets/msxImage/msx_pay_home_transfer.svg',
      'assets/msxImage/msx_jupay_jc_descover_crown.svg':
          'assets/msxImage/msx_pay_jc_descover_crown.svg',
      'assets/msxImage/msx_jupay_jc_discover_cake.svg':
          'assets/msxImage/msx_pay_jc_discover_cake.svg',
      'assets/msxImage/msx_jupay_jc_discover_line.png':
          'assets/msxImage/msx_pay_jc_discover_line.png',
      'assets/msxImage/msx_jupay_jc_discover_mic.svg':
          'assets/msxImage/msx_pay_jc_discover_mic.svg',
      'assets/msxImage/msx_jupay_jc_discover_movie.svg':
          'assets/msxImage/msx_pay_jc_discover_movie.svg',
      'assets/msxImage/msx_jupay_order_record.svg':
          'assets/msxImage/msx_pay_order_record.svg',
      'assets/msxImage/msx_jupay_order_record_dark.svg':
          'assets/msxImage/msx_pay_order_record_dark.svg',
      'assets/msxImage/msx_jupay_payment_qr.svg':
          'assets/msxImage/msx_pay_payment_qr.svg',
      'assets/msxImage/msx_jupay_payment_qr_dark.svg':
          'assets/msxImage/msx_pay_payment_qr_dark.svg',
      'assets/msxImage/msx_jupay_quick_buy.svg':
          'assets/msxImage/msx_pay_quick_buy.svg',
      'assets/msxImage/msx_jupay_quick_buy_dark.svg':
          'assets/msxImage/msx_pay_quick_buy_dark.svg',
      'assets/msxImage/msx_jupay_recharge.svg':
          'assets/msxImage/msx_pay_recharge.svg',
      'assets/msxImage/msx_p2p_icon_p2p_icon_otc_advance_tag.svg':
          'assets/msxImage/msx_p2p_otc_advance_tag.svg',
      'assets/msxImage/msx_p2p_icon_p2p_merchant_application.svg':
          'assets/msxImage/msx_p2p_merchant_application.svg',
      'assets/msxImage/msx_p2p_icon_p2p_user_center.svg':
          'assets/msxImage/msx_p2p_user_center.svg',
      'assets/msxImage/msx_spot_ju_normal_account_icon.svg':
          'assets/msxImage/msx_spot_normal_account_icon.svg',
      'assets/msxImage/msx_spot_ju_vault_account_empty.svg':
          'assets/msxImage/msx_spot_vault_account_empty.svg',
      'assets/msxImage/msx_spot_ju_vault_account_icon.svg':
          'assets/msxImage/msx_spot_vault_account_icon.svg',
      'assets/msxImage/msx_spot_ju_wallet_info.svg':
          'assets/msxImage/msx_spot_wallet_info.svg',
      'assets/msxImage/msx_spot_ju_wallet_select.svg':
          'assets/msxImage/msx_spot_wallet_select.svg',
      'assets/msxImage/msx_third_ic_third_pay_order_complete.svg':
          'assets/msxImage/msx_third_pay_order_complete.svg',
      'assets/msxImage/msx_third_ic_third_pay_order_fail.svg':
          'assets/msxImage/msx_third_pay_order_fail.svg',
      'assets/msxImage/msx_third_ic_third_pay_zfb.svg':
          'assets/msxImage/msx_third_pay_zfb.svg',
      'assets/msxImage/msx_web3_ic_web3_arrow_down.svg':
          'assets/msxImage/msx_web3_arrow_down.svg',
      'assets/msxImage/msx_web3_ic_web3_coin_link.svg':
          'assets/msxImage/msx_web3_coin_link.svg',
      'assets/msxImage/msx_web3_ic_web3_create.svg':
          'assets/msxImage/msx_web3_create.svg',
      'assets/msxImage/msx_web3_ic_web3_error.svg':
          'assets/msxImage/msx_web3_error.svg',
      'assets/msxImage/msx_web3_ic_web3_import.svg':
          'assets/msxImage/msx_web3_import.svg',
      'assets/msxImage/msx_web3_ic_web3_trade_add.svg':
          'assets/msxImage/msx_web3_trade_add.svg',
      'assets/msxImage/msx_web3_ic_web3_trade_add_crypto.svg':
          'assets/msxImage/msx_web3_trade_add_crypto.svg',
      'assets/msxImage/msx_web3_ic_web3_trade_arrow_right.svg':
          'assets/msxImage/msx_web3_trade_arrow_right.svg',
      'assets/msxImage/msx_web3_ic_web3_trade_close.svg':
          'assets/msxImage/msx_web3_trade_close.svg',
      'assets/msxImage/msx_web3_ic_web3_trade_copy.svg':
          'assets/msxImage/msx_web3_trade_copy.svg',
      'assets/msxImage/msx_web3_ic_web3_trade_gas_arrow_down.svg':
          'assets/msxImage/msx_web3_trade_gas_arrow_down.svg',
      'assets/msxImage/msx_web3_ic_web3_trade_scan.svg':
          'assets/msxImage/msx_web3_trade_scan.svg',
      'assets/msxImage/msx_web3_ic_web3_trade_scan_dark.svg':
          'assets/msxImage/msx_web3_trade_scan_dark.svg',
    };
    for (final entry in retired.entries) {
      expect(bundled, isNot(contains(entry.key)), reason: entry.key);
      expect(bundled, isNot(contains(entry.value)), reason: entry.value);
    }
  });

  test('闲置资源不打包且在用基础图仍可加载', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    const retired = <String>[
      'assets/images/icon/earn.svg',
      'assets/msxImage/msx_finance_filter.svg',
      'assets/msxImage/msx_home_arrow_right.svg',
      'assets/msxImage/msx_home_exchange_mode_close.svg',
      'assets/msxImage/msx_home_pay.svg',
      'assets/msxImage/msx_home_pay_dark.svg',
      'assets/msxImage/msx_icons_khr_icon.svg',
      'assets/msxImage/msx_icons_notification_popular_activity_logo.svg',
      'assets/msxImage/msx_icons_php_icon.svg',
      'assets/msxImage/msx_icons_spot_funds_history_arrow.svg',
      'assets/msxImage/msx_icons_stop_pl_type_select.svg',
      'assets/msxImage/msx_identity_success_ico.png',
      'assets/msxImage/msx_launchpad_add.svg',
      'assets/msxImage/msx_security_fa_mobile_logo.svg',
      'assets/msxImage/msx_spot_spotr_trade_menu_icon.svg',
      'assets/msxImage/msx_spot_unchecked_img.svg',
      'assets/msxImage/msx_wallets_wallet_account_futures.svg',
      'assets/msxImage/msx_wallets_wallet_account_futures_dark.svg',
      'assets/msxImage/msx_wallets_wallet_account_spot.svg',
      'assets/msxImage/msx_wallets_wallet_account_spot_dark.svg',
      'assets/msxImage/msx_futures_open_bg_dark.svg',
      'assets/msxImage/msx_home_deposit_bottom_icon_dark.png',
      'assets/msxImage/msx_logo_and_appname_dark.png',
      'assets/msxImage/msx_wallets_wallet_account_earn_dark.svg',
      'assets/msxImage/msx_wallets_wallet_account_onchain_dark.svg',
      'assets/msxImage/msx_finance_jc_rule_dark.svg',
      'assets/msxImage/msx_home_babble_arrow.svg',
      'assets/msxImage/msx_icons_common_arrow_up.svg',
      'assets/msxImage/msx_icons_tips_dark.svg',
      'assets/msxImage/msx_launchpad_close_status.svg',
      'assets/msxImage/msx_launchpad_mining_status.svg',
      'assets/msxImage/msx_launchpad_pending_status.svg',
      'assets/msxImage/msx_launchpad_preheating_status.svg',
      'assets/msxImage/msx_launchpad_subscribing_status.svg',
      'assets/msxImage/msx_login_user.svg',
      'assets/msxImage/msx_spot_buying_coins_icon_dark.svg',
      'assets/msxImage/msx_spot_copy_icon.webp',
      'assets/msxImage/msx_user_arrow_right_dark.svg',
      'assets/msxImage/msx_wallets_one_click_icon.svg',
      'assets/msxImage/msx_wallets_save_address_uncheck_dark.svg',
      'assets/msxImage/msx_wallets_wallet_account_earn.svg',
      'assets/msxImage/msx_wallets_wallet_convert_dark.svg',
      'assets/msxImage/msx_wallets_wallet_order.svg',
      'assets/msxImage/msx_wallets_wallet_order_dark.svg',
      'assets/msxImage/msx_welfare_tab_bubble_available_trial.png',
      'assets/msxImage/msx_welfare_tab_bubble_zero_fee.png',
      'assets/msxImage/msx_finance_arrow_down.svg',
      'assets/msxImage/msx_futures_jc_share_new2_bg1.svg',
      'assets/msxImage/msx_futures_share_poster_bg_2.webp',
      'assets/msxImage/msx_home_deposit_award.svg',
      'assets/msxImage/msx_home_deposit_award_dark.svg',
      'assets/msxImage/msx_home_deposit_bottom_icon.png',
      'assets/msxImage/msx_home_non_login_icon.png',
      'assets/msxImage/msx_icons_checked_trade_long.png',
      'assets/msxImage/msx_icons_checked_trade_short.png',
      'assets/msxImage/msx_icons_switch_icon.svg',
      'assets/msxImage/msx_icons_trade_transfer.png',
      'assets/msxImage/msx_icons_unchecked_trade_long.png',
      'assets/msxImage/msx_icons_unchecked_trade_short.png',
      'assets/msxImage/msx_login_register_back_icon.svg',
      'assets/msxImage/msx_login_register_back_icon_dark.svg',
      'assets/msxImage/msx_quota_widget_tip_ico.svg',
      'assets/msxImage/msx_spot_alert_icon.png',
      'assets/msxImage/msx_user_vip_level_0.png',
      'assets/msxImage/msx_user_vip_level_1.png',
      'assets/msxImage/msx_user_vip_level_2.png',
      'assets/msxImage/msx_user_vip_level_3.png',
      'assets/msxImage/msx_user_vip_level_4.png',
      'assets/msxImage/msx_user_vip_level_5.png',
      'assets/msxImage/msx_user_vip_level_6.png',
      'assets/msxImage/msx_user_vip_level_7.png',
    ];
    for (final path in retired) {
      expect(bundled, isNot(contains(path)), reason: path);
    }

    MSXAssetCache.setMockAssets(bundled);
    addTearDown(MSXAssetCache.reset);
    const retained = <String>[
      'assets/msxImage/msx_futures_open_bg.svg',
      'assets/msxImage/msx_logo_and_appname.png',
      'assets/msxImage/msx_wallets_wallet_account_onchain.svg',
      'assets/msxImage/msx_card_jc_recharge.svg',
      'assets/msxImage/msx_finance_back_to_top.svg',
      'assets/msxImage/msx_finance_buy_success.svg',
      'assets/msxImage/msx_finance_info.svg',
      'assets/msxImage/msx_finance_jc_rule.svg',
      'assets/msxImage/msx_finance_new_record.svg',
      'assets/msxImage/msx_icons_tips.svg',
      'assets/msxImage/msx_pay_transfer.svg',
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
