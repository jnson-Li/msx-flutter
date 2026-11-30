import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_controller/msx_spot_on_chain_trade_controller.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/generated/jc_assets.dart';

///链上交易底部当前委托，资产
class MSXOnChainTradeBottomTabBarWidget extends StatefulWidget {
  const MSXOnChainTradeBottomTabBarWidget(
      {super.key,
      required this.tabController,
      this.currentOrderList,
      required this.hideOtherSymbol,
      this.onChainDetailModel});

  final TabController tabController;

  //当前委托列表
  final List<MSXOnChainOrderModel>? currentOrderList;

  //是否隐藏其他交易对
  final bool hideOtherSymbol;

  /// 币对详情
  final MSXOnChainTokenDetailModel? onChainDetailModel;

  @override
  State<StatefulWidget> createState() {
    return MSXOnChainTradeBottomTabBarWidgetState();
  }
}

class MSXOnChainTradeBottomTabBarWidgetState
    extends State<MSXOnChainTradeBottomTabBarWidget> {
  late MSXOnChainTradeController tradeController;

  @override
  void initState() {
    tradeController = Get.find();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    int length = 0;
    if (widget.currentOrderList?.isNotEmpty == true) {
      if (widget.hideOtherSymbol) {
        widget.currentOrderList
            ?.where((element) {
              return element.baseAddress ==
                      widget.onChainDetailModel?.contractAddress &&
                  element.baseSymbol == widget.onChainDetailModel?.symbol;
            })
            .length
            .let((self) => length = self);
      } else {
        widget.currentOrderList?.length.let((self) => length = self);
      }
    }

    final double labelPaddingSize = MSXAppInfoManager().languageIsEn() ? 8 : 10;
    final double paddingSize = 16 - labelPaddingSize;
    List<Tab> tabs = [
      _buildTradeTab(context.l10n().current_ordering, count: length),
      _buildTradeTab(context.l10n().on_chain_kline_user_asset_title), // 资产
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
                  MSXOnChainTracker.trackButtonClick(
                    'OnChain交易页历史订单按钮点击',
                    screenName: '交易页面',
                  );
                  context.push(
                    MSXRouterManifest.onChainHistoryOrderPage(
                      symbol: tradeController.symbol ?? '',
                      chain: tradeController.chain ?? '',
                      chainCoinSymbol:
                          tradeController.tokenDetail.value?.chainCoinSymbol ??
                              '',
                      address: tradeController.address ?? '',
                    ),
                  );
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
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcIn))))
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
