import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';

class MSXJCOpenOrdersTitleView extends ConsumerStatefulWidget {
  const MSXJCOpenOrdersTitleView({
    super.key,
    required this.coinType,
    required this.tabType,
    required this.sortButtonBlock,
    required this.cancelAllBlock,
  });

  // 币种
  final MSXKlineMarketType coinType;
  // 委托类型
  final MSXFuturesEntrustTabType tabType;
  // 撤销订单
  final Function(MSXFuturesEntrustTabType?) sortButtonBlock;
  // 撤销全部
  final GestureTapCallback cancelAllBlock;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCOpenOrdersTitleViewState();
  }
}

class MSX_JCOpenOrdersTitleViewState extends ConsumerState<MSXJCOpenOrdersTitleView> {
  // 币种
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 滚动控制器
  ScrollController? _scrollController;
  // 订单类型
  MSXFuturesEntrustTabType? _tabType;
  // 隐藏撤销按钮
  bool _isHideCancel = true;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _initData();
  }

  void _initData() {
    _tabType = widget.tabType;
    _scrollController = ScrollController();
  }

  void _addListen() {
    // 限价市价
    ref.listen(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allLimitMarketEntrustList), (previous, next) {
      setState(() {});
    });
    // 止盈止损
    ref.listen(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allStopPLEntrustList), (previous, next) {
      setState(() {});
    });
    // 计划委托
    ref.listen(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allPlanEntrustList), (previous, next) {
      setState(() {});
    });
    // 跟踪委托
    ref.listen(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allTrackOrdersList), (previous, next) {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    _addListen();
    return Column(
      children: [
        _sortView(),
        _hideCancelLayout(),
      ],
    );
  }

  /// 当前合约交易对
  MSXFuturesSymbolModel get currentTradeSymbol =>
      ref.watch(futuresStateProvider(type: _coinType).select((v) => v.symbolM));

  /// 是否隐藏其他合约
  bool get isHideOther => ref.watch(hideOtherSymbolProvider);

  /// 过滤委托数量 是否勾选隐藏其他合约
  int filterCount({required List list}) {
    return list.where((value) {
      if (isHideOther) {
        return value.symbol.toLowerCase() ==
            currentTradeSymbol.symbol.toLowerCase();
      } else {
        return true;
      }
    }).length;
  }

  Widget _sortView() {
    // 委托列表
    final limitList = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.allLimitMarketEntrustList));
    // 止盈止损
    final stopList = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.allStopPLEntrustList));
    // 计划委托
    final planList = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.allPlanEntrustList));
    // 跟踪委托
    final trackingList = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.allTrackOrdersList));

    /// 限价|市价(2)
    final currentLimit = context.l10n().futures_current_limit;

    /// 止盈止损
    final futuresTpSl = context.l10n().futures_tp_sl;

    /// 计划委托
    final futuresTrigger = context.l10n().futures_trigger;

    /// 跟踪委托
    final trackingOrders = context.l10n().futures_tracking;
    List<int> countList = [
      filterCount(list: limitList),
      filterCount(list: stopList),
      filterCount(list: planList),
      filterCount(list: trackingList),
    ];
    List<int> allCountList = [
      limitList.length,
      stopList.length,
      planList.length,
      trackingList.length,
    ];
    // 标题
    List<String> titles = [
      currentLimit,
      futuresTpSl,
      futuresTrigger,
      trackingOrders
    ];
    //
    List<Widget> buttons = [];
    buttons.add(const SizedBox(width: 16,));
    for (var i = 0; i < titles.length; i++) {
      final title = "${titles[i]}(${countList[i]})";
      buttons.add(_sortButton(title, i, i == _tabType!.number));
      if (i == _tabType!.number) {
        _isHideCancel = allCountList[i] == 0;
      }
    }
    buttons.add(const SizedBox(width: 16,));
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(vertical: 10),
      alignment: Alignment.center,
      child: CustomScrollView(
        scrollDirection: Axis.horizontal,
        controller: _scrollController,
        slivers: [
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return buttons[index];
              },
              childCount: buttons.length,
            ),
          ),
        ],
      ),
    );
  }

  // 隐藏其他
  Widget _hideCancelLayout() {
    final isHide = ref.watch(hideOtherSymbolProvider);
    return Container(
      height: 40,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.cvColors().inputBackground))),
      child: Row(
        children: [
          Expanded(
            child: MSXCheckboxView(
              value: isHide,
              paddingTop: 0,
              title: context.l10n().futures_hidden_contract_other,
              size: 12,
              titleFlexible: true,
              textStyle: context.cvColors().textFirst.s12W400,
              onChanged: (value) {
                ref
                    .read(hideOtherSymbolProvider.notifier)
                    .update((state) => !state);
              },
            ),
          ),
          const SizedBox(width: 20,),
          _isHideCancel == false
              ? InkWell(
                  onTap: () {
                    // 撤销全部
                    if (!isHideOther) {
                      widget.cancelAllBlock();
                    } else {
                      XCMToast.warning(context.l10n().futures_cancel_all_entrust_unavailable_tips);
                    }
                  },
            child: listRightBtn(
                    context,
                    title: context.l10n().spot_cancel_all,
                    textColor: isHideOther
                        ? context.cvColors().textDisable
                        : context.cvColors().textFirst,
                  ),
                )
              : const SizedBox(),
        ],
      ),
    );
  }

  Widget _sortButton(title, index, isSelected) {
    final bgColor =
        isSelected ? context.cvColors().bgThird : Colors.transparent;
    final textColor = isSelected
        ? context.cvColors().textFirst
        : context.cvColors().blackWhiteA40;
    final marginLeft = index == 0
        ? const EdgeInsets.only(left: 0)
        : const EdgeInsets.only(left: 4);
    final fontWeight = isSelected ? FontWeight.w500 : FontWeight.w400;
    return InkWell(
      onTap: () {
        _tabType = MSXFuturesEntrustTabType.fromInt(index);
        widget.sortButtonBlock.call(_tabType);
        if (_tabType == MSXFuturesEntrustTabType.tracking) {
          // 滚动到最右边
          _scrollController!.jumpTo(
            _scrollController!.position.maxScrollExtent,
          );
        } else if (_tabType == MSXFuturesEntrustTabType.limit) {
          // 滚动到最左边
          _scrollController!.jumpTo(0.0);
        }
      },
      child: Container(
        height: 20,
        margin: marginLeft,
        padding: const EdgeInsets.symmetric(vertical:3, horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: bgColor,
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: context.font11().copyWith(
                color: textColor,
                fontWeight: fontWeight,
              ),
        ),
      ),
    );
  }
}
