import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_adv_list_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_p2p_empty_data_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_type_page.dart';

class MSXP2pAdvListPage extends StatefulWidget {
  const MSXP2pAdvListPage(
      {super.key,
      this.market,
      required this.side,
      required this.advPageController,
      required this.refreshPageController,
      required this.thirdPartyTap,
      this.entrustUserId,
      required this.ifEntrust,
      this.marginTop = 20,
      this.priceStatus});

  final String? market;

  final MSXP2pSide side;

  final MSXAdvPageController advPageController;
  final MSXRefreshPageController refreshPageController;

  final VoidCallback thirdPartyTap;

  /// 商家中心需要的字段，商家ID
  final bool ifEntrust;
  final String? entrustUserId;
  final double marginTop;
  final int? priceStatus;

  @override
  MSXP2pAdvListPageState createState() => MSXP2pAdvListPageState();
}

class MSXP2pAdvListPageState extends State<MSXP2pAdvListPage>
    with SingleTickerProviderStateMixin {
  late RefreshController _refreshController;

  final _p2pRepository = MSXP2pRepository();

  final List<MSXAdvModel> _listData = [];

  int _pageNo = 1;

  MSXP2pMarketConfigModel? _p2pConfig;

  bool _canLoadMore = true;

  bool _isLoading = true;

  ///现货币种配置
  late List<MSXCurrencyConfig>? spotConfig = [];

  //筛选条件
  String? market;
  int? priceStatus;

  @override
  void initState() {
    super.initState();
    this.priceStatus = widget.priceStatus;
    this.market = widget.market;
    getConfig();
    if (widget.ifEntrust) {
      getCurrencyData();
    }
    _refreshController = RefreshController();
    _refreshData(isRefresh: true);
    widget.refreshPageController.addListener(() {
      if (widget.refreshPageController.toRefresh == true) {
        //priceStatus和symbol是null类型防止筛选条件被置空
        if (widget.refreshPageController.priceStatus != null) {
          this.priceStatus = widget.refreshPageController.priceStatus;
        }
        if (widget.refreshPageController.symbol != null) {
          this.market = widget.refreshPageController.symbol;
        }
        getConfig();
        _pageNo = 1;
        _refreshData(isRefresh: true);
      }
    });
  }

  void getConfig() {
    widget.market?.let((self) {
      _p2pConfig = MSXP2pMarketConfigRepository().getP2pMarketConfig(market: self);
    });
  }

  /// 设置币种logo和币种精度
  void getCurrencyData() async {
    MSXCurrencyConfigRepository().getCurrencyConfigFromApi().then((value) {
      setState(() {
        spotConfig = value;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return _getBody();
  }

  void _refreshData({required bool isRefresh}) {
    _p2pRepository
        .getAdvList(
            pageNo: _pageNo,
            isMyself: false,
            market: market,
            amount: MSXP2pTemporaryVariables().amountScreenValue,
            paymentConfigId:
                MSXP2pTemporaryVariables().p2pTradeTypeScreenValue?.id,
            types: widget.side == MSXP2pSide.buy ? 0 : 1,
            entrustUserId: widget.entrustUserId,
            priceStatus: priceStatus)
        .then((value) {
      if (isRefresh) {
        _listData.clear();
        _refreshController.refreshCompleted();
        _isLoading = false;
      } else {
        _refreshController.loadComplete();
      }
      _canLoadMore = (value?.length ?? 0) >= 10;

      value?.let((self) {
        setState(() {
          _listData.addAll(self);
        });
      });
    }).onError((error, stackTrace) {
      _pageNo--;
      if (isRefresh) {
        _refreshController.refreshFailed();
      } else {
        _refreshController.loadFailed();
      }
      if (mounted) {
        setState(() => _isLoading = false);
      }
    });
  }

  Widget _getBody() {
    return _isLoading
        ? const MSXSpotTraderListShimmerWidget()
        : _listData.isNotEmpty
            ? SmartRefresher(
                controller: _refreshController,
                enablePullUp: _canLoadMore,
                enablePullDown: true,
                onRefresh: () {
                  _pageNo = 1;
                  _refreshData(isRefresh: true);
                },
                onLoading: () {
                  _pageNo++;
                  _refreshData(isRefresh: false);
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: _listData.length,
                  itemBuilder: _itemBuilder,
                  separatorBuilder: (BuildContext context, int index) {
                    return MSXCommonDividerLine(
                      color: context.cvColors().divideSecondLine,
                    );
                  },
                ),
              )
            : MSXP2pEmptyDataWidget(
                coin: _p2pConfig?.symbol,
                thirdPartyTap: widget.thirdPartyTap,
                ifEntrust: widget.ifEntrust);
  }

  Widget _itemBuilder(BuildContext context, int index) {
    var model = _listData[index];
    return MSXAdvListWidget(
        model: model,
        showLevelIcon: widget.ifEntrust ? false : true,
        p2pConfig: _p2pConfig,
        ifEntrust: widget.ifEntrust,
        spotConfig: widget.ifEntrust ? spotConfig : null,
        marginTop: widget.marginTop,
        onItemTap: (value) {
          if (!MSXUserInfoManager().isLogin()) {
            pushToLogin();
            return;
          }
          if (!widget.ifEntrust) {
            //to商家主页page
            if (model.userId != null && model.userId!.isNotNullOrBlank) {
              MSXP2pRouters.startP2PBusinessCenter(context,
                  businessId: model.userId ?? "", market: widget.market ?? "");
            }
          }
        },
        side: widget.side);
  }
}
