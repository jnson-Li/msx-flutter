import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_shared/msx_trade_panel/msx_trade_panel_market_controllers.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_on_chain_pres.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_on_chain_current_order_item.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

typedef SymbolChangeCallback = void Function({
  String? symbol,
  String? chain,
  String? address,
});

///Onchain交易页面中的当前委托页面
class MSXOnChainCurrentOrderWidget extends StatefulWidget {
  const MSXOnChainCurrentOrderWidget({
    super.key,
    this.currentOrderList,
    this.onChainDetailModel,
    required this.onHide,
    // required this.undoCallback,
    // required this.cancelAllCallback,
    required this.symbolCallback,
    required this.availableChangeController,
  });

  final MSXAvailableChangeController availableChangeController;

  /// 当前委托
  final List<MSXOnChainOrderModel>? currentOrderList;

  //隐藏其他交易对的点击回调
  final ValueChanged<bool> onHide;

  //点击撤单的回调
  // final ValueChanged<Pair<MSXSpotDoOrderModel, String?>> undoCallback;

  //撤销全部的回调
  // final ValueChanged<bool> cancelAllCallback;

  /// 币对详情
  final MSXOnChainTokenDetailModel? onChainDetailModel;

  /// 切换市场的点击回调
  final SymbolChangeCallback symbolCallback;

  @override
  State<StatefulWidget> createState() {
    return MSXOnChainCurrentOrderWidgetState();
  }
}

class MSXOnChainCurrentOrderWidgetState extends State<MSXOnChainCurrentOrderWidget> {
  //是否隐藏其他交易对
  bool hideOtherSymbolIn = false;

  int length = 2;
  int dataLength = 0;

  double textHeight = 16;

  List<MSXOnChainOrderModel>? listDiaPlay;

  @override
  void initState() {
    super.initState();

    MSXOnchainTradePrefs.getTradeSelectOrders().then((value) {
      setState(() {
        hideOtherSymbolIn = value;
      });
    });
  }

  void calculateTypeListCount() {
    var list = widget.currentOrderList;
    if (hideOtherSymbolIn) {
      list = widget.currentOrderList?.filter((element) {
        return element.baseSymbol == widget.onChainDetailModel?.symbol &&
            element.baseAddress == widget.onChainDetailModel?.contractAddress;
      }).toList();
    }
    listDiaPlay = list;
  }

  void doLength() {
    doLimitLength();
  }

  void doLimitLength() {
    length = widget.currentOrderList?.length ?? 0 + 2;
    var list = widget.currentOrderList;
    if (hideOtherSymbolIn) {
      list = widget.currentOrderList?.filter((element) {
        return element.baseSymbol == widget.onChainDetailModel?.symbol &&
            element.baseAddress == widget.onChainDetailModel?.contractAddress;
      }).toList();
    }
    listDiaPlay = list;
    if (list?.length != null) {
      list?.length.let((self) {
        if (self == 0) {
          length = self + length;
        } else {
          length = self + 1;
        }
        dataLength = self;
      });
    } else {
      dataLength = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    calculateTypeListCount();
    doLength();
    return SliverList(
      delegate: SliverChildBuilderDelegate(_itemBuilder,
          childCount: dataLength == 0 ? 2 : dataLength + 1),
    );
  }

  Widget _hideCancelLayout() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              child: MSXCheckboxView(
                value: hideOtherSymbolIn,
                title: context.l10n().spot_hidden_other_symbol,
                paddingTop: 0,
                iconColor: context.cvColors().textThird,
                textStyle:  context.cvColors().textFirst.s12W400,
                size: 12,
                onChanged: (value) {
                  setState(() {
                    hideOtherSymbolIn = !hideOtherSymbolIn;
                  });
                  widget.onHide.call(hideOtherSymbolIn);
                  MSXOnchainTradePrefs.setTradeSelectOrders(
                      select: hideOtherSymbolIn);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return Column(
        children: [
          // _sortView(),
          _hideCancelLayout(),
        ],
      );
    }

    if (dataLength == 0) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().spot_no_entrust,
        top: 40,
        bottom: 40,
        drawablePadding: 10,
      );
    }

    MSXOnChainOrderModel? bean = listDiaPlay?[index - 1];
    return Padding(
      padding:
          EdgeInsets.only(bottom: index == dataLength ? MSXUIConstants.px_20 : 0),
      child: MSXOnChainCurrentOrderItem(
        onChainOrderModel: bean,
        symbolTap: () {
          widget.symbolCallback(
            symbol: bean?.baseSymbol ?? '',
            chain: bean?.chain?.toLowerCase() ?? '',
            address: bean?.baseAddress ?? '',
          );
        },
      ),
    );
  }
}
