import 'package:msx/msx_widgets/msx_page_spacing.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:lifecycle/lifecycle.dart';

import '../../../msx_apis/msx_config/msx_currency_config_repository.dart';
import '../../../msx_spot_trade/msx_main_trade_page.dart';

class MSXMainTradePage extends StatefulWidget {
  const MSXMainTradePage({
    super.key,
    required this.openSpotDrawer,
    required this.openFuturesDrawer,
    required this.symbolChangeController,
    this.futureBanned = false,
    this.ip = '',
  });

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;
  final ValueChanged<MSXKlineMarketType> openFuturesDrawer;
  final MSXSymbolChangeController symbolChangeController;
  final bool futureBanned;
  final String ip;

  @override
  State<MSXMainTradePage> createState() => MSXMainTradePageState();
}

class MSXMainTradePageState extends State<MSXMainTradePage> {
  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
      index: 2,
      wantKeepAlive: true,
      onLifecycleEvent: (event) {
        if (event == LifecycleEvent.invisible) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
        if (event == LifecycleEvent.visible) {
          try {
            MSXCurrencyConfigRepository().updateCurrencyConfig();
          } catch (e) {
            logger.w('Trade currency config refresh failed: ${e.runtimeType}');
          }
        }
      },
      child: MSXMainTradeLayout(
        child: MSXMainSpotTradePage(
          openSpotDrawer: widget.openSpotDrawer,
          openFuturesDrawer: widget.openFuturesDrawer,
          symbolChangeController: widget.symbolChangeController,
          futureBanned: widget.futureBanned,
          ip: widget.ip,
        ),
      ),
    );
  }
}

/// 主交易内容统一避让侧边系统区域；背景铺满，顶部和底部仍由原布局负责。
/// 单独约束交易子树，避免影响外层全宽 TabBar、调试工具及活动资源位。
class MSXMainTradeLayout extends StatelessWidget {
  const MSXMainTradeLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MSXPageSafeArea(top: false, bottom: false, child: child);
  }
}
