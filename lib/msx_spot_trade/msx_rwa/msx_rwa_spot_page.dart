import 'package:dartx/dartx.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_spot_trade_page.dart';
import 'msx_spot_product.dart';

/// 复用现货布局与交易接口，以产品标识选择 RWA 交易对及行情范围。
class RwaSpotPage extends MSXSpotTradePage {
  const RwaSpotPage({
    super.key,
    required ValueChanged<Pair<MSXBizType, int>> openSpotDrawer,
    required MSXSymbolChangeController symbolChangeController,
  }) : super(
          product: MSXSpotProduct.rwa,
          bizType: MSXBizType.spot,
          tabIndex: 0,
          openSpotDrawer: openSpotDrawer,
          symbolChangeController: symbolChangeController,
        );
}
