import 'dart:async';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';

import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_empty_guide.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_biz/msx_futures/msx_dialogs/msx_futures_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_open_orders_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_views/msx_open_orders_title_view.dart';

class MSXJCFuturesCurrentDelegationPageWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesCurrentDelegationPageWidget({
    super.key,
    required this.coinType,
    required this.symbolChangeCallBack,
  });

  // 币种类型
  final MSXKlineMarketType coinType;

  // 点击了列表的交易对
  final Function(String) symbolChangeCallBack;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesCurrentDelegationPageWidgetState();
  }
}

class MSXJCFuturesCurrentDelegationPageWidgetState
    extends ConsumerState<MSXJCFuturesCurrentDelegationPageWidget> {
  // 获取币种类型
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 列表数量 - 修复计算逻辑
  int get _itemsCount {
    return _showOrderList.isEmpty ? 2 : _showOrderList.length + 1;
  }

  // 接口
  MSXFuturesRepository? _apiServer;

  // 数据源数组
  List<MSXFuturesOrderModel> _showOrderList = [];

  // 订单类型
  MSXFuturesEntrustTabType _tabType = MSXFuturesEntrustTabType.limit;

  // 同页追单互斥覆盖时段校验和提交，避免同单或跨委托并发下单。
  final _followUpSubmissionGuard = MSXFuturesFollowUpSubmissionGuard();

  double _availableBalance = 0;

  late MSXFuturesSymbolModel _symbolM;

  @override
  void initState() {
    super.initState();
    _apiServer = MSXFuturesRepository(type: _coinType);
    // 使用 WidgetsBinding 确保在下一帧执行，避免初始化时的状态问题
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData(title: "initState");
    });
  }

  @override
  Widget build(BuildContext context) {
    _addDataListener();
    return SliverList(
      delegate: SliverChildBuilderDelegate(_itemBuilder, childCount: _itemsCount),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return MSXJCOpenOrdersTitleView(
        coinType: _coinType,
        tabType: _tabType,
        sortButtonBlock: (tabType) {
          if (mounted) {
            setState(() {
              _tabType = tabType ?? MSXFuturesEntrustTabType.limit;
            });
          }
          _refreshData(title: "_sortButton");
        },
        cancelAllBlock: () {
          MSXUserBehaviorTracker().trackButtonClick('合约当前委托撤销全部订单按钮点击',
              screenName: '当前委托cell');
          _onTapCancelAll();
        },
      );
    }

    // 如果没有数据，显示空状态
    if (_showOrderList.isEmpty) {
      if (!MSXUserInfoManager().isLogin() || _availableBalance > 0)
        return MSXJCFuturesEmptyGuide(
          pageType: MSXJCFuturesPageType.orders,
          coinType: _coinType,
          text: context.l10n().spot_no_entrust,
          padding: const EdgeInsets.only(top: 80, bottom: 40, left: 32, right: 32),
        );
      else
        return MSXEmptyDataWidget(
          prompt: context.l10n().spot_no_entrust,
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
          top: 40,
          bottom: 40,
        );
    }

    // 计算实际的数据索引
    final dataIndex = index - 1;

    // 添加数据边界检查
    if (dataIndex < 0 || dataIndex >= _showOrderList.length) {
      return const SizedBox.shrink();
    }

    // 委托列表CELL
    return MSXJCOpenOrdersCell(
        orderM: _showOrderList[dataIndex],
        coinType: _coinType,
        tabType: _tabType,
        symbolChangeCallBack: widget.symbolChangeCallBack,
        cancelEntrustBlock: (orderM) {
          _fetchCancelEntrust(orderM: orderM);
        },
        trackingOrdersBlock: (orderM) {
          _trackingOrders(orderM: orderM);
        });
  }

  // 添加监听
  void _addDataListener() {
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.symbolM), (previous, next) {
      _refreshData(title: "symbolM");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allLimitMarketEntrustList),
        (previous, next) {
      _refreshData(title: "allLimitMarketEntrustList");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allStopPLEntrustList),
        (previous, next) {
      _refreshData(title: "allStopPLEntrustList");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allPlanEntrustList),
        (previous, next) {
      _refreshData(title: "allPlanEntrustList");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allTrackOrdersList),
        (previous, next) {
      _refreshData(title: "allTrackOrdersList");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.trackEntrust),
        (previous, next) {
      _refreshData(title: "trackEntrust");
    });

    ref.listen(hideOtherSymbolProvider, (previous, next) {
      _refreshData(title: "hideOtherSymbolProvider");
    });

    ref.listen(refreshPositionDataProvoider, (previous, next) {
      _refreshData(title: "refreshPositionDataProvoider");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.unitType), (previous, next) {
      _refreshData(title: "unitType");
    });
  }

  // 刷新数据
  void _refreshData({String? title}) {
    List<MSXFuturesOrderModel> list = [];
    // 隐藏其他合约数据
    _symbolM = ref.read(futuresStateProvider(type: _coinType)).symbolM;
    // 隐藏其他合约
    final isHideOther = ref.read(hideOtherSymbolProvider);

    if (_tabType == MSXFuturesEntrustTabType.limit) {
      // 当前限价/市价委托列表数据 （所有交易对）
      final limitList = ref
          .read(futuresStateProvider(type: _coinType).select((v) => v.allLimitMarketEntrustList));
      list = [
        for (final m in limitList)
          if (isHideOther == false)
            m
          else if (isHideOther && m.symbol.toLowerCase() == _symbolM.symbol.toLowerCase())
            m
      ];
    } else if (_tabType == MSXFuturesEntrustTabType.stopPL) {
      // 当前止盈止损委托列表数据 （所有交易对）
      final stopList =
          ref.read(futuresStateProvider(type: _coinType).select((v) => v.allStopPLEntrustList));
      list = [
        for (final m in stopList)
          if (isHideOther == false)
            m
          else if (isHideOther && m.symbol.toLowerCase() == _symbolM.symbol.toLowerCase())
            m
      ];
    } else if (_tabType == MSXFuturesEntrustTabType.plan) {
      // 当前计划委托列表数据 （所有交易对）
      final planList =
          ref.read(futuresStateProvider(type: _coinType).select((v) => v.allPlanEntrustList));
      list = [
        for (final m in planList)
          if (isHideOther == false)
            m
          else if (isHideOther && m.symbol.toLowerCase() == _symbolM.symbol.toLowerCase())
            m
      ];
    } else if (_tabType == MSXFuturesEntrustTabType.tracking) {
      // 当前跟踪委托列表数据 （所有交易对）
      final trackingList =
          ref.read(futuresStateProvider(type: _coinType).select((v) => v.allTrackOrdersList));
      // 跟踪委托
      final trackEntrust =
          ref.read(futuresStateProvider(type: _coinType).select((v) => v.trackEntrust));
      int index = trackingList.indexWhere((element) => element.trackId == trackEntrust.trackId);
      if (index >= 0 && index < trackingList.length) {
        trackingList[index] = trackEntrust;
      }
      list = [
        for (final m in trackingList)
          if (isHideOther == false)
            m
          else if (isHideOther && m.symbol.toLowerCase() == _symbolM.symbol.toLowerCase())
            m
      ];
    }

    ref.read(futuresStateProvider(type: widget.coinType)).let((state) {
      _availableBalance =  MSXFuturesDataCenter.getRealAvailableBalanceValue(
        coinType: state.coinType,
        symbolM: state.symbolM,
      ).toDouble();
    });

    if (mounted) {
      setState(() {
        _showOrderList = list;
      });
    }
  }

  // 撤单接口成功后触发父级重新拉取四类未完成委托，弥补 WS 延迟或缺失。
  void _requestEntrustRefresh() {
    ref.invalidate(refreshPositionDataProvoider);
    ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
  }

  // 点击撤销全部
  void _onTapCancelAll() {
    if (_showOrderList.isEmpty) {
      XCMToast.warning(context.l10n().no_data);
      return;
    }
    String content = context.l10n().futures_order_cancel;
    switch (_tabType) {
      case MSXFuturesEntrustTabType.limit:
        // 确认撤销全部限价|市价委托？
        content = context.l10n().futures_current_limit_tips;
        break;
      case MSXFuturesEntrustTabType.stopPL:
        // 确认撤销全部止盈止损委托？
        content = context.l10n().futures_tp_sl_tips;
        break;
      case MSXFuturesEntrustTabType.plan:
        // 确认撤销全部计划委托？
        content = context.l10n().futures_trigger_tips;
        break;
      case MSXFuturesEntrustTabType.tracking:
        // 确认撤销全部跟踪委托？
        content = context.l10n().futures_cancel_tracking;
        break;
      default:
        // 一键撤销
        content = context.l10n().futures_order_cancel;
        break;
    }
    showBasicDialog(
      context: context,
      // 批量撤单
      title: context.l10n().jc_batch_cancellation,
      content: content,
      negativeText: context.l10n().no,
      positiveText: context.l10n().yes,
      positiveOnPressed: () {
        Navigator.of(context).pop();
        _fetchCancelAllEntrust();
      },
    );
  }

  // 请求撤销委托
  void _fetchCancelEntrust({required MSXFuturesOrderModel orderM}) {
    MSXUserBehaviorTracker().trackButtonClick('当前委托撤销撤单按钮点击事件',
        screenName: '当前委托cell',
        extraData: {
          'tabType': _tabType.number,
          'orderId': orderM.id,
          'profitId': orderM.profitId,
          'trackId': orderM.trackId
        });
    switch (_tabType) {
      case MSXFuturesEntrustTabType.limit:
      case MSXFuturesEntrustTabType.plan:
        // 限价|市价 计划委托
        MSXLoading.show();
        _apiServer!.cancelEntrust(id: "${orderM.id}", type: orderM.type).then((value) {
          MSXLoading.dismiss();
          XCMToast.success(context.l10n().jc_operation_successful);
          _requestEntrustRefresh();
        }).onError((error, stackTrace) {
          MSXLoading.dismiss();
        });
        break;
      case MSXFuturesEntrustTabType.stopPL:
        // 止盈止损
        MSXLoading.show();
        _apiServer!.cancelStopPL(profitId: orderM.profitId).then((value) {
          MSXLoading.dismiss();
          XCMToast.success(context.l10n().jc_operation_successful);
          // 止盈止损撤销后没有收到ws消息，手动刷新
          _requestEntrustRefresh();
        }).onError((error, stackTrace) {
          MSXLoading.dismiss();
        });
        break;
      case MSXFuturesEntrustTabType.tracking:
        // 跟踪委托
        MSXLoading.show();
        _apiServer!.cancelTrack(trackId: orderM.trackId).then((value) {
          MSXLoading.dismiss();
          XCMToast.success(context.l10n().jc_operation_successful);
          _requestEntrustRefresh();
        }).onError((error, stackTrace) {
          MSXLoading.dismiss();
        });
        break;
      default:
    }
  }

  // 请求撤销全部委托
  void _fetchCancelAllEntrust() {
    final isHide = ref.read(hideOtherSymbolProvider);
    final currentSymbol = ref.read(futuresStateProvider(type: _coinType)).symbolM.symbol;
    final symbol = isHide ? currentSymbol : null;
    MSXUserBehaviorTracker().trackButtonClick('当前委托撤销全部订单确认按钮点击',
        screenName: '当前委托cell',
        extraData: {'symbol': symbol, 'tabType': _tabType.number});
    switch (_tabType) {
      case MSXFuturesEntrustTabType.limit:
        // 限价|市价
        _apiServer!.cancelAllEntrust(symbol).then((value) {
          XCMToast.success(context.l10n().jc_operation_successful);
          _requestEntrustRefresh();
        });
        break;
      case MSXFuturesEntrustTabType.stopPL:
        // 止盈止损
        _apiServer!.cancelAllStopPL(symbol).then((value) {
          XCMToast.success(context.l10n().jc_operation_successful);
          // 止盈止损撤销后没有收到ws消息，手动刷新
          _requestEntrustRefresh();
        });
        break;
      case MSXFuturesEntrustTabType.plan:
        // 计划委托
        _apiServer!.cancelAllPlanEntrust(symbol).then((value) {
          XCMToast.success(context.l10n().jc_operation_successful);
          _requestEntrustRefresh();
        });
        break;
      case MSXFuturesEntrustTabType.tracking:
        // 跟踪委托
        _apiServer!.cancelAllTrack(symbol: symbol).then((value) {
          XCMToast.success(context.l10n().jc_operation_successful);
          ref.invalidate(refreshPositionDataProvoider);
          ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
        });
        break;
      default:
    }
  }

  // 追单会以市价执行，先按委托自身交易对校验，休市时不打开确认弹窗。
  Future<void> _trackingOrders({required MSXFuturesOrderModel orderM}) async {
    if (!await _canFollowUpOrder(orderM)) return;
    if (!mounted) return;
    showTrackingOrdersDialog(
        context: context,
        positiveOnPressed: () {
          MSXUserBehaviorTracker()
              .trackButtonClick('futures_tracking_order', screenName: 'futuresTradeMain');
          _fetchFollowUpOrder(model: orderM);
        });
  }

  // 全币对列表不能借用顶部当前币对的状态；等待期间退出页面、退出登录或切换
  // 市场则停止操作，查询失败也不能默认为开市。公共校验只合并查询，提交另行互斥。
  Future<bool> _canFollowUpOrder(MSXFuturesOrderModel model) {
    if (!mounted || !MSXUserInfoManager().isLogin()) return Future.value(false);
    final market = _coinType;
    return canSubmitFuturesMarketAction(
      context,
      market: market,
      symbol: MSXFuturesDataCenter.getSymbolModel(
          coinType: market, symbol: model.symbol),
      isCurrent: () => mounted && widget.coinType == market &&
          MSXUserInfoManager().isLogin(),
    );
  }

  // 确认或免确认入口提交前再次复核时段，不缓存弹窗打开时的开市结果。
  Future<void> _fetchFollowUpOrder({
    required MSXFuturesOrderModel model,
  }) async {
    await _followUpSubmissionGuard.run(
      canSubmit: () async => await _canFollowUpOrder(model) && mounted,
      submit: () async {
        if (!mounted) return;
        final symbolM = MSXFuturesDataCenter.getSymbolModel(
            coinType: _coinType, symbol: model.symbol);
        if (!MSXFuturesOrderQuantity.isValid(model.origQty.decimal,
            minQty: symbolM.minQty.decimal)) {
          XCMToast.error(
              MSXFuturesQuantityText.error(context, symbolM, model.origQty.decimal));
          return;
        }
        MSXLoading.show();
        try {
          await _apiServer!.followUpOrder(
            orderId: model.id,
            origQty: model.origQty.decimal,
            // 止盈
            triggerProfitPrice: model.triggerProfitPrice.decimal,
            profitDelegatePrice: model.profitDelegatePrice.decimal,
            profitDelegateOrderType: model.profitDelegateOrderType,
            profitDelegateTimeInForce: model.profitDelegateTimeInForce,
            // 止损
            triggerStopPrice: model.triggerStopPrice.decimal,
            stopDelegatePrice: model.stopDelegatePrice.decimal,
            stopDelegateOrderType: model.stopDelegateOrderType,
            stopDelegateTimeInForce: model.stopDelegateTimeInForce,
            //
            triggerPriceType: model.triggerPriceType,
          );
          if (!mounted) return;
          ref.invalidate(refreshPositionDataProvoider);
          ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
          XCMToast.success(context.l10n().delegated_successfully);
          eventBus.fire(const MSXJCFuturesOrderNotification(isSuccess: true));
        } catch (error) {
          if (mounted) XCMToast.error(context.l10n().failed);
        } finally {
          MSXLoading.dismiss();
        }
      },
    );
  }
}
