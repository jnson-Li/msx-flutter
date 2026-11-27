import 'package:msx/msx_home_futures/msx_widgets/msx_futures_margin_format.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_market_order_preflight.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_session_state.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_max_refresh_provider.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';

import 'package:msx/msx_futures/msx_math/msx_futures_liquidate_price_math.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_open_max_diagnostics.dart';

class MSXJCFuturesBuySellButtonWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesBuySellButtonWidget({
    super.key,
    required this.addOrderCallback,
  });

  static const buyButtonKey = ValueKey('futures-order-buy-button');
  static const sellButtonKey = ValueKey('futures-order-sell-button');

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
      // Max 的展示精度需覆盖最小数量，不能只按面值为 1 推导出零位小数。
      final maxDisplayPrecision = MSXUnitConverter.maxDisplayPrecision(
          unitType: state.unitType, symbol: symbolM, unitPrecision: maxF);
      final costF = symbolM.coinPrecision;
      final longMath = state.getMath(MSXLongShortDirection.LONG);
      final shortMath = state.getMath(MSXLongShortDirection.SHORT);
      final longMaxZhang = longMath.openLongDisplayAmounts();
      final longMax = state.getShowDecimalAmounts(longMaxZhang, isLong: true).decimal;
      final longCost = longMath.openLongMargins().ceil(scale: costF);
      final shortMaxZhang = shortMath.openShortDisplayAmounts();
      final shortMax = state.getShowDecimalAmounts(shortMaxZhang, isLong: false).decimal;
      final shortCost = shortMath.openShortMargins().ceil(scale: costF);
      // Max 展示若对应小数张，记录显示值与整数张可提交上限的差异。
      final longWholeZhang = Decimal.fromBigInt(longMaxZhang.toBigInt());
      if (longMaxZhang != longWholeZhang) {
        MSXFuturesOpenMaxDiagnostics.log(
          key: '${symbolM.symbol}:LONG:display-unit',
          message: 'stage=display-unit unit=$amountsUnit displayedMax=$longMax '
              'displayedContracts=$longMaxZhang wholeContractMax=$longWholeZhang '
              'contractSize=${symbolM.contractSize} minQty=${symbolM.minQty}',
        );
      }
      final shortWholeZhang = Decimal.fromBigInt(shortMaxZhang.toBigInt());
      if (shortMaxZhang != shortWholeZhang) {
        MSXFuturesOpenMaxDiagnostics.log(
          key: '${symbolM.symbol}:SHORT:display-unit',
          message: 'stage=display-unit unit=$amountsUnit displayedMax=$shortMax '
              'displayedContracts=$shortMaxZhang wholeContractMax=$shortWholeZhang '
              'contractSize=${symbolM.contractSize} minQty=${symbolM.minQty}',
        );
      }
      // 可平展示从扣除挂单后的真实张数换算，成本与输入换算保持同一口径。
      final closeLong = state.getShowDecimalAmounts(
          longMath.closeLongAmounts(), isLong: true).decimal;
      final closeShort = state.getShowDecimalAmounts(
          shortMath.closeShortAmounts(), isLong: false).decimal;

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
              "${longMax.formatString(digits: maxDisplayPrecision, mode: MSXRoundingMode.floor)} $amountsUnit";
          _longCostText =
              "${formatFuturesMargin(longCost, precision: costF)} ${symbolM.coinUnit}";

          _shortLiqPriceText = "$shortLiqPrice ${symbolM.priceUnit}";
          _shortMaxText =
              "${shortMax.formatString(digits: maxDisplayPrecision, mode: MSXRoundingMode.floor)} $amountsUnit";
          _shortCostText =
              "${formatFuturesMargin(shortCost, precision: costF)} ${symbolM.coinUnit}";

          final closeMode =
              state.unitType == MSXUnitType.costValue ? MSXRoundingMode.ceil : MSXRoundingMode.floor;
          _closeLongText = "${closeLong.formatString(digits: maxDisplayPrecision, mode: closeMode)} $amountsUnit";
          _closeShortText =
              "${closeShort.formatString(digits: maxDisplayPrecision, mode: closeMode)} $amountsUnit";
        });
      }
    } catch (e) {
      logger.e('合约 Max 数量刷新失败，异常类型: ${e.runtimeType}');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!mounted) {
      return const SizedBox.shrink();
    }

    try {
      ref.listen(futuresMaxRefreshProvider(_coinType), (previous, next) {
        if (mounted) {
          _refreshData2();
        }
      });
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
      ref.listen<String>(
          futuresStateProvider(type: _coinType)
              .select((value) => value.latestTradeOrTickerPrice),
          (previous, next) {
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
    } catch (e) {
      logger.e('合约下单按钮监听初始化失败，异常类型: ${e.runtimeType}');
      return const SizedBox.shrink();
    }

    return _getBuySellButtonWidget();
  }

  // 买入开多 卖出开空 按钮
  Widget _getBuySellButtonWidget() {
    final orderType =
        ref.watch(futuresStateProvider(type: _coinType).select((value) => value.orderType));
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
    String buttonTitle = "";
    String firstTitle = "";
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

        /// 可开多
        firstTitle = context.l10n().futures_max;
      } else {
        // 卖出开空
        buttonTitle = MSXUserInfoManager().isLogin()
            ? context.l10n().futures_sell_open_short
            : context.l10n().login;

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
                content: context.l10n().futures_open_cost_tips,
                useInverseButtonStyle: true);
          },
        ),
      );
      children.add(
        /// 按钮
        _oneButtonWidget(
            buttonTitle: buttonTitle, isBuyKaiduo: isBuyKaiduo),
      );
    } else {
      // 平仓
      if (isBuyKaiduo) {
        // 买入平空
        buttonTitle = MSXUserInfoManager().isLogin()
            ? context.l10n().futures_buy_close_short
            : context.l10n().login;

        /// 可平空
        firstTitle = context.l10n().futures_to_short;
      } else {
        // 卖出平多
        buttonTitle = MSXUserInfoManager().isLogin()
            ? context.l10n().futures_sell_close_long
            : context.l10n().login;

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
            buttonTitle: buttonTitle, isBuyKaiduo: isBuyKaiduo),
      );
    }

    return Column(
      children: children,
    );
  }

  Widget _oneButtonWidget({
    required String buttonTitle,
    required bool isBuyKaiduo,
  }) {
    final orderSide = ref.read(futuresStateProvider(type: _coinType)).orderSide;
    final isCanPlaceOrder = ref.watch(futuresStateProvider(type: _coinType)
        .select((value) => value.isCanPlaceOrder));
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
    // 配色与现货共用规则；只让按钮局部响应按压，保留双行数量提示和原下单校验。
    // 复用按币对发布的市价限制（休市或 canPlaceOrder=false），开/平仓与买/卖一致。
    // 未登录保留登录入口，已登录时按钮颜色和点击资格使用同一条件。
    final symbolId = ref.watch(futuresStateProvider(type: _coinType)
        .select((value) => value.symbolM.id));
    final checksSession = needsRwaMarketOrderSessionCheck(_coinType, state.orderType);
    final marketClosed = checksSession &&
        ref.watch(rwaFuturesSessionClosedProvider(symbolId));
    final marketSession = checksSession
        ? ref.watch(rwaFuturesMarketSessionProvider(symbolId)) : null;
    // 停牌拦截所有订单类型（限价/市价），与 RWA 现货保持一致。
    final haltedSession = _coinType == MSXKlineMarketType.rwaFutures
        ? ref.watch(rwaFuturesMarketSessionProvider(symbolId))
        : null;
    final halted = haltedSession == MSXMarketSession.halted;
    final loggedIn = MSXUserInfoManager().isLogin();
    final visuallyEnabled =
        !loggedIn || (isCanPlaceOrder && !marketClosed && !halted);
    // 下单门禁保持共用；文案按真实时段区分停牌、休市与权限限制，登录入口优先。
    final String label;
    if (!loggedIn) {
      label = context.l10n().login;
    } else if (halted) {
      label = context.l10n().pause_trade;
    } else if (marketSession == MSXMarketSession.closed) {
      label = context.l10n().market_session_status_closed;
    } else if (!visuallyEnabled) {
      label = context.l10n().futures_trading_unavailable;
    } else {
      label = buttonTitle;
    }
    var pressed = false;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: StatefulBuilder(
        builder: (context, setButtonState) {
          final visual = MSXGeneralButtonVisual.resolve(
            colors: context.cvColors(),
            style: isBuyKaiduo
                ? MSXGeneralButtonStyle.green
                : MSXGeneralButtonStyle.red,
            enabled: visuallyEnabled,
            pressed: pressed && visuallyEnabled,
          );
          return InkWell(
            key: isBuyKaiduo ? MSXJCFuturesBuySellButtonWidget.buyButtonKey
                : MSXJCFuturesBuySellButtonWidget.sellButtonKey,
            onHighlightChanged: (value) {
              setButtonState(() => pressed = value);
            },
            onTap: visuallyEnabled ? () {
              // 防止抖动连点，保留现有登录跳转和下单资格校验。
              EasyThrottle.throttle(
                  kThrottleFuturesOrderButtonClick,
                  const Duration(milliseconds: 500), () {
                if (MSXUserInfoManager().isLogin()) {
                  if (isCanPlaceOrder == false || halted) return;
                  widget.addOrderCallback(isBuyKaiduo);
                } else {
                  pushToLogin();
                }
              });
            } : null,
            // 40px 胶囊按钮：主文案和数量提示一起使用当前状态的前景色。
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: visual.background,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: visual.foreground.s14W500.copyWith(height: 1.3),
                  ),
                  Visibility(
                    visible: _sliderValue > 0 && showCount.decimal > 0.decimal,
                    child: Text("≈$showCount $counUnit",
                        style: visual.foreground.s10W400),
                  ),
                ],
              ),
            ),
          );
        },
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
