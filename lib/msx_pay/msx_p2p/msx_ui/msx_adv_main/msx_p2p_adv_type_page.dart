import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_commons/msx_p2p_keys.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_amount_screen_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_c2c_crypto_list_dialog.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_c2c_flitter_list_dialog.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_trade_type_screen_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_widget/msx_show_onboarding_guide_dialog.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_list_page.dart';

enum MSXScreenType {
  amount, //金额的筛选弹窗
  tradeType; //交易方式的筛选弹窗
}

class MSXAdvPageController extends ChangeNotifier {
  List<MSXP2pMarketConfigModel>? mPageList;
  bool? toRefresh;
  String? symbol;

  void changePageList({List<MSXP2pMarketConfigModel>? pageList}) {
    mPageList = pageList;
    notifyListeners();
    mPageList = null;
  }
}

class MSXRefreshPageController extends ChangeNotifier {
  bool? toRefresh;
  String? symbol;
  int? priceStatus;

  //刷新页面的通知
  void toRefreshPageData({String? mSymbol,int? mPriceStatus}) {
    toRefresh = true;
    symbol = mSymbol;
    priceStatus=mPriceStatus;
    notifyListeners();
    toRefresh = null;
    symbol = null;
  }
}

class MSXCloseScreenController extends ChangeNotifier {
  bool? isClose;

  void toCloseScreen({bool? mIsClose = true}) {
    isClose = mIsClose;
    notifyListeners();
    isClose = null;
  }
}

///购买，出售下面的Weight
class MSXP2pAdvTypePage extends StatefulWidget {
  const MSXP2pAdvTypePage(
      {super.key,
      required this.side,
      required this.advPageController,
      required this.closeScreenController,
      this.currentFait,
      required this.thirdPartyTap});

  final MSXP2pSide side; //0:购买，1:出售

  final MSXAdvPageController advPageController;
  final MSXCloseScreenController closeScreenController;

  final String? currentFait;

  final VoidCallback thirdPartyTap;

  @override
  State<MSXP2pAdvTypePage> createState() => MSX_P2pAdvTypePageState();
}

