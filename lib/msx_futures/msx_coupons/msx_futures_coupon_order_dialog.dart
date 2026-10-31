import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart' show MSXFuturesCouponsRefreshEvent;
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';

/// 体验金下单确认的弹窗
void showCouponOrderConfirmDialog(BuildContext context, {required MSXKlineMarketType coinType, required MSXFuturesCouponModel couponM}) {
  MSXUserBehaviorTracker().trackPageView('体验金下单确认弹框',
      isDialog: true, extraData: {'couponId': couponM.welfareId});
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXFuturesCouponOrderDialog(
          coinType: coinType,
          couponM: couponM,
        );
      });
}

class MSXFuturesCouponOrderDialog extends ConsumerStatefulWidget {
  const MSXFuturesCouponOrderDialog({super.key, required this.coinType, required this.couponM});
  final MSXFuturesCouponModel couponM;
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesCouponOrderDialogState();
}

class MSX_FuturesCouponOrderDialogState extends ConsumerState<MSXFuturesCouponOrderDialog> {
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 接口 origQty 使用 Decimal 承载整数张，序列化前仍由统一数量规则校验。
  Decimal _maxLongCont = Decimal.zero;
  Decimal _maxShortCont = Decimal.zero;

  void _fetchAddOrder({required bool isBuyLong}) {
    final symbolM = ref.read(futuresStateProvider(type: _coinType)).symbolM;
    final specId = widget.couponM.welfareId;
    final orderSide = isBuyLong ? "BUY" : "SELL";
    final positionSide = isBuyLong ? "LONG" : "SHORT";
    final origQty = isBuyLong ? _maxLongCont : _maxShortCont;
    if (!MSXFuturesOrderQuantity.isValid(origQty, minQty: symbolM.minQty.decimal)) {
      XCMToast.error(MSXFuturesQuantityText.error(context, symbolM, origQty));
      return;
    }

    MSXUserBehaviorTracker().trackButtonClick('合约体验金下单按钮点击',
        screenName: '体验金弹出框',
        extraData: {
          "symbol": symbolM.symbol,
          "specId": specId,
          "orderSide": orderSide,
          'positionSide':positionSide,
          "origQty": origQty,
          "orderType": 'MARKET',
          'timeInForce': "IOC",
        });
    MSXLoading.show();
    MSXFuturesRepository(type: _coinType)
        .createOrder(
      symbol: symbolM.symbol,
      specId: "$specId",
      orderSide: orderSide,
      orderType: "MARKET",
      origQty: "$origQty",
      positionSide: positionSide,
      timeInForce: "IOC",
    )
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().delegated_successfully);
      //不调http，处理ws逻辑
      ref.invalidate(couponNumProvider);
      ref.read(couponNumProvider.notifier).update((state) => true);
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      eventBus.fire(const MSXJCFuturesPositionNotification(isSuccess: true));
      eventBus.fire(MSXFuturesCouponsRefreshEvent(coinType: _coinType));
    }).onError((error, stackTrace) {
      logger.e(error.toString());
      MSXLoading.dismiss();
    });
  }

  Decimal _mathMaxOpen({
    required MSXLongShortDirection longshortType,
    required String newestPrice,
    required String markPrice,
  }) {
    final state = ref.read(futuresStateProvider(type: _coinType));
    final symbolM = state.symbolM;
    final par = symbolM.contractSize.decimal;
    final takerFee = state.getMathTakerFee();
    final marketTakeBound = symbolM.marketTakeBound.decimal;
    final count = widget.couponM.amount.decimal;
    final lever = widget.couponM.leverage.decimal;
    Decimal zhang = 0.decimal;
    Decimal price = 0.decimal;

    if (longshortType == MSXLongShortDirection.LONG) {
      price = markPrice.decimal * (1.decimal + marketTakeBound);
    } else {
      price = markPrice.decimal * (1.decimal - marketTakeBound);
    }

    if (_coinType.isUBased) {
      //多仓 价格【输入框中的价格】
      if (longshortType == MSXLongShortDirection.LONG) {
        price = MSXDecimalEx.max(price, 0.decimal);
      } else {
        //空仓 价格【max(最新成交价，输入框中的价格）】
        price = MSXDecimalEx.max(price, newestPrice.decimal);
      }
      // 可开 = 可用/【价格 * 面值 * （起始保证金率 + Taker费率）)】
      zhang = count | (price * par * ((1.decimal | lever) + takerFee));
    } else {
      //多仓 价格【min(最新成交价，输入框中的价格)】
      if (longshortType == MSXLongShortDirection.LONG) {
        price = MSXDecimalEx.max(price, newestPrice.decimal);
      } else {
        //空仓 价格【输入框中的价格】
        price = MSXDecimalEx.max(price, 0.decimal);
      }
      if (price <= 0.decimal) {
        return 0.decimal;
      }
      // 可开 = 可用/【面值*(起始保证金率 + Taker费率)/价格】
      zhang = count | (par * ((1.decimal | lever) + takerFee) | price);
    }
    final normalizedZhang = MSXUnitConverter.normalizeOrderZhang(
      value: zhang,
      minimum: symbolM.minQty.decimal,
    );
    if (longshortType.isLong) {
      _maxLongCont = normalizedZhang;
    } else {
      _maxShortCont = normalizedZhang;
    }
    final res = MSXUnitConverter.getShowDecimalAmounts(
      unitType: state.unitType,
      isUBased: symbolM.isUBased,
      zhang: normalizedZhang,
      par: symbolM.contractSize.toString(),
      price: price.toString(),
      lever: widget.couponM.leverage,
    );
    return res.decimal;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsetsGeometry.symmetric(horizontal: 16),
            child: MSXCommonDialogHeaderWidget(
              title: context.l10n().bonus_order_confirmed,
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(0, 20, 0, 0),
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
            child: _bodyWidget(),
          ),
          _bottomButtonsWidget(),
        ],
      ),
    );
  }

  Widget _bodyWidget() {
    // 体验金开仓的最新价和估算跟随盘口最近成交，不单独依赖 ticker 刷新。
    final latestPrice =
        ref.watch(futuresStateProvider(type: _coinType).select((value) => value.latestTradeOrTickerPrice));
    final markPriceM =
        ref.watch(futuresStateProvider(type: _coinType).select((value) => value.markPriceM));
    final symbolM =
        ref.watch(futuresStateProvider(type: _coinType).select((value) => value.symbolM));

    final digits = symbolM.pricePrecision;
    final newestPrice = latestPrice;
    final markPrice = markPriceM.p;
    final newestPriceText =
        "${newestPrice.decimal.formatString(digits: digits)} ${symbolM.priceUnit}";

    final m = widget.couponM;
    final lever = m.leverage;
    final coinText = m.coin.toUpperCase();
    final costText = "${m.amount} $coinText";
    final typeText = m.positionType == "CROSSED"
        ? context.l10n().full_warehouse
        : context.l10n().futures_isolated;

    final longMaxOpen = _mathMaxOpen(
      longshortType: MSXLongShortDirection.LONG,
      newestPrice: newestPrice,
      markPrice: markPrice,
    );
    final shortMaxOpen = _mathMaxOpen(
      longshortType: MSXLongShortDirection.SHORT,
      newestPrice: newestPrice,
      markPrice: markPrice,
    );
    final unit = _coinType.amountsUnit(ref: ref);
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: symbolM);
    final longText = "${longMaxOpen.formatString(digits: maxF)} $unit";
    final shortText = "${shortMaxOpen.formatString(digits: maxF)} $unit";

    final lTextStyle = context.cvColors().textSecond.s14W400;
    final rTextStyle = context.cvColors().textFirst.s14W500;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(symbolM.showName(context), style: context.cvColors().textFirst.s18W700),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(symbolM.futureType(context),
                    style: context.cvColors().textFirst.s10W400),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text('$typeText ${lever}X', style: context.cvColors().textFirst.s10W400),
              ),
              // Text("$typeText ${lever}X", style: lTextStyle),
            ],
          ),
        ),
        const SizedBox(
          height: 18,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(context.l10n().jc_last_price, style: lTextStyle),
              const Spacer(),
              Text(newestPriceText, style: rTextStyle),
            ],
          ),
        ),
        const SizedBox(
          height: 12,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(context.l10n().openPrice, style: lTextStyle),
              const Spacer(),
              Text(context.l10n().market_price, style: rTextStyle),
            ],
          ),
        ),
        const SizedBox(
          height: 12,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(context.l10n().futures_margin, style: lTextStyle),
              const Spacer(),
              Text(costText, style: rTextStyle),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const MSXCommonDividerLine(),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text("${context.l10n().futures_max} ", style: lTextStyle),
              Text(longText, style: rTextStyle),
              const Spacer(),
              Text("${context.l10n().futures_empty} ", style: lTextStyle),
              Text(shortText, style: rTextStyle),
            ],
          ),
        )
      ],
    );
  }

  Widget _bottomButtonsWidget() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(
        children: [
          Expanded(
              child: InkWell(
            onTap: () {
              EasyDebounce.debounce("coupon-long", const Duration(milliseconds: 500), () {
                _fetchAddOrder(isBuyLong: true);
              });
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                  color: context.cvColors().positive, borderRadius: BorderRadius.circular(24)),
              child: Center(
                child: Text(
                  context.l10n().futures_buy_open_long,
                  style: context.font15().medium().copyWith(color: context.cvColors().white),
                ),
              ),
            ),
          )),
          const SizedBox(width: 16),
          Expanded(
              child: InkWell(
            onTap: () {
              EasyDebounce.debounce("coupon-short", const Duration(milliseconds: 500), () {
                _fetchAddOrder(isBuyLong: false);
              });
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                  color: context.cvColors().negative, borderRadius: BorderRadius.circular(24)),
              child: Center(
                child: Text(
                  context.l10n().futures_sell_open_short,
                  style: context.font15().medium().copyWith(color: context.cvColors().white),
                ),
              ),
            ),
          ))
        ],
      ),
    );
  }
}
