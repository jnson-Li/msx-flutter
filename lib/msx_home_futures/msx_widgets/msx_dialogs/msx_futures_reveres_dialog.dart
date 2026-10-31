import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// ---------- 反手第一个弹窗 ----------
void showReveresFirstDialog(
  BuildContext context,
  MSXKlineMarketType coinType,
  MSXJCShowReveresDialogType showReveresDialogType,
  MSXFuturesPositionModel data,
  Function() confirmCallback,
) {
  MSXUserBehaviorTracker().trackPageView('合约仓位反手下单弹出框', isDialog: true);
  if (showReveresDialogType == MSXJCShowReveresDialogType.first ||
      showReveresDialogType == MSXJCShowReveresDialogType.all) {
    /// 全部都显示，或者只显示第一个
    showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        useSafeArea: false,
        context: context,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
        builder: (context) {
          return MSXJCFuturesReveresFirstDialog(
            coinType: coinType,
            showReveresDialogType: showReveresDialogType,
            positionModel: data,
            confirmCallback: confirmCallback,
          );
        });
  } else if (showReveresDialogType == MSXJCShowReveresDialogType.second) {
    /// 只显示第二个
    showReveresSecondDialog(context, coinType, showReveresDialogType, data, confirmCallback);
  } else if (showReveresDialogType == MSXJCShowReveresDialogType.none) {
    /// 都不弹窗，直接操作
    confirmCallback();
  }
}

class MSXJCFuturesReveresFirstDialog extends ConsumerStatefulWidget {
  const MSXJCFuturesReveresFirstDialog({
    super.key,
    required this.coinType,
    required this.showReveresDialogType,
    required this.positionModel,
    required this.confirmCallback,
  });

  final MSXKlineMarketType coinType;

  ///
  final MSXJCShowReveresDialogType showReveresDialogType;

  ///
  final MSXFuturesPositionModel positionModel;

  /// 确认反手操作了
  final Function() confirmCallback;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXJCFuturesReveresFirstDialogState();
}

class MSXJCFuturesReveresFirstDialogState extends ConsumerState<MSXJCFuturesReveresFirstDialog> {
  /// 缓存
  // final _localDataStore = LocalDataStore();

  /// 是否选择了不再提示
  late bool _isSelected = false;

