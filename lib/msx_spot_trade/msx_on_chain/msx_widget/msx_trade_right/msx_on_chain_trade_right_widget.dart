import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_trade_right/msx_on_chain_trade_right_list.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_trade_right/msx_on_chain_trade_right_title.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 链上易区域的右边最新成交区域组件
class MSXOnChianTradeRightWidget extends StatefulWidget {
  MSXOnChianTradeRightWidget({
    super.key,
    required this.height,
    required this.address,
    required this.chain,
    this.onChainDetailModel,
    this.refreshController,
  });

  /// 地址
  final String? address;

  /// 链
  final String? chain;

  /// 组件视图高度
  final double height;

  /// 币对详情
  final MSXOnChainTokenDetailModel? onChainDetailModel;

  /// 下拉刷新控制器
  final RefreshController? refreshController;

  @override
  State<StatefulWidget> createState() {
    return MSXOnChianTradeRightWidgetState();
  }
}

class MSXOnChianTradeRightWidgetState extends State<MSXOnChianTradeRightWidget> {
  final double _otherLayoutHeight = 36;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          MSXOnChainTradeRightTitle(
            quoteCurrency: 'USDT',
            baseCurrency: widget.onChainDetailModel?.symbol ?? '',
          ),
          Expanded(child: _buildLastTraderList())
        ],
      ),
    );
  }

  /// 最新成交
  Widget _buildLastTraderList() {
    return MSXOnChainTradeRightList(
      key: ValueKey(widget.address),
      height: widget.height - _otherLayoutHeight,
      address: widget.address ?? '',
      chain: widget.chain ?? '',
      refreshController: widget.refreshController,
    );
  }
}
