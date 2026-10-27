import 'package:flutter/material.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_home_futures/msx_futures_page_list.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';

/// RWA 合约独立入口：直接承载共享交易视图，不经过普通合约的 Tab 容器和事件监听。
/// 交易视图使用独立市场及稳定 key，初始化、账户状态和请求归属 RWA。
class MSXRwaFuturesPage extends StatelessWidget {
  const MSXRwaFuturesPage({
    super.key,
    required this.symbolChangeController,
    required this.openFuturesDrawer,
  });

  final MSXSymbolChangeController symbolChangeController;
  final ValueChanged<MSXKlineMarketType> openFuturesDrawer;

  @override
  Widget build(BuildContext context) {
    // 共用盘口、K线、下单及持仓组件；RWA 的生命周期由当前页面树管理。
    return PageViewLifecycleWrapper(
      child: MSXJCHomeFuturesPageList(
        key: const ValueKey('rwa_futures_trade_view'),
        coinType: MSXKlineMarketType.rwaFutures,
        symbolChangeController: symbolChangeController,
        openFuturesDrawer: (_) =>
            openFuturesDrawer(MSXKlineMarketType.rwaFutures),
      ),
    );
  }
}
