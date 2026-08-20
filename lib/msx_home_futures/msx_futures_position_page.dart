import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_empty_guide.dart';

import 'package:msx/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_views/msx_position_title_view.dart';

///合约交易页面中的持仓页面
class MSXJCFuturesPositionPageWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesPositionPageWidget({
    super.key,
    required this.symbolChangeCallBack,
    required this.coinType,
    required this.closePositionCallback,
    required this.dealPosition,
  });

  // 币种
  final MSXKlineMarketType coinType;

  // 点击了列表的交易对
  final Function(String) symbolChangeCallBack;
  final Function(String?, String?) closePositionCallback;

  final Function dealPosition;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesPositionPageWidgetState();
  }
}

class MSXJCFuturesPositionPageWidgetState
    extends ConsumerState<MSXJCFuturesPositionPageWidget>
    with LifecycleAware, LifecycleMixin {
  // 币种
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 持仓列表
  List<MSXFuturesPositionModel> _listData = [];

  // 接口
  MSXFuturesRepository? _apiServer;

  // 构建列表
  int get _itemsCount {
    return _listData.isEmpty ? 2 : _listData.length + 1;
  }

  double _availableBalance = 0;

  late MSXFuturesSymbolModel _symbolM;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        MSXEventsTrackUtil.track(futuresPositionViewEvent, properties: {
          'symbol': _symbolM.symbol,
          'contract_type': widget.coinType.eventTrackType
        });
        break;

      default:
        break;
    }
  }

  @override
  void initState() {
    super.initState();
    _initData();
    _refreshData(title: "initState");
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 在调用 captureFromWidget 之前预加载第一张海报图片
    preloadShareBgImages();
  }

  Future<void> preloadShareBgImages() async {
    await precacheImage(
        const AssetImage(MsximageAsset.assetWebpMsxFuturesSharePosterBg1),
        context);
  }

  void _initData() {
    _apiServer = MSXFuturesRepository(type: _coinType);
  }

  // 刷新数据
  void _refreshData({String? title}) {
    final isHideOther = ref.read(hideOtherSymbolProvider);
    _symbolM = ref.read(futuresStateProvider(type: _coinType)).symbolM;

    /// 获取持仓列表
    final pList = ref.read(futuresStateProvider(type: _coinType)
        .select((value) => value.allPositionList));
    var list = pList;
    list = [
      for (final m in pList)
        if (m.positionSize.decimal > 0.decimal) m
    ];
    if (isHideOther) {
      list = [
        for (final m in list)
          if (m.symbol.toLowerCase() == _symbolM.symbol.toLowerCase()) m
      ];
    }

    ref.read(futuresStateProvider(type: widget.coinType)).let((state) {
      _availableBalance = MSXFuturesDataCenter.getRealAvailableBalanceValue(
        coinType: state.coinType,
        symbolM: state.symbolM,
      ).toDouble();
    });

    setState(() {
      _listData = list;
    });
    if (kDebugMode) {}
  }

  void _addListen() {
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.symbolM),
        (previous, next) {
      _refreshData(title: "symbolM");
    });
    ref.listen(
        futuresStateProvider(type: _coinType).select((v) => v.allPositionList),
        (previous, next) {
      _refreshData(title: "allPositionList");
    });
    // 数量单位类型
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.unitType),
        (previous, next) {
      _refreshData(title: "unitType");
    });
    // 用户资金列表
    ref.listen(
        futuresStateProvider(type: _coinType).select((v) => v.balanceModelList),
        (previous, next) {
      _refreshData(title: "balanceModelList");
    });
    // 监听杠杆分层数据
    ref.listen(
        futuresStateProvider(type: _coinType).select((v) => v.allLeverList),
        (previous, next) {
      _refreshData(title: "allLeverList");
    });
    // 是否隐藏其他合约
    ref.listen(hideOtherSymbolProvider, (previous, next) {
      _refreshData(title: "hideOtherSymbolProvider");
    });
  }

  @override
  Widget build(BuildContext context) {
    _addListen();
    return SliverList(
      delegate:
          SliverChildBuilderDelegate(_itemBuilder, childCount: _itemsCount),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return MSXJCPositionTitleView(
        coinType: _coinType,
        closeAllBlock: () {
          _onTapCloseAll();
        },
      );
    }

    if (_listData.isEmpty) {
      if (!MSXUserInfoManager().isLogin() || _availableBalance > 0)
        return MSXJCFuturesEmptyGuide(
          pageType: MSXJCFuturesPageType.position,
          coinType: _coinType,
          padding:
              const EdgeInsets.only(top: 40, bottom: 40, left: 32, right: 32),
        );
      else
        return MSXEmptyAssetsWidget(
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
          onTapIncrease: () {
            // 首页点击“添加资金”弹出的弹窗
            showHomeAddFoundsBottomSheet(context);
          },
          onTapTransfer: () {
            pushToTransferWithCoinType(
                coinType: widget.coinType, symbolM: _symbolM);
          },
        );
    }

    return Padding(
      padding: EdgeInsets.only(
          bottom: index == (_itemsCount - 1) ? MSXUIConstants.px_20 : 0),
      child: MSXJCPositionListCell(
          coinType: _coinType,
          positionModel: _listData[index - 1],
          symbolChangeCallBack: widget.symbolChangeCallBack,
          closeMarketAllBlock: (model) {
            _closeCoupon(model: model);
          },
          backHandOrderBlock: (model) {
            _createBackHandOrder(model: model);
          },
          closePositionCallback: (model) {
            widget.closePositionCallback(model.symbol, model.positionSide);
          },
          dealPosition:(){
            widget.dealPosition();
          }),
    );
  }

  /// 反手下单的网络请求
  void _createBackHandOrder({required MSXFuturesPositionModel model}) {
    String orderSide = model.positionSide == "LONG" ? "SELL" : "BUY";
    String origQty = model.positionSize;
    widget.closePositionCallback(model.symbol, model.positionSide);

    MSXUserBehaviorTracker()
        .trackButtonClick('合约仓位反手下单确认按钮', screenName: '合约反手弹框', extraData: {
      "symbol": model.symbol,
      "orderSide": orderSide,
      "orderType": 'MARKET',
      "origQty": origQty,
      "positionSide": model.positionSide,
    });
    _apiServer!
        .createBackHandOrder(
            symbol: model.symbol,
            orderSide: orderSide,
            orderType: "MARKET",
            origQty: origQty,
            positionSide: model.positionSide,
            timeInForce: "IOC")
        .then((value) {
      if (value != null && value == true) {
        XCMToast.success(context.l10n().jc_operation_successful);
        widget.dealPosition.call();
      }
    });
  }

  // 体验金平仓
  void _closeCoupon({required MSXFuturesPositionModel model}) {
    final orderSide = model.isLong ? "SELL" : "BUY";
    widget.closePositionCallback(model.symbol, model.positionSide);
    MSXUserBehaviorTracker()
        .trackButtonClick('合约体验金平仓确认点击', screenName: '合约仓位cell', extraData: {
      "symbol": model.symbol,
      "orderSide": orderSide,
      "orderType": 'MARKET',
      "origQty": model.positionSize,
      "positionSide": model.positionSide,
      'welfareClose': true,
    });
    print("平仓 position_page");
    _apiServer!
        .createOrder(
      welfareClose: "true",
      symbol: model.symbol,
      orderSide: orderSide,
      orderType: "MARKET",
      origQty: model.positionSize,
      positionSide: model.positionSide,
      timeInForce: "IOC",
      isFastClose: true.toString(),
    )
        .then((value) {
      XCMToast.success(context.l10n().delegated_successfully);
      widget.dealPosition.call();
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }).onError((error, stackTrace) {
      widget.dealPosition.call();
    });
  }

  // 点击全部平仓
  void _onTapCloseAll() {
    MSXUserBehaviorTracker().trackButtonClick('全部平仓按钮点击', screenName: '合约页面仓位');
    showBasicDialog(
      context: context,
      title: context.l10n().futures_close_contract_all,
      iconWidget: SvgPicture.asset(
          MsximageAsset.assetSvgMsxIconsDialogInfoIcon,
          width: 44,
          height: 44),
      content: context.l10n().are_you_sure_close_all_position,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      positiveOnPressed: () {
        Navigator.of(context).pop();
        _fetchCloseAllPositions();
      },
    );
  }

  void _fetchCloseAllPositions() {
    final isHide = ref.read(hideOtherSymbolProvider);
    final currentSymbol =
        ref.read(futuresStateProvider(type: _coinType)).symbolM.symbol;
    final symbol = isHide ? currentSymbol : null;
    widget.closePositionCallback(null, null);
    MSXUserBehaviorTracker().trackButtonClick('合约全部平仓确认按钮点击',
        screenName: '合约平仓弹框', extraData: {'symbol': symbol});
    _apiServer!.closeAllPositions(symbol).then((value) {
      XCMToast.success(context.l10n().jc_operation_successful);
      widget.dealPosition.call();
      // 手动刷新1次持仓数据
      ref.invalidate(refreshPositionDataProvoider);
      ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
    }).onError((error, stackTrace) {
      widget.dealPosition.call();
    });
  }
}
