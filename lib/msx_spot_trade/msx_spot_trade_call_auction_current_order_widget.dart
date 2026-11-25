import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_call_auction_current_order_item.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

///现货交易页面中的当前委托页面
class MSXSpotTradeCallAuctionCurrentOrdering extends StatefulWidget {
  const MSXSpotTradeCallAuctionCurrentOrdering({
    super.key,
    this.listData,
    this.currentSymbolConfig,
    required this.undoCallback,
  });

  final List<MSXSpotOrderInfo>? listData;

  //点击撤单的回调
  final ValueChanged<Pair<MSXSpotDoOrderModel, String?>> undoCallback;

  //当前市场配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  @override
  State<StatefulWidget> createState() {
    return MSXSpotTradeCallAuctionCurrentOrderingState();
  }
}

class MSXSpotTradeCallAuctionCurrentOrderingState
    extends State<MSXSpotTradeCallAuctionCurrentOrdering> {
  List<MSXSpotOrderInfo> listDiaPlay = [];

  final MSXSpotDoOrderModel _tabType = MSXSpotDoOrderModel.limit;

  @override
  void initState() {
    super.initState();
    calculateTypeListCount();
  }

  @override
  void dispose() {
    super.dispose();
    // listDiaPlay.clear();
  }

  @override
  void didUpdateWidget(MSXSpotTradeCallAuctionCurrentOrdering oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 当父组件传入的数据发生变化时，重新计算列表
    if (widget.listData != oldWidget.listData) {
      calculateTypeListCount();
    }
  }

  void calculateTypeListCount() {
    var list = widget.listData;
    if (mounted) {
      setState(() {
        listDiaPlay = list ?? [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(_itemBuilder,
          childCount: listDiaPlay.isEmpty ? 1 : listDiaPlay.length,
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (listDiaPlay.isEmpty) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().spot_no_entrust,
        top: 40,
        bottom: 40,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      );
    }

    MSXSpotOrderInfo? bean = listDiaPlay[index];
    return Padding(
      padding: EdgeInsets.only(
          bottom: index == (listDiaPlay.length - 1) ? MSXUIConstants.px_20 : 0),
      child: MSXCallAuctionCurrentOrderItem(
        spotOrderInfo: bean,
        cancelTap: (value) {
          // 撤单
          widget.undoCallback(Pair(_tabType, value));
        },
      ),
    );
  }
}
