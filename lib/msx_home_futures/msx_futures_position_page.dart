import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_empty_guide.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_request.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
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
    this.repository,
  });

  // 币种
  final MSXKlineMarketType coinType;

  // 点击了列表的交易对
  final Function(String) symbolChangeCallBack;
  final Function(String?, String?) closePositionCallback;

  final Function dealPosition;
  final MSXFuturesRepository? repository;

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
  String _lastLoggedPositionDigest = '';

  // 接口
  MSXFuturesRepository? _apiServer;
  final _positionSubmission = MSXFuturesFollowUpSubmissionGuard();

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
    _apiServer = widget.repository ?? MSXFuturesRepository(type: _coinType);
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
    // 记录持仓 Provider 更新到列表下一帧的耗时，区分网络延迟与页面重建延迟。
    if (title == 'allPositionList') {
      final digest = list
          .map((item) =>
              '${item.symbol}:${item.positionSide}:size=${item.positionSize}:available=${item.availableCloseSize}')
          .join(',');
      if (digest != _lastLoggedPositionDigest) {
        _lastLoggedPositionDigest = digest;
        final frameWatch = Stopwatch()..start();
        MSXFuturesRefreshDiagnostics.log('position.ui.state-updated', {
          'coinType': _coinType,
          'visibleCount': list.length,
          'positions': digest,
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          MSXFuturesRefreshDiagnostics.log('position.ui.frame-rendered', {
            'coinType': _coinType,
            'visibleCount': _listData.length,
            'positions': _lastLoggedPositionDigest,
            'frameDelayMs': frameWatch.elapsedMilliseconds,
          });
        });
      }
    }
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
        return MSXJCFuturesEmptyGuide(
          pageType: MSXJCFuturesPageType.position,
          coinType: _coinType,
          padding:
              const EdgeInsets.only(top: 40, bottom: 40, left: 32, right: 32),
        );
    }

    return Padding(
      padding: EdgeInsets.only(
          bottom: index == (_itemsCount - 1) ? MSXUIConstants.px_20 : 0),
      child: MSXJCPositionListCell(
          coinType: _coinType,
          positionModel: _listData[index - 1],
          symbolChangeCallBack: widget.symbolChangeCallBack,
          submissionGuard: _positionSubmission,
          closeMarketAllBlock: (model) => _closeCoupon(model: model),
          backHandOrderBlock: (model) => _createBackHandOrder(model: model),
          closePositionCallback: (model) {
            widget.closePositionCallback(model.symbol, model.positionSide);
          },
          dealPosition:(){
            widget.dealPosition();
          }),
    );
  }

  Future<T> _runPositionOrderRequest<T>(Future<T> Function() request) =>
      runFuturesOrderRequest(
        request: request,
        showLoading: () => MSXLoading.show(blockTouches: true),
        dismissLoading: () => MSXLoading.dismiss(),
      );

  /// 反手下单的网络请求
  Future<void> _createBackHandOrder({required MSXFuturesPositionModel model}) =>
      _positionSubmission.runAction(() async {
        final account = MSXUserInfoManager().getUserInfo()?.token;
        final symbolM = MSXFuturesDataCenter.getSymbolModel(
            coinType: _coinType, symbol: model.symbol);
        final limitOnly = await loadRwaFuturesLimitOnly(context,
            market: _coinType, symbols: [symbolM]);
        if (limitOnly == null || !mounted ||
            account != MSXUserInfoManager().getUserInfo()?.token) return;
        if (limitOnly) {
          showRwaFuturesMarketClosedTip(context);
          return;
        }
        final quantity = model.positionSize.decimal;
        if (!MSXFuturesOrderQuantity.isValid(quantity, minQty: symbolM.minQty.decimal)) {
          XCMToast.error(MSXFuturesQuantityText.error(context, symbolM, quantity));
          return;
        }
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
        try {
          final value = await _runPositionOrderRequest(
            () => _apiServer!.createBackHandOrder(
              symbol: model.symbol,
              orderSide: orderSide,
              orderType: "MARKET",
              origQty: origQty,
              positionSide: model.positionSide,
              timeInForce: "IOC",
            ),
          );
          if (mounted && value == true &&
              account == MSXUserInfoManager().getUserInfo()?.token) {
            XCMToast.success(context.l10n().jc_operation_successful);
            widget.dealPosition.call();
          }
        } catch (error) {
          logger.e('合约反手请求失败：${error.runtimeType}');
          if (mounted && account == MSXUserInfoManager().getUserInfo()?.token) {
            widget.dealPosition.call();
          }
        }
      });

  // 体验金平仓
  Future<void> _closeCoupon({required MSXFuturesPositionModel model}) =>
      _positionSubmission.runAction(() async {
        final account = MSXUserInfoManager().getUserInfo()?.token;
        final limitOnly = await loadRwaFuturesLimitOnly(context, market: _coinType,
            symbols: [MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: model.symbol)]);
        if (limitOnly == null || !mounted ||
            account != MSXUserInfoManager().getUserInfo()?.token) return;
        if (limitOnly) {
          showRwaFuturesMarketClosedTip(context);
          return;
        }
        final symbolM = MSXFuturesDataCenter.getSymbolModel(
            coinType: _coinType, symbol: model.symbol);
        final quantity = model.positionSize.decimal;
        if (!MSXFuturesOrderQuantity.isValid(quantity, minQty: symbolM.minQty.decimal)) {
          XCMToast.error(MSXFuturesQuantityText.error(context, symbolM, quantity));
          return;
        }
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
        try {
          await _runPositionOrderRequest(
            () => _apiServer!.createOrder(
              welfareClose: "true",
              symbol: model.symbol,
              orderSide: orderSide,
              orderType: "MARKET",
              origQty: model.positionSize,
              positionSide: model.positionSide,
              timeInForce: "IOC",
              reduceOnly: futuresCloseReduceOnly(_coinType),
              isFastClose: true.toString(),
              instrumentId: _coinType == MSXKlineMarketType.rwaFutures
                  ? symbolM.instrumentId
                  : null,
              stockType: _coinType == MSXKlineMarketType.rwaFutures
                  ? model.stockType ?? symbolM.stockType
                  : null,
            ),
          );
          if (!mounted || account != MSXUserInfoManager().getUserInfo()?.token) return;
          XCMToast.success(context.l10n().delegated_successfully);
          widget.dealPosition.call();
        } catch (error) {
          logger.e('合约体验金平仓请求失败：${error.runtimeType}');
          if (mounted && account == MSXUserInfoManager().getUserInfo()?.token) {
            widget.dealPosition.call();
          }
        }
      });

  // 点击全部平仓
  Future<void> _onTapCloseAll() => _positionSubmission.runAction(() async {
    final account = MSXUserInfoManager().getUserInfo()?.token;
    final symbol = _closeAllScopeSymbol();
    if (!await _allowsMarketCloseAll() || !mounted) return;
    MSXUserBehaviorTracker().trackButtonClick('全部平仓按钮点击', screenName: '合约页面仓位');
    final navigator = Navigator.of(context, rootNavigator: true);
    var confirmed = false;
    final result = await showBasicDialog(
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
        if (confirmed) return;
        confirmed = true;
        navigator.pop('confirmed');
      },
    );
    if (result == 'confirmed' && mounted) await _fetchCloseAllPositions(account, symbol);
  });

  String? _closeAllScopeSymbol() => ref.read(hideOtherSymbolProvider)
      ? ref.read(futuresStateProvider(type: _coinType)).symbolM.symbol
      : null;

  // 全平涉及的持仓可能不止当前币对；弹窗确认前后均校验，避免跨休市边界提交。
  Future<bool> _allowsMarketCloseAll() async {
    final targets = _listData.map((position) => position.symbol).toSet();
    final scopeSymbol = _closeAllScopeSymbol();
    final limitOnly = await loadRwaFuturesLimitOnly(context, market: _coinType,
        symbols: _listData.map((position) => MSXFuturesDataCenter.getSymbolModel(
            coinType: _coinType, symbol: position.symbol)).toList());
    if (limitOnly == null || !mounted) return false;
    final latestScopeSymbol = _closeAllScopeSymbol();
    if (scopeSymbol != latestScopeSymbol ||
        !setEquals(targets, _listData.map((position) => position.symbol).toSet())) {
      return false;
    }
    if (limitOnly) {
      showRwaFuturesMarketClosedTip(context);
      return false;
    }
    return true;
  }

  Future<void> _fetchCloseAllPositions(String? account, String? symbol) async {
    if (account != MSXUserInfoManager().getUserInfo()?.token ||
        symbol != _closeAllScopeSymbol() ||
        !await _allowsMarketCloseAll() || !mounted ||
        account != MSXUserInfoManager().getUserInfo()?.token) return;
    widget.closePositionCallback(null, null);
    MSXUserBehaviorTracker().trackButtonClick('合约全部平仓确认按钮点击',
        screenName: '合约平仓弹框', extraData: {'symbol': symbol});
    try {
      await _runPositionOrderRequest(
        () => _apiServer!.closeAllPositions(symbol),
      );
      if (!mounted || account != MSXUserInfoManager().getUserInfo()?.token) return;
      XCMToast.success(context.l10n().jc_operation_successful);
      widget.dealPosition.call();
      ref.invalidate(refreshPositionDataProvoider);
      ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
    } catch (error) {
      logger.e('合约全平请求失败：${error.runtimeType}');
      if (mounted && account == MSXUserInfoManager().getUserInfo()?.token) {
        widget.dealPosition.call();
      }
    }
  }
}