class MSX_P2pAdvTypePageState extends State<MSXP2pAdvTypePage>
    with TickerProviderStateMixin {
  TabController? _tabController;

  List<Widget> _pages = [];

  List<MSXP2pMarketConfigModel>? _pageList;

  final _refreshPageController = MSXRefreshPageController();

  bool _screenIsExpanded = false; //筛选弹窗是否展开

  MSXScreenType? _screenType;

  final _repository = MSXP2pRepository();

  List<MSXP2pTradeTypeModel>? _tradeTypeList;

  // 缓存
  // final _localDataStore = LocalDataStore();
  //赛选条件货币单位
  List<MSXP2pMarketConfigModel>? coinUnit;
  MSXP2pMarketConfigModel selectCoinUnit=MSXP2pMarketConfigModel();
  List<MSXC2cPriceStatus> priceStatus=[];
  MSXC2cPriceStatus selectPriceStatus=MSXC2cPriceStatus();
  @override
  void initState() {
    super.initState();
    if (widget.currentFait != null) {
      var faitPageList = MSXP2pMarketConfigRepository()
          .getAllMarketConfig()
          .filter((element) =>
              element.currency == widget.currentFait?.toLowerCase())
          .toList();
      _setPageData(mPageList: faitPageList);
    }
    widget.advPageController.addListener(() {
      if (widget.advPageController.mPageList != null) {
        _setPageData(mPageList: widget.advPageController.mPageList);
      }
    });
    widget.closeScreenController.addListener(() {
      if (widget.closeScreenController.isClose == true) {
        setScreenClose();
      }
    });

    ///获取本地是否展示过新手引导
    if (widget.side == MSXP2pSide.buy) {




      final value = MSXMMKVUtil.getBool(buyOnboardingGuide);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          bool result = value ?? false;
          if (result == false) {
            showOnboardingGuide(context, MSXP2pSide.buy);
          }
          MSXMMKVUtil.setBool(buyOnboardingGuide, true);
        }
      });


    } else {



      final value = MSXMMKVUtil.getBool(sellOnboardingGuide);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        bool result = value ?? false;
        if (result == false) {
          showOnboardingGuide(context, MSXP2pSide.sell);
        }
        MSXMMKVUtil.setBool(sellOnboardingGuide, true);
      });

    }
    // _initPriceStatus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initPriceStatus();
  }

  void _initPriceStatus(){
    //一期先删除C2cPriceStatus(id:4,name:context.l10n().c2c_attention_priority)
    priceStatus=[MSXC2cPriceStatus(id: 1,name:context.l10n().c2c_price_priority),MSXC2cPriceStatus(id:2,name:context.l10n().c2c_contract_note_priority),
      MSXC2cPriceStatus(id:3,name:context.l10n().c2c_completion_rate_priority)];
    selectPriceStatus=priceStatus.first;
  }

  void _setPageData({List<MSXP2pMarketConfigModel>? mPageList}) {
    if(mPageList!=null) {
      coinUnit = mPageList;
      coinUnit = setCrpytoBgColor(coinUnit!);
      selectCoinUnit = coinUnit!.first;
          _pageList = mPageList;
      _tabController = TabController(length: _pageList!.length, vsync: this);
      _tabController?.addListener(() {
        widget.closeScreenController.toCloseScreen();
      });
      // _pages = List.generate(_pageList!.length,
      //     (index) => _getBody(market: _pageList?[index].market));
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        _refreshPageController.toRefreshPageData(mSymbol: selectCoinUnit.market);
        _getTradeType();
      });
    }
  }
  List<MSXP2pMarketConfigModel> setCrpytoBgColor(List<MSXP2pMarketConfigModel> cryptos){


      for (int i = 0; i < cryptos.length; i++) {
        MSXP2pMarketConfigModel model = cryptos[i];
        model.colorCode = colorCodes[i % 5];
      }
      return cryptos;
  }

  void _getTradeType() {
    _repository
        .getPaymentListByFiat(
            allText: context.l10n().all, fiat: widget.currentFait)
        .then((value) {
      _tradeTypeList = value;
    });
  }

  @override
  void dispose() {
    super.dispose();
    _tabController?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LifecycleWrapper(
        onLifecycleEvent: _onLifecycleEvent,
        child: _getC2cTrades());
  }

  Widget _getC2cTrades(){
    if(coinUnit==null){
      return Container();
    }
    return Column(
      children: [
        _getFlitterHead(),
        MSXCommonDividerLine(),
        Expanded(child: _getBody(market: selectCoinUnit.market??''))
      ],
    );
  }

  Widget _getFlitterHead(){
    return SizedBox(
      height: 36,
      child: Center(
        child:  ListView(
          scrollDirection:Axis.horizontal,
          children: [
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                showMarketCrpyto(
                    context, selectCoinUnit, coinUnit!, true,(model) {
                  setState(() {
                    selectCoinUnit=model;
                    _refreshPageController.toRefreshPageData(mSymbol: selectCoinUnit.market);
                  });
                });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: MSXJCNetWorkImage(
                      MSXAppInfoManager().getCryptoIcon(selectCoinUnit.symbol ?? ''),
                      placeholderWidget: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                            color: context.cvColors().cryptoBg,
                            borderRadius: const BorderRadius.all(Radius.circular(12))),
                        child: Center(child: Text(selectCoinUnit.symbol?.substring(0, 1) ?? '',style:  context.font14().copyWith(),)),
                      ),
                    ),
                  ),
                  SizedBox(width: 4,),
                  Text(
                      selectCoinUnit.symbol?.toUpperCase() ?? '',
                      style: context.font12().copyWith(
                        // height: 1,
                          color: context
                              .cvColors()
                              .textSecond)),
                  const SizedBox(
                    width: 4,
                  ),
                  context.walletDropDownImage()
                ],
              ),
            ),
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                showP2pAmountWidget(
                    context: context,
                    currentFait: widget.currentFait,
                    amountValueChanged: (value) {
                      MSXP2pTemporaryVariables()
                          .setAmountScreenValue(value);
                      _refreshPageController.toRefreshPageData();
                      setScreenClose();
                    },
                    onRealHeightChange: (value) {},
                    p2pSide: widget.side);
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                      MSXP2pTemporaryVariables()
                          .amountScreenValue
                          .isNotNullOrEmpty
                          ? (MSXP2pTemporaryVariables()
                          .amountScreenValue ??
                          '')
                          : context.l10n().jc_money,
                      style: context.font12().copyWith(
                        // height: 1,
                          color: context
                              .cvColors()
                              .textSecond)),
                  const SizedBox(
                    width: 4,
                  ),
                  context.walletDropDownImage()
                ],
              ),
            ),
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                // 交易方式弹窗
                // setState(() {
                //   _screenIsExpanded = !_screenIsExpanded;
                //   _screenType = _screenIsExpanded
                //       ? MSXScreenType.tradeType
                //       : null;
                // });
                showP2PTradeTypeWidget(
                  context: context,
                  tradeTypeList: _tradeTypeList,
                  onTap: (value) {
                    MSXP2pTemporaryVariables()
                        .setP2pTradeTypeScreenValue(value);
                    _tradeTypeList?.forEach((element) {
                      element.select = element.id == value?.id;
                    });
                    _refreshPageController.toRefreshPageData();
                    setScreenClose();
                  },
                  onRealHeightChange: (value) {},
                );
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                      MSXP2pTemporaryVariables()
                          .p2pTradeTypeScreenValue
                          ?.id ==
                          null
                          ? context.l10n().trading
                          : MSXP2pTemporaryVariables()
                          .p2pTradeTypeScreenValue
                          ?.payName ??
                          '',
                      style: context.font12().copyWith(
                        // height: 1,
                          color: context
                              .cvColors()
                              .textSecond)),
                  const SizedBox(
                    width: 4,
                  ),
                 context.walletDropDownImage()
                ],
              ),
            ),
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                showPriceFilter(context,context.l10n().jc_type,selectPriceStatus, priceStatus, (model){
                  setState(() {
                    selectPriceStatus=model;
                    _refreshPageController.toRefreshPageData(mPriceStatus: selectPriceStatus.id);
                  });
                });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(selectPriceStatus.name??'',
                      style: context.font12().copyWith(
                        // height: 1,
                          color: context
                              .cvColors()
                              .textSecond)),
                  const SizedBox(
                    width: 4,
                  ),
                 context.walletDropDownImage()
                ],
              ),
            ),
          ],
        ).intoPadding(padding: EdgeInsets.only(top: 8)),
      ),
    );
  }

  Widget _getBody({String? market}) {
    return MSXP2pAdvListPage(
        market: market,
        side: widget.side,
        advPageController: widget.advPageController,
        refreshPageController: _refreshPageController,
        thirdPartyTap: widget.thirdPartyTap,
        ifEntrust: false,
        marginTop: 16,priceStatus: selectPriceStatus.id,);
  }


  void setInitAmountValue() {
    MSXP2pTemporaryVariables().amountScreenValue?.let((self) {
      // _controller.text = self;
    });
  }


  void setScreenClose() {
    setState(() {
      _screenIsExpanded = false;
    });
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        MSXEventsTrackUtil.track(eventC2CPageView, properties: {
          'trade_direction': widget.side == MSXP2pSide.buy ? '买入' : '卖出',
        });
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        MSXP2pTemporaryVariables().clearData();
        break;
    }
  }
}
