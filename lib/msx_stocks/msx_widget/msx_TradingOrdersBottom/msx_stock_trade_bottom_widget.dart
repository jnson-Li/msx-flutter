import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

///股票交易底部当前委托、资产、历史，tabbar
class MSXStockTradeBottomWidget extends StatefulWidget {
  const MSXStockTradeBottomWidget(
      {super.key,
      required this.bizType,
      required this.tabController,
      this.orderingList,
      this.profitTrackList,
      required this.hideOtherSymbol,
      this.currentSymbol});

  final TabController tabController;

  /// 该组件是现货还是杠杆：SPOT:现货，LEVER:杠杆，
  final MSXBizType bizType;

  //当前委托列表
  final List<MSXSpotOrderInfo>? orderingList;

  //止盈止损，跟踪委托的列表
  final List<MSXSpotOrderInfo>? profitTrackList;

  //是否隐藏其他交易对
  final bool hideOtherSymbol;

  final String? currentSymbol;

  @override
  State<StatefulWidget> createState() {
    return MSXStockTradeBottomWidgetState();
  }
}

class MSXStockTradeBottomWidgetState
    extends State<MSXStockTradeBottomWidget> {
  @override
  Widget build(BuildContext context) {
    int length = 0;
    if (widget.orderingList?.isNotEmpty == true) {
      if (widget.hideOtherSymbol) {
        widget.orderingList
            ?.where((element) => element.symbol == widget.currentSymbol)
            .length
            .let((self) => length = self);
      } else {
        widget.orderingList?.length.let((self) => length = self);
      }
    }
    if (widget.profitTrackList?.isNotEmpty == true) {
      if (widget.hideOtherSymbol) {
        widget.profitTrackList
            ?.where((element) => element.symbol == widget.currentSymbol)
            .length
            .let((self) => length = length + self);
      } else {
        widget.profitTrackList?.length.let((self) => length = length + self);
      }
    }

    List<Tab> tabs = [
      Tab(  // 委托
        text: '${context.l10n().current_ordering}($length)',
        height: 40,
      ),
      Tab(
        text: context.l10n().property, //资产
        height: 40,
      )
    ];
    return Container(
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border(
              bottom: BorderSide(
                  color: context.cvColors().borderGutter, width: 1))),
      child: Row(
        children: [
          Expanded(
              child: TabBar(
                  dividerHeight: 0,
                  tabAlignment: TabAlignment.start,
                  controller: widget.tabController,
                  isScrollable: true,
                  // indicatorWeight: 2,
                  indicator: const MSXJCCustomIndicator(radius: 1),
                  padding: const EdgeInsets.only(left: 16),
                  labelPadding: const EdgeInsets.fromLTRB(0, 0, 16, 0),
                  labelStyle: context.cvColors().textFirst.s14W500,
                  labelColor: context.cvColors().textFirst,
                  unselectedLabelColor: context.cvColors().textThird,
                  unselectedLabelStyle: context.cvColors().textThird.s14W500,
                  tabs: tabs)),
          InkWell(
              onTap: () {
                //跳转到全部订单页面
                if (MSXUserInfoManager().isLogin()) {
                  context.push(MSXRouterManifest.stockAllOrdersPage());
                } else {
                  pushToLogin();
                }
                //todo 暂时去掉部分埋点
                // FirebaseAnalyticsUtil.logEvent(
                //     FireBaseEnum.APP_Trade_History_click);
              },
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxSpotOrder,
                        noDark: true),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  )))
        ],
      ),
    );
  }
}