  @override
  Widget build(BuildContext context) {
    MSXFuturesPositionModel position = widget.positionModel;

    MSXFuturesSymbolModel symbolModel = MSXFuturesDataCenter.getSymbolModel(
        coinType: widget.coinType, symbol: widget.positionModel.symbol);
    // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
    final latestPrice = ref.watch(futuresStateProvider(type: widget.coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(symbolModel.symbol)));
    final price = latestPrice.decimal
        .formatString(digits: symbolModel.pricePrecision)
        .removeGroupingSeparator()
        .toString();
    MSXUnitType unitType = ref.read(futuresStateProvider(type: widget.coinType)).unitType;
    final qty = MSXUnitConverter.getShowDecimalAmounts(
      unitType: unitType,
      isUBased: widget.coinType.isUBased,
      zhang: widget.positionModel.positionSize.decimal,
      par: symbolModel.contractSize.toString(),
      price: price,
      lever: position.leverage,
    );
    int countF =
        MSXFuturesDataCenter.getCountPrecision(coinType: widget.coinType, symbolM: symbolModel);
    String amount = qty.quantityFormat(digits: countF);

    bool foreType = symbolModel.contractType != "PREDICT" ? false : true;

    ///
    final amountsUnit = foreType == true
        ? "USDT"
        : widget.coinType.amountsUnit(ref: ref, unitType: unitType, symbolModel: symbolModel);

    String reverseAction = position.isLong
        ? context.l10n().future_trade_revers_to_short
        : context.l10n().future_trade_revers_to_long;

    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ///
            _titleWidget(),
            const SizedBox(
              height: 16,
            ),
            //BTCUSDT · 全仓 · 多反空
            Text(
              '${widget.positionModel.singleShowName(context)} · ${widget.positionModel.isIsolated ? context.l10n().futures_isolated : context.l10n().full_warehouse} · ${widget.positionModel.isLong ? context.l10n().future_trade_revers_long_to_short : context.l10n().future_trade_revers_short_to_long}',
              style: context.cvColors().textFirst.s16W600,
            ),
            const SizedBox(
              height: 16,
            ),

            /// 当前价格
            Consumer(
              builder: (context, ref, child) {
                MSXFuturesSymbolModel symbolModel = MSXFuturesDataCenter.getSymbolModel(
                    coinType: widget.coinType, symbol: widget.positionModel.symbol);
                // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
                final latestPrice = ref.watch(futuresStateProvider(type: widget.coinType)
                    .select((v) => v.latestTradeOrTickerPriceFor(symbolModel.symbol)));
                String currentPrice = latestPrice.toDecimalString(
                        minDigits: symbolModel.pricePrecision, scale: symbolModel.pricePrecision) ??
                    "--";

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n().jc_last_price,
                      style: context.cvColors().textThird.s12W400,
                    ),
                    Text(
                      "$currentPrice ${widget.coinType.regularPriceUnit()}",
                      style: context.cvColors().textFirst.s12W500,
                    )
                  ],
                );
              },
            ),
            const SizedBox(
              height: 8,
            ),
            _buildPositionBlock(position.isLong, false, '$amount $amountsUnit',
                context.l10n().future_trade_close_amount),
            const SizedBox(
              height: 16,
            ),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 1,
                    color: context.cvColors().borderSubtle,
                  ),
                ),
                const SizedBox(
                  width: 12,
                ),
                SvgPicture.asset(
                  MsximageAsset.assetSvgMsxFuturesReverseArrowDown,
                  width: 14,
                  height: 14,
                  colorFilter: ColorFilter.mode(context.cvColors().textThird, BlendMode.srcIn),
                ),
                const SizedBox(
                  width: 4,
                ),
                Text(
                  reverseAction,
                  style: context.cvColors().textThird.s12W400,
                ),
                const SizedBox(
                  width: 12,
                ),
                Expanded(
                  child: Container(
                    height: 1,
                    color: context.cvColors().borderSubtle,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 16,
            ),
            _buildPositionBlock(!position.isLong, true, '$amount $amountsUnit',
                context.l10n().future_trade_est_open_amount),

            ///
            _detailTipsWidget(),

            ///
            _bottomButtonWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildPositionBlock(bool isLong, bool isOpen, String amount, String amountLabel) {
    Color directionColor = isLong ? context.cvColors().positive : context.cvColors().negative;
    String directionText = isLong ? context.l10n().jc_make_long : context.l10n().jc_make_short;

    String actionText;

    if (isLong) {
      if (isOpen) {
        actionText = context.l10n().futures_reverse_open_long;
      } else {
        actionText = context.l10n().futures_reverse_close_long;
      }
    } else {
      if (isOpen) {
        actionText = context.l10n().futures_reverse_open_short;
      } else {
        actionText = context.l10n().futures_reverse_close_short;
      }
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        border: Border.all(color: directionColor, width: 1),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                actionText,
                style: context.cvColors().textFirst.s14W600,
              ),
              const SizedBox(
                width: 8,
              ),
              Container(
                decoration: BoxDecoration(
                  color: directionColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                alignment: Alignment.center,
                child: Text('$directionText ${widget.positionModel.leverage}X',
                    style: directionColor.s10W500),
              ),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                amountLabel,
                style: context.cvColors().textThird.s12W400,
              ),
              Text(
                context.l10n().jc_order_price,
                style: context.cvColors().textThird.s12W400,
              ),
            ],
          ),
          const SizedBox(
            height: 2,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                amount,
                style: context.cvColors().textFirst.s14W500,
              ),
              Text(
                context.l10n().market_price,
                style: context.cvColors().textFirst.s14W500,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 标题
  Widget _titleWidget() {
    return MSXCommonDialogHeaderWidget(
      title: context.l10n().futures_reveres,
      isShowCloseBtn: false,
      titleOnLeft: true,
    );
    // return Row(
    //   children: [
    //     Expanded(
    //         child: Text(
    //       context.l10n().futures_reveres,
    //       style: context.h2().copyWith(
    //             fontWeight: FontWeight.w600,
    //             color: context.cvColors().textFirst,
    //           ),
    //     )),
    //     InkWell(
    //       onTap: () {
    //         Navigator.of(context).pop();
    //       },
    //       child: Padding(
    //         padding: const EdgeInsets.all(5.0),
    //         child: Image.asset(
    //             width: 20,
    //             height: 20,
    //             context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
    //       ),
    //     )
    //   ],
    // );
  }

  Widget _detailTipsWidget() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(top: 16),
          child: Text(
            context.l10n().futures_reveres_detail,
            style: context.cvColors().textThird.s12W400.copyWith(height: 1.3),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(top: 16),
          alignment: Alignment.centerLeft,
          child: MSXCheckboxView(
            value: _isSelected,
            title: context.l10n().jc_cancel_tips,
            textStyle: context
                .font12()
                .copyWith(color: context.cvColors().textSecond, fontWeight: FontWeight.w400),
            onChanged: (value) {
              /// ---------- 点击了 不再提示 ----------
              setState(() {
                _isSelected = !_isSelected;
              });
            },
          ),
        )
      ],
    );
  }

  /// 底部按钮
  Widget _bottomButtonWidget() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: MSXCommonButton(
        context.l10n().confirm,
        btnStyle: MSXCommonButtonStyle.black,
        height: 48,
        borderRadius: 24,
        onTap: () {
          _saveIsShowReveresDialogType();
          Navigator.of(context).pop();

        /// 打开第二个弹窗
          if (widget.showReveresDialogType == MSXJCShowReveresDialogType.all) {
            /// 只有显示全部了，点击确认才会有第二个弹窗
            showReveresSecondDialog(context, widget.coinType, widget.showReveresDialogType,
                widget.positionModel, widget.confirmCallback);
          } else if (widget.showReveresDialogType == MSXJCShowReveresDialogType.first) {
            /// 只显示第二个弹窗就直接确认返回了
            widget.confirmCallback();
          }
        },
      ),
    );
  }

  /// 判断并保存第一个反手提示是否不再提示
  void _saveIsShowReveresDialogType() {
    if (_isSelected == false) {
      return;
    }

    /// 不显示
    int value = widget.showReveresDialogType.value;
    if (widget.showReveresDialogType == MSXJCShowReveresDialogType.all) {
      /// 开始是显示全部的，现在只显示第2个
      value = MSXJCShowReveresDialogType.second.value; // 0 -> 2
    } else if (widget.showReveresDialogType == MSXJCShowReveresDialogType.first) {
      /// 开始是只显示第1个，现在全部不显示了
      value = MSXJCShowReveresDialogType.none.value; // 1 -> 3
    }


    MSXMMKVUtil.setInt(kJCIsShowReveresDialogType, value);
  }
}

