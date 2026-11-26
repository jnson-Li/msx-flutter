import 'package:flutter/material.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_halt_controller.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_halt_banner_text.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_notice_banner.dart';

/// K 线详情页顶部的公司行动提醒横幅区。
///
/// 监听 [controller] 的状态，只重建这一块，不影响整页。
/// 停牌展示「公司行动停牌中」；未停牌但有拆股、合股预告时展示预告文案，其余情况不占位。
/// 底部交易按钮是否置灰以行情 `ss` 为准，与这里无关。
class MSXKlineCorporateActionBanner extends StatelessWidget {
  const MSXKlineCorporateActionBanner({
    super.key,
    required this.controller,
    required this.symbol,
    this.companyName,
    this.symbolCode,
    this.includeDividend = true,
  });

  /// 是否展示现金派息预告；RWA 合约传 false，只展示停牌和拆合股预告
  final bool includeDividend;

  final MSXCorporateActionHaltController controller;

  /// 当前 K 线的交易对名，例如 `aapl_usdt`
  final String symbol;

  /// 公司名（按当前语言），预告文案使用；未加载好时可为空
  final String? companyName;

  /// RWA 代码，例如 `AAPL`，预告文案使用
  final String? symbolCode;

  static const bannerKey = ValueKey('kline_corporate_action_banner');

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final text = msxCorporateActionHaltBannerText(
          context,
          controller.statusOf(symbol),
          companyName: companyName,
          symbolCode: symbolCode,
          includeDividend: includeDividend,
        );
        if (text == null) return const SizedBox.shrink();
        return MSXCorporateActionNoticeBanner.text(key: bannerKey, text: text);
      },
    );
  }
}
