// ignore_for_file: file_names
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_setting_dialog_mixin.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_stopPL_valid.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';

/// 下单区止盈止损设置的弹窗
Future<void> showStopPLSettingDialog({required BuildContext context, required MSXKlineMarketType coinType}) async {
  // 打开前按当前币对读取 RWA 时段，让休市状态直接初始化止盈止损表单的限价锁定。
  final container = ProviderScope.containerOf(context, listen: false);
  final state = container.read(futuresStateProvider(type: coinType));
  final limitOnly = await loadRwaFuturesLimitOnly(context,
      market: coinType,
      symbols: [MSXFuturesDataCenter.getSymbolModel(
          coinType: coinType, symbol: state.symbolM.symbol)]);
  if (limitOnly == null || !context.mounted) return;
  MSXUserBehaviorTracker().trackPageView('合约交易页面设置止盈止损弹框', isDialog: true);
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      enableDrag: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) => PopScope(
            canPop: true,
            child: MSX_FuturesStopPLSettingsDialog(
                coinType: coinType, limitOnly: limitOnly),
            onPopInvokedWithResult: (didPop, result) {},
          )).then((onValue) {});
}

class MSX_FuturesStopPLSettingsDialog extends ConsumerStatefulWidget {
  const MSX_FuturesStopPLSettingsDialog({super.key, required this.coinType, this.limitOnly = false});
  final MSXKlineMarketType coinType;
  final bool limitOnly;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesStopPLSettingsDialogState();
}

