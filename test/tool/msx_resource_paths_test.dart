import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_address_book_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('迁移后的资源进入 Flutter 资产清单并可加载，旧路径不再打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    // Card 模块前缀已经包含 card，不再打包重复的 jc_card 中间路径。
    expect(bundled.where((path) => path.contains('/msx_card_jc_card_')), isEmpty);
    // 逐一验证迁移资源的打包入口，避免仅修改生成常量而遗漏真实文件。
    const paths = <String, String>{
      'assets/msxImage/msx_jupay_jc_discover_movie.svg':
          'assets/msxImage/msx_pay_jc_discover_movie.svg',
      'assets/msxImage/msx_jupay_jc_discover_cake.svg':
          'assets/msxImage/msx_pay_jc_discover_cake.svg',
      'assets/msxImage/msx_jucard_jc_jucard_menu_more.svg':
          'assets/msxImage/msx_card_menu_more.svg',
      'assets/msxImage/msx_jupay_ju_pay_card_del.svg':
          'assets/msxImage/msx_pay_card_del.svg',
      'assets/msxImage/msx_jucard_trade_hint_icon.svg':
          'assets/msxImage/msx_card_trade_hint_icon.svg',
      'assets/msxImage/msx_spot_ju_normal_account_icon.svg':
          'assets/msxImage/msx_spot_normal_account_icon.svg',
      'assets/msxImage/msx_jupay_right_arrow_16x16_with_padding_min.svg':
          'assets/msxImage/msx_pay_right_arrow_16x16_with_padding_min.svg',
      'assets/msxImage/msx_jupay_right_arrow_16x16_with_padding.svg':
          'assets/msxImage/msx_pay_right_arrow_16x16_with_padding.svg',
      'assets/msxImage/msx_jupay_c2c_sell.svg':
          'assets/msxImage/msx_pay_c2c_sell.svg',
      'assets/msxImage/msx_jucard_jc_jucard_recharge_fee_icon_dark.svg':
          'assets/msxImage/msx_card_recharge_fee_icon_dark.svg',
      'assets/msxImage/msx_jupay_ic_remittance_bank.png':
          'assets/msxImage/msx_pay_ic_remittance_bank.png',
      'assets/msxImage/msx_jupay_bank_card_edit.svg':
          'assets/msxImage/msx_pay_bank_card_edit.svg',
      'assets/msxImage/msx_jucard_jc_record_transfer_icon.svg':
          'assets/msxImage/msx_card_jc_record_transfer_icon.svg',
      'assets/msxImage/msx_jucard_landing_advantage_one.svg':
          'assets/msxImage/msx_card_landing_advantage_one.svg',
      'assets/msxImage/msx_jupay_right_arrow_20x20_with_padding.svg':
          'assets/msxImage/msx_pay_right_arrow_20x20_with_padding.svg',
      'assets/msxImage/msx_jucard_ic_jucard_appling.svg':
          'assets/msxImage/msx_card_applying.svg',
      'assets/msxImage/msx_jucard_jc_update_phone.svg':
          'assets/msxImage/msx_card_jc_update_phone.svg',
      'assets/msxImage/msx_jucard_jc_jucard_qa_unexpand.svg':
          'assets/msxImage/msx_card_qa_unexpand.svg',
      'assets/msxImage/msx_jucard_jc_update_phone_dark.svg':
          'assets/msxImage/msx_card_jc_update_phone_dark.svg',
      'assets/msxImage/msx_jupay_fiat_deposit_dark.svg':
          'assets/msxImage/msx_pay_fiat_deposit_dark.svg',
      'assets/msxImage/msx_jupay_order_record.svg':
          'assets/msxImage/msx_pay_order_record.svg',
      'assets/msxImage/msx_jupay_fiat_deposit.svg':
          'assets/msxImage/msx_pay_fiat_deposit.svg',
      'assets/msxImage/msx_jupay_home_discover.svg':
          'assets/msxImage/msx_pay_home_discover.svg',
      'assets/msxImage/msx_jucard_jc_entity_card_menu_dark.svg':
          'assets/msxImage/msx_card_jc_entity_card_menu_dark.svg',
      'assets/msxImage/msx_spot_ju_wallet_select.svg':
          'assets/msxImage/msx_spot_wallet_select.svg',
      'assets/msxImage/msx_jucard_jc_question_circle.svg':
          'assets/msxImage/msx_card_jc_question_circle.svg',
      'assets/msxImage/msx_jucard_landing_binding.png':
          'assets/msxImage/msx_card_landing_binding.png',
      'assets/msxImage/msx_jupay_red_packet_dark.svg':
          'assets/msxImage/msx_pay_red_packet_dark.svg',
      'assets/msxImage/msx_jupay_software_del.svg':
          'assets/msxImage/msx_pay_software_del.svg',
      'assets/msxImage/msx_jupay_ju_pay_arrow_next.svg':
          'assets/msxImage/msx_pay_arrow_next.svg',
      'assets/msxImage/msx_jupay_fast_sell_dark.svg':
          'assets/msxImage/msx_pay_fast_sell_dark.svg',
      'assets/msxImage/msx_jupay_recevie.svg':
          'assets/msxImage/msx_pay_recevie.svg',
      'assets/msxImage/msx_jucard_landing_consume.png':
          'assets/msxImage/msx_card_landing_consume.png',
      'assets/msxImage/msx_jucard_landing_future_assure.png':
          'assets/msxImage/msx_card_landing_future_assure.png',
      'assets/msxImage/msx_jupay_usercenter_order_record_dark.svg':
          'assets/msxImage/msx_pay_usercenter_order_record_dark.svg',
      'assets/msxImage/msx_jupay_processs.svg':
          'assets/msxImage/msx_pay_processs.svg',
      'assets/msxImage/msx_jucard_jc_landing_linear_gradient_bg.png':
          'assets/msxImage/msx_card_jc_landing_linear_gradient_bg.png',
      'assets/msxImage/msx_jupay_transfer_dark.svg':
          'assets/msxImage/msx_pay_transfer_dark.svg',
      'assets/msxImage/msx_jupay_financial_dark.svg':
          'assets/msxImage/msx_pay_financial_dark.svg',
      'assets/msxImage/msx_jupay_order_record_dark.svg':
          'assets/msxImage/msx_pay_order_record_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_pre_fee_icon_dark.svg':
          'assets/msxImage/msx_card_pre_fee_icon_dark.svg',
      'assets/msxImage/msx_jupay_c2c.svg': 'assets/msxImage/msx_pay_c2c.svg',
      'assets/msxImage/msx_jupay_scan.svg': 'assets/msxImage/msx_pay_scan.svg',
      'assets/msxImage/msx_jucard_jc_unselect_icon.svg':
          'assets/msxImage/msx_card_jc_unselect_icon.svg',
      'assets/msxImage/msx_jupay_payment_qr.svg':
          'assets/msxImage/msx_pay_payment_qr.svg',
      'assets/msxImage/msx_spot_ju_wallet_info.svg':
          'assets/msxImage/msx_spot_wallet_info.svg',
      'assets/msxImage/msx_jupay_copy.svg': 'assets/msxImage/msx_pay_copy.svg',
      'assets/msxImage/msx_jupay_deposit.svg':
          'assets/msxImage/msx_pay_deposit.svg',
      'assets/msxImage/msx_jupay_home_navigation_setting_dark.svg':
          'assets/msxImage/msx_pay_home_navigation_setting_dark.svg',
      'assets/msxImage/msx_jupay_c2c_sell_dark.svg':
          'assets/msxImage/msx_pay_c2c_sell_dark.svg',
      'assets/msxImage/msx_jucard_jc_select_icon.svg':
          'assets/msxImage/msx_card_jc_select_icon.svg',
      'assets/msxImage/msx_jucard_jc_record_common_icon.svg':
          'assets/msxImage/msx_card_jc_record_common_icon.svg',
      'assets/msxImage/msx_jucard_jc_unselect_circle_icon.svg':
          'assets/msxImage/msx_card_jc_unselect_circle_icon.svg',
      'assets/msxImage/msx_jucard_jc_add_pic.svg':
          'assets/msxImage/msx_card_jc_add_pic.svg',
      'assets/msxImage/msx_jupay_category_dropdown.svg':
          'assets/msxImage/msx_pay_category_dropdown.svg',
      'assets/msxImage/msx_jupay_home_right_arrow.svg':
          'assets/msxImage/msx_pay_home_right_arrow.svg',
      'assets/msxImage/msx_jupay_fail.svg': 'assets/msxImage/msx_pay_fail.svg',
      'assets/msxImage/msx_jucard_landing_start_card.png':
          'assets/msxImage/msx_card_landing_start_card.png',
      'assets/msxImage/msx_jupay_currency_selected_circle.svg':
          'assets/msxImage/msx_pay_currency_selected_circle.svg',
      'assets/msxImage/msx_jucard_jc_record_financial_management_icon.svg':
          'assets/msxImage/msx_card_jc_record_financial_management_icon.svg',
      'assets/msxImage/msx_jupay_arrow_last.svg':
          'assets/msxImage/msx_pay_arrow_last.svg',
      'assets/msxImage/msx_jupay_right_arrow.svg':
          'assets/msxImage/msx_pay_right_arrow.svg',
      'assets/msxImage/msx_jupay_home_navigation_setting.svg':
          'assets/msxImage/msx_pay_home_navigation_setting.svg',
      'assets/msxImage/msx_jupay_c2c_buy_dark.svg':
          'assets/msxImage/msx_pay_c2c_buy_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_3ds.svg':
          'assets/msxImage/msx_card_3ds.svg',
      'assets/msxImage/msx_jucard_jc_record_refund_icon.svg':
          'assets/msxImage/msx_card_jc_record_refund_icon.svg',
      'assets/msxImage/msx_jucard_landing_future_one.png':
          'assets/msxImage/msx_card_landing_future_one.png',
      'assets/msxImage/msx_jupay_home_transfer.svg':
          'assets/msxImage/msx_pay_home_transfer.svg',
      'assets/msxImage/msx_jupay_jc_descover_crown.svg':
          'assets/msxImage/msx_pay_jc_descover_crown.svg',
      'assets/msxImage/msx_jucard_jc_record_remittance_icon.svg':
          'assets/msxImage/msx_card_jc_record_remittance_icon.svg',
      'assets/msxImage/msx_jucard_jc_right_arrow_icon.svg':
          'assets/msxImage/msx_card_jc_right_arrow_icon.svg',
      'assets/msxImage/msx_jupay_category_dropdown_dark.svg':
          'assets/msxImage/msx_pay_category_dropdown_dark.svg',
      'assets/msxImage/msx_jupay_slider_button_success.json':
          'assets/msxImage/msx_pay_slider_button_success.json',
      'assets/msxImage/msx_jupay_transfer.svg':
          'assets/msxImage/msx_pay_transfer.svg',
      'assets/msxImage/msx_jupay_ju_pay_card_del_dark.svg':
          'assets/msxImage/msx_pay_card_del_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_brand.svg':
          'assets/msxImage/msx_card_brand.svg',
      'assets/msxImage/msx_jupay_usercenter_order_record.svg':
          'assets/msxImage/msx_pay_usercenter_order_record.svg',
      'assets/msxImage/msx_jucard_jc_jucard_daily_quota_icon.svg':
          'assets/msxImage/msx_card_daily_quota_icon.svg',
      'assets/msxImage/msx_jucard_jc_apply_success.svg':
          'assets/msxImage/msx_card_jc_apply_success.svg',
      'assets/msxImage/msx_jupay_payment_order_drag.svg':
          'assets/msxImage/msx_pay_payment_order_drag.svg',
      'assets/msxImage/msx_jucard_jc_record_deposit_icon.svg':
          'assets/msxImage/msx_card_jc_record_deposit_icon.svg',
      'assets/msxImage/msx_jucard_jc_jucard_menu_more_dark.svg':
          'assets/msxImage/msx_card_menu_more_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_pre_fee_icon.svg':
          'assets/msxImage/msx_card_pre_fee_icon.svg',
      'assets/msxImage/msx_spot_ju_vault_account_empty.svg':
          'assets/msxImage/msx_spot_vault_account_empty.svg',
      'assets/msxImage/msx_jupay_savo_deposit_record.svg':
          'assets/msxImage/msx_pay_savo_deposit_record.svg',
      'assets/msxImage/msx_jucard_jc_jucard_info_dark.svg':
          'assets/msxImage/msx_card_info_dark.svg',
      'assets/msxImage/msx_jucard_jc_jucard_qa_expand.svg':
          'assets/msxImage/msx_card_qa_expand.svg',
      'assets/msxImage/msx_jupay_scan_dark.svg':
          'assets/msxImage/msx_pay_scan_dark.svg',
      'assets/msxImage/msx_jupay_bank_edit.svg':
          'assets/msxImage/msx_pay_bank_edit.svg',
      'assets/msxImage/msx_jucard_jc_jucard_daily_quota_icon_dark.svg':
          'assets/msxImage/msx_card_daily_quota_icon_dark.svg',
      'assets/msxImage/msx_jucard_jc_record_sell_icon.svg':
          'assets/msxImage/msx_card_jc_record_sell_icon.svg',
      'assets/msxImage/msx_jucard_landing_recharge.png':
          'assets/msxImage/msx_card_landing_recharge.png',
      'assets/msxImage/msx_jupay_usercenter_transfer.svg':
          'assets/msxImage/msx_pay_usercenter_transfer.svg',
      'assets/msxImage/msx_jupay_info.svg': 'assets/msxImage/msx_pay_info.svg',
      'assets/msxImage/msx_jupay_global_redemption.svg':
          'assets/msxImage/msx_pay_global_redemption.svg',
      'assets/msxImage/msx_spot_ju_vault_account_icon.svg':
          'assets/msxImage/msx_spot_vault_account_icon.svg',
      'assets/msxImage/msx_jupay_jc_discover_line.png':
          'assets/msxImage/msx_pay_jc_discover_line.png',
      'assets/msxImage/msx_jupay_more_info.svg':
          'assets/msxImage/msx_pay_more_info.svg',
      'assets/msxImage/msx_jupay_c2c_buy.svg':
          'assets/msxImage/msx_pay_c2c_buy.svg',
      'assets/msxImage/msx_jupay_recevie_dark.svg':
          'assets/msxImage/msx_pay_recevie_dark.svg',
      'assets/msxImage/msx_jupay_financial.svg':
          'assets/msxImage/msx_pay_financial.svg',
      'assets/msxImage/msx_jupay_dialog_waring.svg':
          'assets/msxImage/msx_pay_dialog_waring.svg',
      'assets/msxImage/msx_jucard_landing_future_two.png':
          'assets/msxImage/msx_card_landing_future_two.png',
      'assets/msxImage/msx_jupay_processs_dark.svg':
          'assets/msxImage/msx_pay_processs_dark.svg',
      'assets/msxImage/msx_jupay_global_redemption_dark.svg':
          'assets/msxImage/msx_pay_global_redemption_dark.svg',
      'assets/msxImage/msx_jucard_landing_future_visa.png':
          'assets/msxImage/msx_card_landing_future_visa.png',
      'assets/msxImage/msx_jucard_jc_recharge_dark.svg':
          'assets/msxImage/msx_card_jc_recharge_dark.svg',
      'assets/msxImage/msx_jupay_fast_sell.svg':
          'assets/msxImage/msx_pay_fast_sell.svg',
      'assets/msxImage/msx_jucard_landing_advantage_three.svg':
          'assets/msxImage/msx_card_landing_advantage_three.svg',
      'assets/msxImage/msx_jupay_payment_qr_dark.svg':
          'assets/msxImage/msx_pay_payment_qr_dark.svg',
      'assets/msxImage/msx_jupay_quick_buy.svg':
          'assets/msxImage/msx_pay_quick_buy.svg',
      'assets/msxImage/msx_jucard_jc_jucard_apply_failed.svg':
          'assets/msxImage/msx_card_apply_failed.svg',
      'assets/msxImage/msx_jupay_card_management_navigation_edit.svg':
          'assets/msxImage/msx_pay_card_management_navigation_edit.svg',
      'assets/msxImage/msx_jucard_jc_select_circle_icon.svg':
          'assets/msxImage/msx_card_jc_select_circle_icon.svg',
      'assets/msxImage/msx_jupay_fast_buy.svg':
          'assets/msxImage/msx_pay_fast_buy.svg',
      'assets/msxImage/msx_jupay_c2c_dark.svg':
          'assets/msxImage/msx_pay_c2c_dark.svg',
      'assets/msxImage/msx_jupay_home.svg': 'assets/msxImage/msx_pay_home.svg',
      'assets/msxImage/msx_jupay_deposit_dark.svg':
          'assets/msxImage/msx_pay_deposit_dark.svg',
      'assets/msxImage/msx_jupay_fast_buy_dark.svg':
          'assets/msxImage/msx_pay_fast_buy_dark.svg',
      'assets/msxImage/msx_jucard_jc_entity_card_menu.svg':
          'assets/msxImage/msx_card_jc_entity_card_menu.svg',
      'assets/msxImage/msx_jucard_landing_advantage_two.svg':
          'assets/msxImage/msx_card_landing_advantage_two.svg',
      'assets/msxImage/msx_jucard_jc_cancel_phone.svg':
          'assets/msxImage/msx_card_jc_cancel_phone.svg',
      'assets/msxImage/msx_jucard_landing_future_funds.png':
          'assets/msxImage/msx_card_landing_future_funds.png',
      'assets/msxImage/msx_jucard_jc_record_recharge_icon.svg':
          'assets/msxImage/msx_card_jc_record_recharge_icon.svg',
      'assets/msxImage/msx_jucard_jc_jucard_info.svg':
          'assets/msxImage/msx_card_info.svg',
      'assets/msxImage/msx_jucard_jc_jucard_recharge_fee_icon.svg':
          'assets/msxImage/msx_card_recharge_fee_icon.svg',
      'assets/msxImage/msx_jupay_info_dark.svg':
          'assets/msxImage/msx_pay_info_dark.svg',
      'assets/msxImage/msx_jupay_remittance_alipay.png':
          'assets/msxImage/msx_pay_remittance_alipay.png',
      'assets/msxImage/msx_jucard_jc_jucard_3ds_dark.svg':
          'assets/msxImage/msx_card_3ds_dark.svg',
      'assets/msxImage/msx_jucard_jc_recharge.svg':
          'assets/msxImage/msx_card_jc_recharge.svg',
      'assets/msxImage/msx_jucard_landing_future_four.png':
          'assets/msxImage/msx_card_landing_future_four.png',
      'assets/msxImage/msx_jupay_success.svg':
          'assets/msxImage/msx_pay_success.svg',
      'assets/msxImage/msx_jucard_jc_cancel_phone_dark.svg':
          'assets/msxImage/msx_card_jc_cancel_phone_dark.svg',
      'assets/msxImage/msx_jupay_home_card.svg':
          'assets/msxImage/msx_pay_home_card.svg',
      'assets/msxImage/msx_jucard_jc_record_receipt_icon.svg':
          'assets/msxImage/msx_card_jc_record_receipt_icon.svg',
      'assets/msxImage/msx_jupay_quick_buy_dark.svg':
          'assets/msxImage/msx_pay_quick_buy_dark.svg',
      'assets/msxImage/msx_jupay_card_management_navigation_edit_dark.svg':
          'assets/msxImage/msx_pay_card_management_navigation_edit_dark.svg',
      'assets/msxImage/msx_jupay_jc_discover_mic.svg':
          'assets/msxImage/msx_pay_jc_discover_mic.svg',
      'assets/msxImage/msx_jupay_usercenter_transfer_dark.svg':
          'assets/msxImage/msx_pay_usercenter_transfer_dark.svg',
      'assets/msxImage/msx_jupay_red_packet.svg':
          'assets/msxImage/msx_pay_red_packet.svg',
      'assets/msxImage/msx_jucard_landing_future_three.png':
          'assets/msxImage/msx_card_landing_future_three.png',
      'assets/msxImage/msx_jupay_slider_arrow.json':
          'assets/msxImage/msx_pay_slider_arrow.json',
      'assets/msxImage/msx_jupay_recharge.svg':
          'assets/msxImage/msx_pay_recharge.svg',
    };
    for (final entry in paths.entries) {
      expect(bundled, contains(entry.value), reason: entry.value);
      expect(bundled, isNot(contains(entry.key)), reason: entry.key);
      expect((await rootBundle.load(entry.value)).lengthInBytes, greaterThan(0),
          reason: entry.value);
    }
  });

  // 只精简审定的 42 个资源名：验证实际打包、旧路径移除及明暗主题配对。
  test('42 个重复词资源使用精简路径，旧路径不再打包', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    const renamed = <String, String>{
      'assets/images/icon/search_default_search.svg':
          'assets/images/icon/search_default.svg',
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
      'assets/msxImage/msx_home_home-menu-burger.svg':
          'assets/msxImage/msx_home_menu_burger.svg',
      'assets/msxImage/msx_icons_share_share_icon.svg':
          'assets/msxImage/msx_icons_share.svg',
      'assets/msxImage/msx_p2p_icon_p2p_icon_otc_advance_tag.svg':
          'assets/msxImage/msx_p2p_otc_advance_tag.svg',
      'assets/msxImage/msx_p2p_icon_p2p_merchant_application.svg':
          'assets/msxImage/msx_p2p_merchant_application.svg',
      'assets/msxImage/msx_p2p_icon_p2p_user_center.svg':
          'assets/msxImage/msx_p2p_user_center.svg',
      'assets/msxImage/msx_third_ic_third_pay_order_complete.svg':
          'assets/msxImage/msx_third_pay_order_complete.svg',
      'assets/msxImage/msx_third_ic_third_pay_order_fail.svg':
          'assets/msxImage/msx_third_pay_order_fail.svg',
      'assets/msxImage/msx_third_ic_third_pay_seach.svg':
          'assets/msxImage/msx_third_pay_seach.svg',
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
      'assets/msxImage/msx_web3_ic_web3_more.svg':
          'assets/msxImage/msx_web3_more.svg',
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
    expect(renamed, hasLength(42));
    for (final entry in renamed.entries) {
      expect(bundled, contains(entry.value), reason: entry.value);
      expect(bundled, isNot(contains(entry.key)), reason: entry.key);
      expect((await rootBundle.load(entry.value)).lengthInBytes, greaterThan(0),
          reason: entry.value);
      if (entry.value.endsWith('_dark.svg')) {
        expect(bundled, contains(entry.value.replaceFirst('_dark.svg', '.svg')));
      }
    }
  });

  // 地址簿会持久化 ChainInfo.icon；保留旧路径及其真实打包资源，避免升级后旧缓存图标失效。
  test('历史地址簿的 JU 链图标路径与资源保持兼容', () async {
    const legacyIcon = 'assets/msxImage/msx_web3_ic_ju.png';
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(manifest.listAssets(), contains(legacyIcon));
    expect((await rootBundle.load(legacyIcon)).lengthInBytes, greaterThan(0));

    for (final chain in [gMSXChainInfo, gMSXTestNetChainInfo]) {
      expect(chain.icon, legacyIcon);
      final book = MSXAddressBook(
        chainInfo: chain,
        name: 'fixture',
        address: 'fixture-address',
      );
      final cached =
          jsonDecode(jsonEncode(book.toJson())) as Map<String, dynamic>;
      final restored = MSXAddressBook.fromJson(cached);
      expect(restored.chainInfo.icon, legacyIcon);
      expect(restored.chainInfo.chain, chain.chain);
      expect(restored.chainInfo.symbol, chain.symbol);
    }
  });
}