/// ---------- ------------ ----------
/// ---------- 反手第二个弹窗 ----------
/// ---------- ------------ ----------
void showReveresSecondDialog(
  BuildContext context,
  MSXKlineMarketType coinType,
  MSXJCShowReveresDialogType showReveresDialogType,
  MSXFuturesPositionModel data,
  Function() confirmCallback,
) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXJCFuturesReveresSecondDialog(
          coinType: coinType,
          showReveresDialogType: showReveresDialogType,
          positionModel: data,
          confirmCallback: confirmCallback,
        );
      });
}

class MSXJCFuturesReveresSecondDialog extends ConsumerStatefulWidget {
  const MSXJCFuturesReveresSecondDialog({
    super.key,
    required this.coinType,
    required this.showReveresDialogType,
    required this.positionModel,
    required this.confirmCallback,
  });

  final MSXKlineMarketType coinType;

  ///
  final MSXJCShowReveresDialogType showReveresDialogType;

  ///
  final MSXFuturesPositionModel positionModel;

  /// 确认反手操作了
  final Function() confirmCallback;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXJCFuturesReveresSecondDialogState();
}

class MSXJCFuturesReveresSecondDialogState extends ConsumerState<MSXJCFuturesReveresSecondDialog> {
  ///
  MSXKlineMarketType get _coinType => widget.coinType;

