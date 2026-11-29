import 'dart:async';

import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_position_scope.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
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
    this.onPositionSymbolChanged,
  });

  // 币种
  final MSXKlineMarketType coinType;

  // 点击了列表的交易对
  final Function(String) symbolChangeCallBack;
  final void Function(MSXKlineMarketType, MSXFuturesSymbolModel)?
      onPositionSymbolChanged;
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
  String? _requestedDirectorySymbols;

  // 接口
  MSXFuturesRepository? _apiServer;
  final _positionSubmission = MSXFuturesFollowUpSubmissionGuard();

  MSXKlineMarketType? _marketFor(MSXFuturesPositionModel position) =>
      futuresPositionMarket(position, tab: _coinType,
          contains: (market, symbol) => MSXFuturesDataCenter.findSymbolModel(
              coinType: market, symbol: symbol) != null);

  // 保留原始 symbol 在目录或缓存中异常重复时的保护。展示名称不参与此判断。
  bool _symbolIsAmbiguous(String symbol) {
    if (_coinType.accountAssetType == null) return false;
    final normal = MSXFuturesDataCenter.findSymbolModel(
        coinType: MSXKlineMarketType.uType, symbol: symbol);
    final rwa = MSXFuturesDataCenter.findSymbolModel(
        coinType: MSXKlineMarketType.rwaFutures, symbol: symbol);
    if (normal != null && rwa != null) return true;
    final positions = ref.read(futuresStateProvider(type: _coinType)).allPositionList;
    return positions.where((position) => position.symbol.toLowerCase() == symbol.toLowerCase())
        .map(_marketFor).whereType<MSXKlineMarketType>().toSet().length > 1;
  }

  MSXFuturesRepository _repositoryFor(MSXKlineMarketType market) =>
      _apiServer?.type == market
          ? _apiServer!
          : MSXFuturesRepository(type: market,
              positionOrderRequest: _apiServer?.positionOrderRequest);

  Future<void> _loadPositionDirectories(List<MSXFuturesPositionModel> positions) async {
    if (_coinType.accountAssetType == null || positions.isEmpty) return;
    final pending = positions.where((p) {
      final market = _marketFor(p);
      return market == null || MSXFuturesDataCenter.findSymbolModel(
          coinType: market, symbol: p.symbol) == null;
    }).map((p) => p.symbol).toSet().toList()..sort();
    if (pending.isEmpty) {
      _requestedDirectorySymbols = null;
      return;
    }
    final digest = pending.join(',');
    if (_requestedDirectorySymbols == digest) return;
    _requestedDirectorySymbols = digest;
    try {
      await Future.wait([
        for (final market in [MSXKlineMarketType.uType, MSXKlineMarketType.rwaFutures])
          if (positions.any((p) => pending.contains(p.symbol) &&
              (_marketFor(p) == null || _marketFor(p) == market)))
            MSXFuturesMarketDataRepository.instance.load(market),
      ]);
    } catch (error) {
      logger.w('合约持仓目录加载失败：${error.runtimeType}');
      if (_requestedDirectorySymbols == digest) _requestedDirectorySymbols = null;
    }
    if (mounted) setState(() {});
  }

  // 构建列表
  int get _itemsCount {
    return _listData.isEmpty ? 2 : _listData.length + 1;
  }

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
    final activePositions = [
      for (final m in pList)
        if (m.positionSize.decimal > 0.decimal) m
    ];
    var list = activePositions;
    if (isHideOther) {
      list = [
        for (final m in list)
          if (m.symbol.toLowerCase() == _symbolM.symbol.toLowerCase() &&
              (_coinType.accountAssetType == null ||
                  _marketFor(m)?.accountAssetType == _coinType.accountAssetType)) m
      ];
    }

    setState(() {
      _listData = list;
    });
    unawaited(_loadPositionDirectories(activePositions));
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
      return const MSXJCFuturesEmptyGuide(
        padding: EdgeInsets.only(top: 40, bottom: 40, left: 32, right: 32),
      );
    }

    final position = _listData[index - 1];
    final market = _marketFor(position);
    final config = market == null ? null : MSXFuturesDataCenter.findSymbolModel(
        coinType: market, symbol: position.symbol);
    final ambiguous = _symbolIsAmbiguous(position.symbol);
    final blocked = market == null || config == null || ambiguous;
    final cell = MSXJCPositionListCell(
      coinType: market ?? _coinType,
      displayMarket: _coinType,
      ambiguousSymbol: ambiguous,
      positionModel: position,
      symbolChangeCallBack: (symbol) {
        final onChange = widget.onPositionSymbolChanged;
        if (market != null && config != null && onChange != null) {
          onChange(market, config);
        } else {
          widget.symbolChangeCallBack(symbol);
        }
      },
      submissionGuard: _positionSubmission,
      closeMarketAllBlock: (model) => _closeCoupon(model: model),
      backHandOrderBlock: (model) => _createBackHandOrder(model: model),
      closePositionCallback: (model) {
        widget.closePositionCallback(model.symbol, model.positionSide);
      },
      dealPosition: () => widget.dealPosition(),
    );
    return Padding(
      key: ValueKey(futuresPositionKey(position)),
      padding: EdgeInsets.only(
          bottom: index == (_itemsCount - 1) ? MSXUIConstants.px_20 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IgnorePointer(ignoring: blocked, child: cell),
          if (blocked)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(context.l10n().futures_position_actions_unavailable),
            ),
        ],
      ),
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
        final market = _marketFor(model);
        if (market == null || _symbolIsAmbiguous(model.symbol)) return;
        final account = MSXUserInfoManager().getUserInfo()?.token;
        if (account == null) return;
        final symbolM = MSXFuturesDataCenter.getSymbolModel(
            coinType: market, symbol: model.symbol);
        final limitOnly = await loadRwaFuturesLimitOnly(context,
            market: market, symbols: [symbolM]);
        if (limitOnly == null || !mounted ||
            account != MSXUserInfoManager().getUserInfo()?.token) {
          return;
        }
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
            () => _repositoryFor(market).createBackHandOrder(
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
        final market = _marketFor(model);
        if (market == null || _symbolIsAmbiguous(model.symbol)) return;
        final account = MSXUserInfoManager().getUserInfo()?.token;
        if (account == null) return;
        final limitOnly = await loadRwaFuturesLimitOnly(context, market: market,
            symbols: [MSXFuturesDataCenter.getSymbolModel(coinType: market, symbol: model.symbol)]);
        if (limitOnly == null || !mounted ||
            account != MSXUserInfoManager().getUserInfo()?.token) {
          return;
        }
        if (limitOnly) {
          showRwaFuturesMarketClosedTip(context);
          return;
        }
        final symbolM = MSXFuturesDataCenter.getSymbolModel(
            coinType: market, symbol: model.symbol);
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
            () => _repositoryFor(market).createOrder(
              welfareClose: "true",
              symbol: model.symbol,
              orderSide: orderSide,
              orderType: "MARKET",
              origQty: model.positionSize,
              positionSide: model.positionSide,
              timeInForce: "IOC",
              reduceOnly: futuresCloseReduceOnly(market),
              isFastClose: true.toString(),
              instrumentId: market == MSXKlineMarketType.rwaFutures
                  ? symbolM.instrumentId
                  : null,
              stockType: market == MSXKlineMarketType.rwaFutures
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
    if (account == null) return;
    final market = _coinType;
    final targets = _closeAllTargets();
    if (targets.isEmpty) return;
    final l10n = context.l10n();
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
      content: l10n.are_you_sure_close_all_position,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      positiveOnPressed: () {
        if (confirmed) return;
        confirmed = true;
        navigator.pop('confirmed');
      },
    );
    if (result == 'confirmed' && mounted) {
      await _fetchCloseAllPositions(account, market, targets);
    }
  });

  // 普通 U 本位和 RWA 的全平范围与 Web 一致：使用统一账户的完整持仓，
  // 包括勾选「隐藏其他合约」后列表中隐藏的仓位。
  Set<FuturesPositionTarget> _closeAllTargets() => {
        for (final position in ref.read(futuresStateProvider(type: _coinType)).allPositionList)
          if (position.positionSize.decimal > Decimal.zero)
            FuturesPositionTarget(position.symbol, _marketFor(position),
                position.positionSide, welfareAccount: position.welfareAccount == true),
      };

  Future<void> _fetchCloseAllPositions(
    String account,
    MSXKlineMarketType market,
    Set<FuturesPositionTarget> targets,
  ) async {
    // 全平交由服务端逐仓处理交易时段，客户端只复核会话和待确认仓位。
    if (!mounted || market != _coinType ||
        account != MSXUserInfoManager().getUserInfo()?.token ||
        !setEquals(targets, _closeAllTargets())) {
      return;
    }
    widget.closePositionCallback(null, null);
    MSXUserBehaviorTracker().trackButtonClick('合约全部平仓确认按钮点击',
        screenName: '合约平仓弹框');
    try {
      await _runPositionOrderRequest(
        _apiServer!.closeAllPositions,
      );
      if (mounted && account == MSXUserInfoManager().getUserInfo()?.token) {
        XCMToast.success(context.l10n().jc_operation_successful);
      }
    } catch (error) {
      logger.e('合约全平请求失败：${error.runtimeType}');
    }
    if (!mounted || account != MSXUserInfoManager().getUserInfo()?.token) return;
    widget.dealPosition.call();
    ref.invalidate(refreshPositionDataProvoider);
    ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
  }
}