class MSX_FuturesStopPLSettingsDialogState extends ConsumerState<MSX_FuturesStopPLSettingsDialog>
    with SingleTickerProviderStateMixin, MSXStopPLSettingMixin {
  late TabController _tabController;
  late Widget _formBody;
  int _tabIndex = 0;

  MSXKlineMarketType get _coinType => widget.coinType;

  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: _coinType));
  }

  MSXFuturesStopPLState get _stopPL {
    return ref
        .read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order));
  }

  late MSXFuturesStopPLState _oldStopPLState;

  void _updateTabIndex(int index) {
    ref
        .read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order)
            .notifier)
        .update((s) {
      final state = MSXFuturesStopPLState.init().copyWith(
        isBuyLong: index == 0,
        lTriggerNormalPrice: s.lTriggerNormalPrice,
        pTriggerNormalPrice: s.pTriggerNormalPrice,
      );
      return state;
    });
    setState(() {
      _tabIndex = index;
      _tabController.index = index;
      _formBody = _getFormBody();
    });
  }

  Widget _getFormBody() {
    return MSXFuturesStopPLSettingsFormWidget(
      key: GlobalKey(),
      coinType: _coinType,
      tabType: MSXFuturesStopPLSettingsTabType.order,
      forceLimitOnly: widget.limitOnly,
    );
  }

  bool _validateRules() {
    final res = MSXFuturesStopPLValid.validRules(
      context,
      coinType: _coinType,
      stopPL: _stopPL,
      isBuyLong: _stopPL.isBuyLong,
      isHigh: true,
    );
    return res;
  }

  @override
  void initState() {
    super.initState();
    _oldStopPLState = _stopPL.copyWith();
    _tabController = TabController(length: 2, vsync: this);
    _tabIndex = _stopPL.isBuyLong ? 0 : 1;
    _tabController.index = _tabIndex;
    _formBody = _getFormBody();
    onInit();
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double buttonWidth = screenWidth - 16 * 2;
    return animatedContainer(
        child: GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: SafeArea(
        child: Container(
          padding: EdgeInsets.fromLTRB(0, 0, 0, kJCScreenUtil.sheetBottomPadding),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _topWidget(),
              Expanded(
                  child: Container(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: _body(),
              )),
              InkWell(
                onTap: () {
                  eventBus.fire(MSXFuturesStopPLConfirmEvent());
                  MSXUserBehaviorTracker().trackButtonClick('合约设置止盈止损弹框确认按钮点击',
                      screenName: '设置止盈止损弹出框');
                  if (_validateRules()) {
                    ref
                        .read(stopPLProvider(
                                coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order)
                            .notifier)
                        .update((s) => s.copyWith(
                              isHighSettings: true,
                              lTriggerNormalPrice: "",
                              pTriggerNormalPrice: "",
                            ));
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  }
                },
                child: Container(
                  margin: const EdgeInsets.only(top: 15, bottom: 0),
                  width: buttonWidth,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgInversePrimary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    context.l10n().confirm,
                    style: context.cvColors().textInverseMain.s16W500,
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    ));
  }

  Widget _body() {
    return NestedScrollView(
      controller: scrollController,
      floatHeaderSlivers: true,
      headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
        // 返回一个 Sliver 数组给外部可滚动组件。
        return [
          SliverToBoxAdapter(child: _headerWidget()),
          // SliverToBoxAdapter(
          //     child: Container(
          //   height: 6,
          //   color: context.cvColors().bgInputBoxBg,
          // )),
          SliverPersistentHeader(
            pinned: true,
            delegate: MSXStickyWidgetDelegate(child: _getTabHeaderWidget()),
          ),
        ];
      },
      body: Container(
        color: context.cvColors().bgFirst,
        child: _formBody,
      ),
    );
  }

  /// 买入开多 - 卖出开空 老ui
  PreferredSizeWidget _getTabHeaderWidget2() {
    return PreferredSize(
        preferredSize: const Size.fromHeight(36 + 12 + 12),
        child: Container(
            color: context.cvColors().bgFirst,
            padding: const EdgeInsets.only(left: 16, top: 12, right: 16, bottom: 12),
            child: CustomSlidingSegmentedControl<int>(
              height: 36,
              isStretch: true,
              initialValue: _tabIndex,
              children: {
                0: Text(context.l10n().futures_buy_open_long,
                    style: context.font14().medium().copyWith(
                        color: _tabIndex == 0
                            ? context.cvColors().textWhite
                            : context.cvColors().textThird)),
                1: Text(context.l10n().futures_sell_open_short,
                    style: context.font14().medium().copyWith(
                        color: _tabIndex == 0
                            ? context.cvColors().textThird
                            : context.cvColors().textWhite)),
              },
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: context.cvColors().bgSecond,
              ),
              thumbDecoration: BoxDecoration(
                color: _tabIndex == 0 ? context.cvColors().positive : context.cvColors().negative,
                borderRadius: BorderRadius.circular(18),
              ),
              onValueChanged: (v) {
                _updateTabIndex(v);
              },
            )));
  }

  /// 买入开多 - 卖出开空 心ui
  PreferredSizeWidget _getTabHeaderWidget() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(42),
      child: DefaultTabController(
        length: 2,
        initialIndex: _tabIndex,
        child:Container(
          color: context.cvColors().bgFirst,
          width: double.infinity,
          child:Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TabBar(
                dividerHeight: 0,
                isScrollable:true,
                tabAlignment: TabAlignment.start,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                indicator: const MSXJCCustomIndicator(),
                labelColor: context.cvColors().textFirst,
                unselectedLabelColor: context.cvColors().textThird,
                labelStyle: context.font14().medium(),
                unselectedLabelStyle: context.font14().medium(),
                tabs: [
                  Tab(
                    text: context.l10n().futures_buy_open_long,
                    height: 36,
                  ),
                  Tab(
                    text: context.l10n().futures_sell_open_short,
                    height: 36,
                  ),
                ],
                labelPadding:  const EdgeInsets.fromLTRB(15, 0, 0, 0),
                onTap: (index) {
                  if (index != _tabIndex) {
                    _updateTabIndex(index);
                  }
                },
              ),
              Container(height: 0.5,color: context.cvColors().devideThiredLine,)
            ],
          )

        ),
      ),
    );
  }

  Widget _topWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
      child: MSXCommonDialogHeaderWidget(
        title: context.l10n().futures_set_profit_loss,
        isShowCloseBtn: false,
        titleOnLeft: true,
        closeBtnCallBack: () {
          ref
              .read(stopPLProvider(
                      coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order)
                  .notifier)
              .update((state) => _oldStopPLState);
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
      ),
    );
    // return Container(
    //   padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
    //   child: Row(
    //     children: [
    //       Expanded(
    //           child: Text(
    //         context.l10n().futures_set_profit_loss,
    //         style: TextStyle(
    //             fontSize: 17,
    //             fontWeight: FontWeight.w600,
    //             color: context.cvColors().textFirst),
    //       )),
    //       InkWell(
    //         onTap: () {
    //           ref
    //               .read(stopPLProvider(
    //                       coinType: _coinType,
    //                       stopPLType: MSXFuturesStopPLSettingsTabType.order)
    //                   .notifier)
    //               .update((state) => _oldStopPLState);
    //           if (Navigator.of(context).canPop()) {
    //             Navigator.of(context).pop();
    //           }
    //         },
    //         child: Image.asset(
    //             width: 20,
    //             height: 20,
    //             context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
    //       ),
    //     ],
    //   ),
    // );
  }

  Widget _headerWidget() {
    // 最新价与盘口共享最近成交优先、ticker 回退的来源。
    final latestPrice =
        ref.watch(futuresStateProvider(type: _coinType).select((value) => value.latestTradeOrTickerPrice));
    final markPriceM =
        ref.watch(futuresStateProvider(type: _coinType).select((value) => value.markPriceM));
    final symbolM =
        ref.watch(futuresStateProvider(type: _coinType).select((value) => value.symbolM));
    final longshortType = _tabIndex == 0 ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    final lever = ref.read(futuresStateProvider(type: _coinType)).getLeverage(longshortType);
    final leverType = ref.read(futuresStateProvider(type: _coinType)).getLeverType(longshortType);

    final digits = symbolM.pricePrecision;
    final newestPrice = latestPrice.isEmpty ? '--' : latestPrice.decimal.formatString(digits: digits);
    final markPrice = markPriceM.p.decimal.formatString(digits: digits);
    final newestPriceText = "$newestPrice ${symbolM.priceUnit}";
    final markPriceText = "$markPrice ${symbolM.priceUnit}";
    final leverTypeText = leverType == MSXLeverageType.ISOLATED
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;
    // 触发价格
    final triggerPrice = _futuresState.triggerPriceInputValue.decimal.formatString(digits: digits);
    final triggerPriceText = "$triggerPrice ${symbolM.priceUnit}";
    // 委托价格
    final orderType =
        ref.read(futuresStateProvider(type: _coinType).select((value) => value.orderType));
    final inputPrice =
        _futuresState.priceInputValue.decimal.formatString(digits: symbolM.pricePrecision);
    var inputPriceText = (orderType == MSXFuturesOrderType.MARKET)
        ? context.l10n().market_price
        : "$inputPrice ${symbolM.priceUnit}";
    if (orderType == MSXFuturesOrderType.TRIGGER && _futuresState.isPlanMarketPrice) {
      inputPriceText = context.l10n().market_price;
    }

    // final lTextStyle = TextStyle(
    //   fontSize: 13,
    //   color: context.cvColors().textDisable,
    //   fontWeight: FontWeight.w400,
    // );
    final lTextStyle = context
        .font12()
        .copyWith(fontWeight: FontWeight.w400, height: 1.3, color: context.cvColors().textThird);
    final rTextStyle = context
        .font12()
        .copyWith(fontWeight: FontWeight.w400, height: 1.3, color: context.cvColors().textFirst);

    // String singleShowName = symbolM.singleShowName(context);
    String singleOnlyName = symbolM.singleOnlyName(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Column(
        children: [
          /// 币对名
          MSXJCFuturesSymbolNameWidget(
            coinType: _coinType,
            singleShowName: singleOnlyName,
            futureType: symbolM.futureType(context),
            direction: longshortType,
            leverTypeText: "$leverTypeText ${lever}X",
          ),

          /// 标记价格
          Container(
            margin: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Text(context.l10n().futures_mark_price, style: lTextStyle),
                const Spacer(),
                Text(markPriceText, style: rTextStyle),
              ],
            ),
          ),

          /// 最新价格
          Container(
            margin: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Text(context.l10n().jc_last_price, style: lTextStyle),
                const Spacer(),
                Text(newestPriceText, style: rTextStyle),
              ],
            ),
          ),

          /// 触发价格
          if (orderType == MSXFuturesOrderType.TRIGGER)
            Container(
              margin: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Text(context.l10n().jc_trigger_price, style: lTextStyle),
                  const Spacer(),
                  Text(triggerPriceText, style: rTextStyle),
                ],
              ),
            ),
          // 委托价格
          Container(
            margin: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Text(context.l10n().jc_order_price, style: lTextStyle),
                const Spacer(),
                Text(inputPriceText, style: rTextStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
