import 'package:flutter/material.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_halt_controller.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_notice_banner.dart';

/// K 线详情页顶部的公司行动提醒横幅区。
///
/// 监听 [controller] 的停牌状态，只重建这一块，不影响整页。
/// 停牌且服务端给了 `banner.text` 时展示横幅，其余情况不占位。
/// 底部交易按钮是否置灰以行情 `ss` 为准，与这里无关。
class MSXKlineCorporateActionBanner extends StatelessWidget {
  const MSXKlineCorporateActionBanner({
    super.key,
    required this.controller,
    required this.symbol,
  });

  final MSXCorporateActionHaltController controller;

  /// 当前 K 线的交易对名，例如 `aapl_usdt`
  final String symbol;

  static const bannerKey = ValueKey('kline_corporate_action_banner');

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final text = controller.bannerTextOf([symbol]);
        if (text == null) return const SizedBox.shrink();
        return MSXCorporateActionNoticeBanner.text(key: bannerKey, text: text);
      },
    );
  }
}