  ///
  MSXFuturesSymbolModel get _symbolModel {
    return MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: widget.positionModel.symbol);
  }

  /// 缓存
  // final _localDataStore = LocalDataStore();

  /// 是否选择了不再提示
  late bool _isSelected = false;

  @override
  Widget build(BuildContext context) {
    ///
    double marginTop = 14;

    ///
    TextStyle valueStyle = context.cvColors().textFirst.s14W500;

    ///
    final unitType = ref.read(futuresStateProvider(type: _coinType)).unitType;

    ///
    // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
    final latestPrice = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_symbolModel.symbol)));

    ///
    final coinDes = _coinType.regularPriceUnit();
    String entryPrice = widget.positionModel.entryPrice.toDecimalString(
            minDigits: _symbolModel.pricePrecision, scale: _symbolModel.pricePrecision) ??
        "--";

    ///
    String currentPrice = latestPrice.toDecimalString(
            minDigits: _symbolModel.pricePrecision, scale: _symbolModel.pricePrecision) ??
        "--";

    ///
    final amount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: unitType,
      isUBased: _coinType.isUBased,
      zhang: (widget.positionModel.positionSize.decimal -
          widget.positionModel.closeOrderSize.decimal),
      par: _symbolModel.contractSize.toString(),
      price: MSXFuturesDataCenter.getMathPrice(coinType: _coinType, symbol: _symbolModel.symbol),
      lever: widget.positionModel.leverage,
    );
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolModel);
    String futuresSizeValue = amount.quantityFormat(digits: maxF);

    ///
    final unitText = _coinType.amountsUnit(ref: ref);

    /// BTCUSDT 永续
    String singleShowName = widget.positionModel.singleShowName(context) ?? "";
    String futureType = widget.positionModel.futureType(context) ?? "";

    ///
    final direction = widget.positionModel.positionSide == "LONG"
        ? MSXLongShortDirection.LONG
        : MSXLongShortDirection.SHORT;

    /// 全仓 26X
    String leverTypeText = widget.positionModel.positionType == "ISOLATED"
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;
    leverTypeText = "$leverTypeText ${widget.positionModel.leverage}X";

    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MSXJCFuturesSheetTitleWidget(
                coinType: _coinType,
                title: context.l10n().jc_order_confirmation,
                singleShowName: singleShowName,
                futureType: futureType,
                direction: direction,
                leverTypeText: leverTypeText,
                isClose: true),

            /// 类型
            MSXJCTitleValueRowWidget(
                title: context.l10n().jc_type,
                value: context.l10n().jc_backhand_trade,
                marginTop: 15,
                valueStyle: valueStyle),

            /// 开仓均价
            MSXJCTitleValueRowWidget(
                title: context.l10n().jc_entry_price,
                value: "$entryPrice $coinDes",
                marginTop: marginTop,
                valueStyle: valueStyle),

            /// 当前价格
            MSXJCTitleValueRowWidget(
                title: context.l10n().jc_current_price,
                value: "$currentPrice $coinDes",
                marginTop: marginTop,
                valueStyle: valueStyle),

            /// 平仓价格 市价
            MSXJCTitleValueRowWidget(
                title: context.l10n().jc_closing_price,
                value: context.l10n().market_price,
                marginTop: marginTop,
                valueStyle: valueStyle),

            /// 数量
            MSXJCTitleValueRowWidget(
                title: context.l10n().count,
                value: "$futuresSizeValue $unitText",
                marginTop: marginTop,
                valueStyle: valueStyle),

            ///
            // _lineWidget(),
            const SizedBox(
              height: 20,
            ),
            const MSXCommonDividerLine(),

            ///
            _noPromptWidget(),

            ///
            _bottomButtonWidget(),
          ],
        ),
      ),
    );
  }

  /// 分割线
  Widget _lineWidget() {
    return Container(
      height: 1.0,
      color: context.cvColors().inputBackground,
      margin: const EdgeInsets.only(
        top: 15,
      ),
    );
  }

  /// 复选框
  Widget _noPromptWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 15),
      alignment: Alignment.centerLeft,
      child: MSXCheckboxView(
        value: _isSelected,
        title: context.l10n().futures_reveres_notip,
        textStyle: context.font12().copyWith(color: context.cvColors().textSecond),
        onChanged: (value) {
          setState(() {
            _isSelected = !_isSelected;
          });
        },
      ),
    );
  }

  /// 底部按钮
  Widget _bottomButtonWidget() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: MSXCommonButton(
        context.l10n().confirm,
        btnStyle: MSXCommonButtonStyle.black,
        height: 48,
        borderRadius: 24,
        onTap: () {
          _saveIsShowSecondReveresDialogType();
          widget.confirmCallback();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  /// 判断并保存第二个反手提示是否不再提示
  void _saveIsShowSecondReveresDialogType() {
    if (_isSelected == false) {
      return;
    }

    /// 不显示
    int value = widget.showReveresDialogType.value;
    if (widget.showReveresDialogType == MSXJCShowReveresDialogType.all) {
      /// 开始是显示全部的，现在只显示第1个
      value = MSXJCShowReveresDialogType.first.value; // 0 -> 1
    } else if (widget.showReveresDialogType == MSXJCShowReveresDialogType.second) {
      /// 开始是只显示第2个，现在全部不显示了
      value = MSXJCShowReveresDialogType.none.value; // 2 -> 3
    }


    MSXMMKVUtil.setInt(kJCIsShowReveresDialogType, value);
  }
}
