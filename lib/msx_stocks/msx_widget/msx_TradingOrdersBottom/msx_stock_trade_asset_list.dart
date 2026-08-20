import 'package:auto_size_text/auto_size_text.dart';
import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_stocks/msx_data/msx_stock_trade_prefs.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_balance_model.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingOrdersBottom/msx_stock_trade_asset.dart';


///现货交易页面中的资产页面
class MSXStockTradeAssetList extends StatefulWidget {
  const MSXStockTradeAssetList(
      {super.key,
      this.stockBalanceList,
      this.currentSymbolConfig});

  ///资产列表
  final List<MSXStockAsset?>? stockBalanceList;

  ///当前市场和当前市场的配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  @override
  State<StatefulWidget> createState() {
    return MSXStockTradeAssetListState();
  }
}

class MSXStockTradeAssetListState extends State<MSXStockTradeAssetList>
    with AutomaticKeepAliveClientMixin {
  var balanceList = <MSXStockAsset?>[];

  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MSXStockTradeAssetList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stockBalanceList != null &&
        (widget.stockBalanceList?.length ?? 0) > 0) {
      balanceList.clear();
      setState(() {

        balanceList.addAll(dealListData(widget.stockBalanceList!));
      });
    } else {
      setState(() {
        balanceList = [];
      });
    }
  }

  // todo: zoe
  //处理列表数据：排序，筛选等
  List<MSXStockAsset?> dealListData(
      List<MSXStockAsset?> originList) {
    if (!MSXUserInfoManager().isLogin()) {
      return [];
    }
    originList.sortedByDescending(
            (element) => (element?.totalAmount?.toDouble() ?? 0));
    return originList;
  }

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        if (balanceList.isEmpty) {
          return MSXEmptyDataWidget(
            prompt: context.l10n().no_data,
            icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
            top: 40,
            bottom: 40,
            drawablePadding: 10,
          );
        }
        return _itemBuilder(context, balanceList[index]);
      },
          childCount: !MSXUserInfoManager().isLogin() || balanceList.isEmpty
              ? 1
              : balanceList.length),
    );
  }

  Widget? _itemBuilder(
      BuildContext context, MSXStockAsset? bean) {

    return MSXStockTradeAsset(
        bean: bean,
        currentSymbolConfig: widget.currentSymbolConfig);
  }

  @override
  bool get wantKeepAlive => true;
}
