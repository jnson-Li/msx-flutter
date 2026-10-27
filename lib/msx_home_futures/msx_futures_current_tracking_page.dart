import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_copytrade_close_dialog.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_empty_guide.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_widgets/msx_empty_space_view.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_current_tracking_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_views/msx_current_tracking_title_view.dart';

// 现货交易页面中的当前委托页面
class MSXJCFuturesCurrentTrackingPageWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesCurrentTrackingPageWidget({
    super.key,
    required this.copyTradeStatus,
    required this.symbolChangeCallBack,
    required this.coinType,
  });
  // 是带单/跟单
  final MSXCopyTradeStatus copyTradeStatus;

  // 币种
  final MSXKlineMarketType coinType;
  // 点击了列表的交易对
  final Function(String) symbolChangeCallBack;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesCurrentTrackingPageWidgetState();
  }
}

class MSXJCFuturesCurrentTrackingPageWidgetState
    extends ConsumerState<MSXJCFuturesCurrentTrackingPageWidget> {
  // 币种
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  final RefreshController _refreshController = RefreshController(initialRefresh: false);

  // type: 查询类型, 1:明细, 2:汇总,
  MSXJCCurrentTrackType? _trackType;
  // 展示的列表数据
  List<MSXFuturesLeaderOrderModel> _showOrderList = [];
  // 接口
  MSXFuturesRepository? _apiServer;
  // 筛选的交易对
  String? _filterSymbol;
  // 当前显示的列表
  int get _itemsCount {
    return _showOrderList.isEmpty ? 2 : _showOrderList.length + 2;
  }

  @override
  void initState() {
    _initData();
    Future.delayed(const Duration(milliseconds: 100), () {
      _changeListType();
    });
    super.initState();
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  void _initData() {
    _trackType = MSXJCCurrentTrackType.details;
    _apiServer = MSXFuturesRepository(type: _coinType);
  }

  void _addListen() {
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.symbolM), (previous, next) {
      _changeListType();
    });

    ref.listen(hideOtherSymbolProvider, (previous, next) {
      _changeListType();
    });

    if (widget.copyTradeStatus == MSXCopyTradeStatus.leader) {
      ref.listen(leaderListProvider, (previous, next) {
        _changeListType();
      });
      ref.listen(leaderSummaryListProvider, (previous, next) {
        _changeListType();
      });
    } else {
      ref.listen(followerListProvider, (previous, next) {
        _changeListType();
      });
      ref.listen(followerSummaryListProvider, (previous, next) {
        _changeListType();
      });
    }

    /// 动态修改tab数量
    ref.listen(leaderApplyStateProvider, (previous, next) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _changeListType();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    _addListen();
    return SliverList(
      delegate: SliverChildBuilderDelegate(_itemBuilder, childCount: _itemsCount),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return MSXJCCurrentTrackingTitleView(
        trackType: _trackType!,
        onSelectSymbolBlock: (symbol) {
          _filterSymbol = symbol;
          _updateShowListData();
        },
        trackTypesBlock: (trackType) {
          _trackType = trackType;
          _changeListType();
        },
      );
    }

    if (_showOrderList.isEmpty) {
      return MSXJCFuturesEmptyGuide(
        pageType: MSXJCFuturesPageType.leader,
        coinType: _coinType,
        padding: const EdgeInsets.only(top: 30, bottom: 40, left: 32, right: 32),
      );
    }

    if (_itemsCount - 1 == index) {
      return const MSXJCEmptySpaceView();
    }

    return MSXJCCurrentTrackingCell(
        coinType: _coinType,
        listType: _trackType!,
        orderModel: _showOrderList[index - 1],
        symbolChangeCallBack: widget.symbolChangeCallBack,
        closeAllBlock: (orderM) {
          _onTapCloseAll(orderM);
        },
        closeOrderBlock: (orderM) {
          _onTapCloseOrder(orderM);
        });
  }

  /// 切换列表类型
  void _changeListType() {
    ref.read(copyTradeListTypeProvider.notifier).update((state) => _trackType);
    _updateShowListData();
  }

  // 更新列表数据
  void _updateShowListData() {
    final isLeader = isLeaderFromleaderApplyState();
    List<MSXFuturesLeaderOrderModel> list = [];
    if (isLeader) {
      // 带单
      if (_trackType == MSXJCCurrentTrackType.details) {
        list = ref.read(leaderListProvider);
      } else {
        list = ref.read(leaderSummaryListProvider);
      }
    } else {}

    final isHideOther = ref.read(hideOtherSymbolProvider);
    final symbol = ref.read(futuresStateProvider(type: _coinType)).symbolM.symbol;
    if (isHideOther) {
      list = [
        for (final m in list)
          if (m.symbolName.toLowerCase() == symbol.toLowerCase()) m
      ];
    }

    if (_filterSymbol != null) {
      list = [
        for (final m in list)
          if (m.symbolName.toLowerCase() == _filterSymbol!.toLowerCase()) m
      ];
    }

    setState(() {
      _showOrderList = list;
    });
  }

  // 点击市价平仓
  void _onTapCloseOrder(MSXFuturesLeaderOrderModel orderM) {
    showCopyTradeCloseDialog(
      context: context,
      coinType: _coinType,
      copyTradeM: orderM,
      confirmTap: () {
        Navigator.of(context).pop();
        _fetchCloseOrder(orderM);
      },
    );
  }

  // 点击市价全平
  void _onTapCloseAll(MSXFuturesLeaderOrderModel orderM) {
    showCopyTradeCloseDialog(
      context: context,
      coinType: _coinType,
      copyTradeM: orderM,
      isAll: true,
      confirmTap: () {
        Navigator.of(context).pop();
        _fetchCloseAll(orderM);
      },
    );
  }

  // 请求市价平仓
  void _fetchCloseOrder(MSXFuturesLeaderOrderModel orderM) {
    final symbolM = MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: orderM.symbolName);
    final quantity = orderM.positionSize.decimal;
    if (!MSXFuturesOrderQuantity.isValid(quantity, minQty: symbolM.minQty.decimal)) {
      XCMToast.error(MSXFuturesQuantityText.error(context, symbolM, quantity));
      return;
    }
    final isLeader = isLeaderFromleaderApplyState();
    _apiServer!
        .closeCopyTrade(
            isLeader: isLeader,
            trackNo: orderM.trackNo,
            origQty: orderM.positionSize.toString(),
            symbol: orderM.symbolName,
            accountId: MSXUserInfoManager().userId,
            positionSide: orderM.positionSide)
        .then((value) {
      if (mounted) {
        XCMToast.success(context.l10n().jc_operation_successful);
      }
    });
  }

  // 请求市价全平
  void _fetchCloseAll(MSXFuturesLeaderOrderModel orderM) {
    final symbolM = MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: orderM.symbolName);
    final quantity = orderM.positionSize.decimal;
    if (!MSXFuturesOrderQuantity.isValid(quantity, minQty: symbolM.minQty.decimal)) {
      XCMToast.error(MSXFuturesQuantityText.error(context, symbolM, quantity));
      return;
    }
    final isLeader = isLeaderFromleaderApplyState();
    _apiServer!
        .closeCopyTrade(
            isLeader: isLeader,
            origQty: orderM.positionSize.toString(),
            symbol: orderM.symbolName,
            accountId: MSXUserInfoManager().userId,
            positionSide: orderM.positionSide)
        .then((value) {
      if (mounted) {
        XCMToast.success(context.l10n().jc_operation_successful);
      }
    });
  }
}
