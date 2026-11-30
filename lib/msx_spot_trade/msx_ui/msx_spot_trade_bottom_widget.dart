import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

///现货交易底部当前委托，资产
class MSXSpotTradeBottomWidget extends StatefulWidget {
  const MSXSpotTradeBottomWidget(
      {super.key,
      required this.bizType,
      this.product = MSXSpotProduct.spot,
      required this.tabController,
      this.orderingList,
      this.profitTrackList,
      required this.hideOtherSymbol,
      this.currentSymbol});

  final TabController tabController;

  /// 该组件是现货还是杠杆：SPOT:现货，LEVER:杠杆
  final MSXBizType bizType;
  final MSXSpotProduct product;

  /// 带单员申请状态

  //当前委托列表
  final List<MSXSpotOrderInfo>? orderingList;

  //止盈止损，跟踪委托的列表
  final List<MSXSpotOrderInfo>? profitTrackList;

  /// 我的跟/带单列表

  //是否隐藏其他交易对
  final bool hideOtherSymbol;

  final String? currentSymbol;

  @override
  State<StatefulWidget> createState() {
    return MSXSpotTradeBottomWidgetState();
  }
}

class MSXSpotTradeBottomWidgetState
    extends State<MSXSpotTradeBottomWidget> {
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

    final double labelPaddingSize = MSXAppInfoManager().languageIsEn() ? 8 : 10;
    final double paddingSize = 16 - labelPaddingSize;
    List<Tab> tabs = [
      _buildTradeTab(context.l10n().current_ordering, count: length),
      _buildTradeTab(context.l10n().property), // 资产
    ];

    return Container(
      width: double.infinity,
      height: 40,
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border(
              bottom: BorderSide(
                  color: context.cvColors().borderSubtle, width: 0.5))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
              child: TabBar(
                  dividerHeight: 0,
                  tabAlignment: TabAlignment.start,
                  controller: widget.tabController,
                  isScrollable: true,
                  indicatorWeight: 3,
                  indicator: MSXJCCustomIndicator(
                    radius: 1,
                    color: context.cvColors().textFirst,
                  ),
                  padding: EdgeInsets.fromLTRB(paddingSize, 0, paddingSize, 0),
                  labelPadding:
                      EdgeInsets.fromLTRB(labelPaddingSize, 0, labelPaddingSize, 0),
                  labelStyle: context.cvColors().textFirst.s14W500,
                  labelColor: context.cvColors().textFirst,
                  unselectedLabelColor: context.cvColors().textThird,
                  unselectedLabelStyle: context.cvColors().textThird.s14W500,
                  tabs: tabs)),
          InkWell(
              onTap: () {
                //跳转到全部订单页面
                if (MSXUserInfoManager().isLogin()) {
                  context.push(MSXRouterManifest.spotAllOrdersPage(
                      bizType: widget.bizType, product: widget.product));
                } else {
                  pushToLogin();
                }
              },
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 9),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxSpotOrder, noDark: true),
                    width: 20,
                    height: 20,
                    colorFilter:
                        ColorFilter.mode(context.cvColors().textThird, BlendMode.srcIn),
                  )))
        ],
      ),
    );
  }

  /// 统一 Tab 文案行高并贴底对齐（3px 指示条上沿上方留出 6px 间距），标题与数量括号间距固定为 2。
  Tab _buildTradeTab(String title, {int? count}) {
    const tabStrut = StrutStyle(
      fontSize: 14,
      height: 20 / 14,
      forceStrutHeight: true,
    );
    return Tab(
      height: 37,
      child: Align(
        alignment: Alignment.bottomCenter,
        widthFactor: 1.0,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: count != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      title,
                      softWrap: false,
                      strutStyle: tabStrut,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '($count)',
                      softWrap: false,
                      strutStyle: tabStrut,
                    ),
                  ],
                )
              : Text(
                  title,
                  softWrap: false,
                  strutStyle: tabStrut,
                ),
        ),
      ),
    );
  }
}
