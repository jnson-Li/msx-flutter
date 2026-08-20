import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';

import 'package:msx/msx_futures/msx_math/msx_futures_liquidate_price_math.dart';

class MSXJCFuturesBuySellButtonWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesBuySellButtonWidget({
    super.key,
    required this.addOrderCallback,
  });

  /// 买入开多 卖出开空 的按钮点击
  final Function(bool isBuy) addOrderCallback;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesBuySellButtonWidgetState();
  }
}

class MSXJCFuturesBuySellButtonWidgetState extends ConsumerState<MSXJCFuturesBuySellButtonWidget>
    with LifecycleAware, LifecycleMixin {
  ///
  MSXKlineMarketType get _coinType {
    return MSXJCHomeFuturesPageState.of(context)?.coinType ?? MSXKlineMarketType.uType;
  }

  ///
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }

  /// 可开多
  String _longMaxText = "--";

  /// 可开多 保证金
  String _longCostText = "--";

  /// 可开空
  String _shortMaxText = "--";

  /// 可开空 保证金
  String _shortCostText = "--";

  /// 可平空
  String _closeLongText = "--";

  /// 可平多
  String _closeShortText = "--";

  // 开多预估强平价
  String _longLiqPriceText = "--";

  // 开多预估强平价
  String _shortLiqPriceText = "--";

  // 滑竿的值
  late int _sliderValue = 0;

  @override
  void onLifecycleEvent(LifecycleEvent event) {}

  void _refreshData({int milliseconds = 250}) {
    EasyThrottle.throttle(kFuturesBuySellWidgetRefreshData, Duration(milliseconds: milliseconds),
        () {
      _refreshData2();
    });
  }

  void _refreshData2() {
    if (currentLifecycleState == LifecycleEvent.invisible) {
      return;
    }
    if (!mounted) {
      return;
    }
    try {
      final state = ref.read(futuresStateProvider(type: _coinType));
      final symbolM = state.symbolM;
      final amountsUnit = _coinType.amountsUnit(ref: ref);
      final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: symbolM);
      final costF = symbolM.coinPrecision;
      final longMath = state.getMath(MSXLongShortDirection.LONG);
      final shortMath = state.getMath(MSXLongShortDirection.SHORT);
      final longMax =
          state.getShowAmounts(longMath.openLongAmounts().toBigInt(), isLong: true).decimal;
      final longCost = longMath.openLongMargins().ceil(scale: costF);
      final shortMax =
          state.getShowAmounts(shortMath.openShortAmounts().toBigInt(), isLong: false).decimal;
      final shortCost = shortMath.openShortMargins().ceil(scale: costF);
      final closeLong = state.unitType == MSXUnitType.costValue
          ? longMath.longPosition.isolatedMargin.decimal
          : state.getShowAmounts(longMath.closeLongAmounts().toBigInt(), isLong: true).decimal;
      final closeShort = state.unitType == MSXUnitType.costValue
          ? shortMath.shortPosition.isolatedMargin.decimal
          : state.getShowAmounts(shortMath.closeShortAmounts().toBigInt(), isLong: false).decimal;

      // 计算预估强平价格
      final longPosition = MSXFuturesDataCenter.getPositionModel(
          coinType: _coinType, longshortType: MSXLongShortDirection.LONG, symbol: symbolM.symbol);
      final longLiqMath = MSXFuturesLiquidatePriceMath(
          coinType: _coinType,
          longShortType: MSXLongShortDirection.LONG,
          symbolM: symbolM,
          position: longPosition,
          costMargin: longCost);
      final longLiqPrice =
          state.countInputValue.decimal > longMax ? "--" : longLiqMath.mathLiquidatePrice();
      ref.read(longLiqPriceProvider.notifier).update((state) => longLiqPrice);

      final shortPosition = MSXFuturesDataCenter.getPositionModel(
          coinType: _coinType, longshortType: MSXLongShortDirection.SHORT, symbol: symbolM.symbol);
      final shortLiqMath = MSXFuturesLiquidatePriceMath(
          coinType: _coinType,
          longShortType: MSXLongShortDirection.SHORT,
          symbolM: symbolM,
          position: shortPosition,
          costMargin: shortCost);
      final shortLiqPrice =
          state.countInputValue.decimal > shortMax ? "--" : shortLiqMath.mathLiquidatePrice();
      ref.read(shortLiqPriceProvider.notifier).update((state) => shortLiqPrice);

      if (mounted) {
        setState(() {
          _longLiqPriceText = "$longLiqPrice ${symbolM.priceUnit}";
          _longMaxText =
              "${longMax.formatString(digits: maxF, mode: MSXRoundingMode.floor)} $amountsUnit";
          _longCostText =
              "${longCost.formatString(digits: costF, mode: MSXRoundingMode.ceil)} ${symbolM.coinUnit}";

          _shortLiqPriceText = "$shortLiqPrice ${symbolM.priceUnit}";
          _shortMaxText =
              "${shortMax.formatString(digits: maxF, mode: MSXRoundingMode.floor)} $amountsUnit";
          _shortCostText =
              "${shortCost.formatString(digits: costF, mode: MSXRoundingMode.ceil)} ${symbolM.coinUnit}";

          final closeMode =
              state.unitType == MSXUnitType.costValue ? MSXRoundingMode.ceil : MSXRoundingMode.floor;
          _closeLongText = "${closeLong.formatString(digits: maxF, mode: closeMode)} $amountsUnit";
          _closeShortText =
              "${closeShort.formatString(digits: maxF, mode: closeMode)} $amountsUnit";
        });
      }
    } catch (e, stackTrace) {
      // 如果出错，不执行任何操作，避免崩溃
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!mounted) {
      return const SizedBox.shrink();
    }

    try {
      ref.listen(futuresStateProvider(type: _coinType).select((value) => value.orderType),
          (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
      ref.listen(futuresStateProvider(type: _coinType).select((value) => value.symbolM),
          (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
      ref.listen(futuresStateProvider(type: _coinType).select((value) => value.balanceM),
          (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
      ref.listen<MSXUnitType>(futuresStateProvider(type: _coinType).select((value) => value.unitType),
          (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
      ref.listen<MSXFuturesTickertModel>(
          futuresStateProvider(type: _coinType).select((value) => value.tickerM), (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
      ref.listen<bool>(
          futuresStateProvider(type: _coinType).select((value) => value.isPlanMarketPrice),
          (previous, next) {
        if (mounted) {
          _refreshData();
        }
      });
      ref.listen<String>(
          futuresStateProvider(type: _coinType).select((value) => value.priceInputValue),
          (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
      ref.listen<String>(
          futuresStateProvider(type: _coinType).select((value) => value.countInputValue),
          (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
      ref.listen<int>(futuresStateProvider(type: _coinType).select((value) => value.sliderValue),
          (previous, next) {
        if (mounted) {
          _sliderValue = next;
          _refreshData2();
        }
      });
      ref.listen(futuresStateProvider(type: _coinType).select((value) => value.allPositionList),
          (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
      ref.listen(futuresStateProvider(type: _coinType).select((value) => value.allLeverList),
          (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
    } catch (e, stackTrace) {
      // 如果出错，返回一个空的widget，避免崩溃
      return const SizedBox.shrink();
    }

    return _getBuySellButtonWidget();
  }

  // 买入开多 卖出开空 按钮
  Widget _getBuySellButtonWidget() {
    final orderType =
        ref.read(futuresStateProvider(type: _coinType).select((value) => value.orderType));
    return Column(
      children: [
        _getOneButtonWidget(true, _longMaxText, _longCostText, _longLiqPriceText),
        const SizedBox(height: 12),
        _getOneButtonWidget(false, _shortMaxText, _shortCostText, _shortLiqPriceText),
        orderType == MSXFuturesOrderType.LIMIT ? _timeOfTakingEffect() : const SizedBox(),
      ],
    );
  }

  // 获取一个button视图
  Widget _getOneButtonWidget(isBuyKaiduo, kaiduoValue, marginVaule, liquidatePrice) {
    final orderSide = ref.read(futuresStateProvider(type: _coinType)).orderSide;
    final isCanPlaceOrder = ref.read(futuresStateProvider(type: _coinType)).isCanPlaceOrder;
    String buttonTitle = "";
    String firstTitle = "";
    Color buttonColor;
    List<Widget> children = [];
    TextStyle titleStyle = context.cvColors().textThird.s12W400;
    TextStyle titleStyleOnTap = context.cvColors().textThird.s12W400;
    TextStyle valueStyle = context.cvColors().textFirst.s12W400;
    bool isShowLiquidatePrice =
        ref.read(futuresStateProvider(type: _coinType)).isShowLiquidatePrice();
    // if (isShowLiquidatePrice) {
    // }
    children.add(
      /// 预估强评价
      Visibility(
        visible: isShowLiquidatePrice,
        child: MSXJCTitleValueRowWidget(
          title: context.l10n().liquidate_price,
          titleStyle: titleStyle,
          valueStyle: valueStyle,
          value: liquidatePrice,
        ),
      ),
    );
    if (orderSide == MSXPositionDirection.OPEN) {
      // 开仓
      if (isBuyKaiduo) {
        // 买入开多
        buttonTitle = MSXUserInfoManager().isLogin()
            ? context.l10n().futures_buy_open_long
            : context.l10n().login;
        buttonColor =
            isCanPlaceOrder ? context.cvColors().positive : context.cvColors().positiveA40;

        /// 可开多
        firstTitle = context.l10n().futures_max;
      } else {
        // 卖出开空
        buttonTitle = MSXUserInfoManager().isLogin()
            ? context.l10n().futures_sell_open_short
            : context.l10n().login;
        buttonColor =
            isCanPlaceOrder ? context.cvColors().negative : context.cvColors().negativeA40;

        /// 可开空
        firstTitle = context.l10n().futures_empty;
      }
      children.add(
        /// 可开多 && 可开空
        MSXJCTitleValueRowWidget(
          title: firstTitle,
          titleStyle: titleStyle,
          valueStyle: valueStyle,
          marginTop: isShowLiquidatePrice == true ? 4 : 0,
          value: MSXUserInfoManager().isLogin() ? kaiduoValue : "--",
        ),
      );
      children.add(
        /// 保证金
        MSXJCTitleValueRowWidget(
          title: context.l10n().futures_margin,
          titleStyle: titleStyleOnTap,
          valueStyle: valueStyle,
          value: MSXUserInfoManager().isLogin() ? marginVaule : "--",
          marginTop: 4,
          titleClickCallBack: () {
            showCommonTipsBottomSheetDialog(context,
                title: context.l10n().futures_margin,
                content: context.l10n().futures_open_cost_tips);
          },
        ),
      );
      children.add(
        /// 按钮
        _oneButtonWidget(
            buttonTitle: buttonTitle, buttonColor: buttonColor, isBuyKaiduo: isBuyKaiduo),
      );
    } else {
      // 平仓
      if (isBuyKaiduo) {
        // 买入平空
        buttonTitle = MSXUserInfoManager().isLogin()
            ? context.l10n().futures_buy_close_short
            : context.l10n().login;
        buttonColor =
            isCanPlaceOrder ? context.cvColors().positive : context.cvColors().positiveA40;

        /// 可平空
        firstTitle = context.l10n().futures_to_short;
      } else {
        // 卖出平多
        buttonTitle = MSXUserInfoManager().isLogin()
            ? context.l10n().futures_sell_close_long
            : context.l10n().login;
        buttonColor =
            isCanPlaceOrder ? context.cvColors().negative : context.cvColors().negativeA40;

        /// 可平多
        firstTitle = context.l10n().futures_to_long;
      }
      children.add(
        /// 可平空 && 可平多
        MSXJCTitleValueRowWidget(
            title: firstTitle,
            titleStyle: titleStyle,
            valueStyle: valueStyle,
            value: isBuyKaiduo ? _closeShortText : _closeLongText),
      );
      children.add(
        /// 按钮
        _oneButtonWidget(
            buttonTitle: buttonTitle, buttonColor: buttonColor, isBuyKaiduo: isBuyKaiduo),
      );
    }

    return Column(
      children: children,
    );
  }

  Widget _oneButtonWidget({
    required String buttonTitle,
    required Color buttonColor,
    required bool isBuyKaiduo,
  }) {
    final orderSide = ref.read(futuresStateProvider(type: _coinType)).orderSide;
    final isCanPlaceOrder = ref.read(futuresStateProvider(type: _coinType)).isCanPlaceOrder;
    // ref.watch(futuresStateProvider(type: _coinType).select((v) => v.countInputValue));
    final state = ref.read(futuresStateProvider(type: _coinType));
    MSXLongShortDirection longshortType;
    if (orderSide == MSXPositionDirection.OPEN) {
      longshortType = isBuyKaiduo ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    } else {
      //平仓
      longshortType = isBuyKaiduo ? MSXLongShortDirection.SHORT : MSXLongShortDirection.LONG;
    }
    final showCount = state.getFinalOrderCount(longshortType);
    final counUnit = _coinType.amountsUnit(ref: ref);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: () {
          //防止抖动连点
          EasyThrottle.throttle(kThrottleFuturesOrderButtonClick, const Duration(milliseconds: 500),
              () {
            if (MSXUserInfoManager().isLogin()) {
              if (isCanPlaceOrder == false) {
                return;
              }
              widget.addOrderCallback(isBuyKaiduo);
            } else {
              pushToLogin();
            }
          });
        },
        child: Container(
            height: 35,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: buttonColor, borderRadius: BorderRadius.circular(6)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  MSXUserInfoManager().isLogin() ? buttonTitle : context.l10n().login,
                  style: context.cvColors().white.s12W500.copyWith(height: 16 / 12),
                ),
                Visibility(
                  visible: _sliderValue > 0 && showCount.decimal > 0.decimal,
                  child: Text("≈$showCount $counUnit", style: context.cvColors().white.s10W400),
                ),
              ],
            )),
      ),
    );
  }

  // 生效时间
  Widget _timeOfTakingEffect() {
    final strategyType =
        ref.read(futuresStateProvider(type: _coinType).select((value) => value.strategyType));
    return Container(
      padding: const EdgeInsets.only(top: 10),
      alignment: Alignment.bottomLeft,
      child: Row(
        children: [
          Text(
            // 生效时间
            context.l10n().futures_tif,
            style: context.cvColors().textThird.s12W400,
          ),
          Expanded(child: Container()),
          InkWell(
            onTap: () {
              /// 订单执行策略
              strategyBtnAction();
            },
            child: Container(
              alignment: Alignment.centerRight,
              child: Row(
                children: [
                  Text(
                    strategyType.title,
                    style: context.cvColors().textFirst.s12W400,
                  ),
                  Container(
                    margin: const EdgeInsets.only(left: 4, right: 0),
                    child: context.walletDropDownImage(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 订单执行策略
  void strategyBtnAction() {
    MSXJCAllCoinStrategyType strategyType =
        ref.read(futuresStateProvider(type: _coinType).select((value) => value.strategyType));
    late List<String> depthChooseList = [
      MSXJCAllCoinStrategyType.gtc.intro(context),
      MSXJCAllCoinStrategyType.ioc.intro(context),
      MSXJCAllCoinStrategyType.foc.intro(context)
    ];
    showItemChooseDialog(
      context,
      list: depthChooseList,
      title: context.l10n().futures_time_in_force,
      selectedIndex: strategyType.value,
    ).then((value) {
      setState(() {
        int index = value["index"];
        strategyType = MSXJCAllCoinStrategyType.fromInt(index) ?? MSXJCAllCoinStrategyType.gtc;
        _stateNotifier.updateStrategyType(strategyType);
      });
    });
  }
}
