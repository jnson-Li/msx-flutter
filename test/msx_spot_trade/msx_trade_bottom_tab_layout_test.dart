import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_controller/msx_spot_on_chain_trade_controller.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_on_chain_trade_bottom_tabbar_widget.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_trade_bottom_widget.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingOrdersBottom/msx_stock_trade_bottom_widget.dart';

import 'msx_trade_bottom_tab_test_helper.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  for (final product in [MSXSpotProduct.spot, MSXSpotProduct.rwa]) {
    testWidgets('现货/${product.name} 底部页签栏与合约交易页签栏样式和间距一致', (tester) async {
      final controller = TabController(length: 2, vsync: tester);
      addTearDown(controller.dispose);
      final l10n = await Lt.delegate.load(const Locale('zh', 'CN'));
      await verifyTradeBottomTabLayout(
        tester,
        barWidget: MSXSpotTradeBottomWidget(
          bizType: MSXBizType.spot,
          product: product,
          tabController: controller,
          orderingList: [MSXSpotOrderInfo(symbol: 'btc_usdt')],
          hideOtherSymbol: false,
          currentSymbol: 'btc_usdt',
        ),
        firstTitle: l10n.current_ordering,
        firstCount: 1,
        secondTitle: l10n.property,
      );
    });
  }

  testWidgets('美股底部页签栏与合约交易页签栏样式和间距一致', (tester) async {
    final controller = TabController(length: 2, vsync: tester);
    addTearDown(controller.dispose);
    final l10n = await Lt.delegate.load(const Locale('zh', 'CN'));
    await verifyTradeBottomTabLayout(
      tester,
      barWidget: MSXStockTradeBottomWidget(
        bizType: MSXBizType.stock,
        tabController: controller,
        orderingList: [
          MSXSpotOrderInfo(symbol: 'aapl_usdj'),
          MSXSpotOrderInfo(symbol: 'tsla_usdj'),
        ],
        hideOtherSymbol: false,
        currentSymbol: 'aapl_usdj',
      ),
      firstTitle: l10n.current_ordering,
      firstCount: 2,
      secondTitle: l10n.property,
    );
  });

  testWidgets('链上底部页签栏与合约交易页签栏样式和间距一致', (tester) async {
    Get.put<MSXOnChainTradeController>(_OfflineOnChainTradeController());
    addTearDown(() => Get.delete<MSXOnChainTradeController>(force: true));
    final controller = TabController(length: 2, vsync: tester);
    addTearDown(controller.dispose);
    final l10n = await Lt.delegate.load(const Locale('zh', 'CN'));
    await verifyTradeBottomTabLayout(
      tester,
      barWidget: MSXOnChainTradeBottomTabBarWidget(
        tabController: controller,
        currentOrderList: [MSXOnChainOrderModel()],
        hideOtherSymbol: false,
      ),
      firstTitle: l10n.current_ordering,
      firstCount: 1,
      secondTitle: l10n.on_chain_kline_user_asset_title,
    );
  });
}

class _OfflineOnChainTradeController extends MSXOnChainTradeController {
  // 隔离链上控制器初始化时的 SP 读取、网络轮询与 WS 订阅。
  @override
  // ignore: must_call_super
  Future<void> onInit() async {}
}
