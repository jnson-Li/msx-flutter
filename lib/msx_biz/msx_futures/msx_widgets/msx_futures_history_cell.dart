import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_config_gate.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_extension/msx_futures_extension.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_maxwidth_container.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_state_button.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesHistoryCell extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryCell({
    super.key,
    required this.coinType,
    required this.orderModel,
    required this.entrustTabType,
    required this.onTap,
  });

  // 币种
  final MSXKlineMarketType coinType;
  // 委托单
  final MSXFuturesOrderModel orderModel;
  // 类型
  final MSXFuturesEntrustTabType entrustTabType;
  // 点击事件
  final GestureTapCallback? onTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesHistoryCellState();
  }
}

class MSX_JCFuturesHistoryCellState extends ConsumerState<MSXJCFuturesHistoryCell> {
  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  MSXUnitType get _unitType {
    return ref.read(futuresStateProvider(type: _coinType)).unitType;
  }

  //
  MSXFuturesOrderModel get _orderModel {
    return widget.orderModel;
  }

  //
  late MSXFuturesSymbolModel? _symbolModel;
  //
  int get _maxF {
    if (_symbolModel == null) {
      return 0;
    }
    return MSXFuturesDataCenter.getCountPrecision(
        coinType: _coinType, symbolM: _symbolModel!);
  }

  //
  int get _pricePrecision {
    return _symbolModel!.pricePrecision;
  }

  //
  bool get _isCalOnTap {
    if (widget.onTap == null ||
        widget.entrustTabType == MSXFuturesEntrustTabType.takeover||
        widget.entrustTabType == MSXFuturesEntrustTabType.liqEntrust) {
      return false;
    }
    return true;
  }

  //
  bool get _isHiddenShare {
    if (widget.entrustTabType != MSXFuturesEntrustTabType.limit) {
      return true;
    }
    return _orderModel.isHiddenShare;
  }

  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _initData();
  }

  void _initData() {
    final symbolModel = MSXFuturesMarketDataRepository.instance.symbol(_coinType, widget.orderModel.symbol);
    setState(() {
      _symbolModel = symbolModel;
    });
  }

  //
  @override
  void didUpdateWidget(covariant MSXJCFuturesHistoryCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderModel != widget.orderModel) {
      _initData();
    }
  }

  @override
  Widget build(BuildContext context) {
    // 已下线且配置不再返回的币对保留订单标识，不强制解包缺失的价格精度。
    if (_symbolModel == null) {
      return MSXFuturesOrderConfigUnavailable(symbol: _orderModel.symbol);
    }
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    List<Widget> childrens = [
      _firstRow(),
      // const SizedBox(height: 3,),
      const SizedBox(
        height: 16,
      ),
      _thirdRow(),
      const SizedBox(height: 8),
      //新调整 如果是强平委托，用新逻辑
      widget.entrustTabType != MSXFuturesEntrustTabType.liqEntrust ?
      _fourthRow() : _newPriceRow(),

      //原来逻辑
      // _fourthRow()
      const SizedBox(height: 8),
      _secondRow(),
    ];
    if (widget.entrustTabType == MSXFuturesEntrustTabType.plan) {
      final priceTypeText = _orderModel.coinSelectedPrice.title(context);
      final typePrice = _orderModel.typePrice(ref, _coinType);
      final sign = _orderModel.stopPrice.decimal >= typePrice ? "≥" : "≤";
      final stopPrice =
          _orderModel.stopPrice.decimal.formatString(digits: _pricePrecision);
      childrens.addAll([
        const SizedBox(
          height: 8,
        ),
        leftTitleRightValue(
          context: context,
          title: context.l10n().futures_trigger_price, // 触发类型,
          value: "$priceTypeText$sign$stopPrice",
        ),
      ]);
    } else if (widget.entrustTabType == MSXFuturesEntrustTabType.liqEntrust) {
      // String liqPriceUnit = _symbolModel.priceUnit;
      // 原先的强平价格
      // String liqPriceValue =
      //     _orderModel.avgPrice.decimal.formatString(digits: _pricePrecision);
      // childrens.addAll([
      //   const SizedBox(
      //     height: 8,
      //   ),
      //   leftTitleRightValue(
      //     context: context,
      //     title: context.l10n().futures_liq_price, // 强平价格,
      //     value: liqPriceValue,
      //   ),
      // ]);

      //委托类型
      childrens.addAll([
        const SizedBox(
          height: 4,
        ),
        cellWithBorder(
          context: context,
          title: context.l10n().futures_delegate_type, // "委托类型",
          values: [_orderModel.sourceTypeValue(context)],
        )
      ]);


      //手续费
      String feeValue =
      // _orderModel.fee.decimal.formatString(digits: _pricePrecision);
      _orderModel.fee.decimal.formatString(digits: 8);
      childrens.addAll([
        const SizedBox(
          height: 4,
        ),
        leftTitleRightValue(
          context: context,
          title: context.l10n().fee, // 手续费
          value: feeValue,
        ),
      ]);
    }
    return InkWell(
      onTap: _isCalOnTap ? widget.onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        // decoration: BoxDecoration(
        //   border: Border(
        //     bottom: borderSide,
        //   ),
        // ),
        child: Column(
          children: childrens,
        ),
      ),
    );
  }

  Widget _firstRow() {
    // BTCUSDT 永续
    final singleShowName =
        widget.orderModel.symbol.toUpperCase().replaceAll("_", "");
    // 永续
    String contractTypeDec =
        _symbolModel?.contractType.toUpperCase() == "PERPETUAL"
            ? context.l10n().futures_perpetual
            : context.l10n().futures_delivery;
    //
    final createdTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));

    // "限价/平多"
    String type = _orderModel.getTypeText(context);
    String side = _orderModel.getSideText2(context);
    MSXJCOrderState state = MSXJCOrderState.fromValue(_orderModel.state);
    if (widget.entrustTabType == MSXFuturesEntrustTabType.takeover) {
      if (_orderModel.positionSide == "LONG") {
        side = context.l10n().futures_close_long;
      } else if (_orderModel.positionSide == "SHORT") {
        side = context.l10n().futures_close_short;
      }
      type = context.l10n().position_takeover;
      state = MSXJCOrderState.FILLED;
    }
    final color = _orderModel.getSideColor(context);

    List<Widget> childrens = [
      MSXMaxWidthContainer(
        text: singleShowName,
        maxWidth: 200,
        style: context.cvColors().textFirst.s16W500,
      ),
      Container(
        margin: const EdgeInsets.only(left: 4,),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(4),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Text(
          contractTypeDec,
          textAlign: TextAlign.left,
          style: context.cvColors().textFirst.s10W500,
        ),
      ),
    ];
    if (_orderModel.welfareAccount == true) {
      childrens.addAll([
        Container(
          margin: const EdgeInsets.only(left: 4, ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: context.cvColors().mainA10,
            borderRadius: const BorderRadius.all(Radius.circular(4)),
          ),
          child: Text(context.l10n().bonuses,
              style: context.cvColors().main.s10W500,
          ),
        ),
      ]);
    }

    if (_isCalOnTap) {
      childrens.add(Container(
        padding: const EdgeInsets.only(left: 4, ),
        child: SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
              noDark: true),
          width: 16,
          height: 16,
          colorFilter: ColorFilter.mode(
              context.cvColors().textThird, BlendMode.srcIn),
        ),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: childrens,
            ),
            if (_isHiddenShare == false)
              InkWell(
                onTap: () {
                  // 分享
                  EasyDebounce.debounce(
                      "jc-futures-history-share", const Duration(milliseconds: 500),
                          () {
                        _shareBtnClick();
                      });
                },
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxFuturesFuturePositionShareIcon,
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcATop),
                ).paddingOnly(left: 10),
              ),
          ],
        ),
        const SizedBox(height: 8,),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            historyTypeSideText(
              context: context,
              type: type,
              side: side,
              color: color,
            ),
            Text(
              createdTime,
              textAlign: TextAlign.right,
              style: context.cvColors().textThird.s12W400,
            ),
          ],
        ),
      ],
    );
  }

  Widget _secondRow() {
    late MSXJCOrderState state = MSXJCOrderState.fromValue(_orderModel.state);
    if (widget.entrustTabType == MSXFuturesEntrustTabType.takeover) {
      state = MSXJCOrderState.FILLED;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().status,
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        MSXJCFuturesStateButton(
          orderState: state,
        ),
      ],
    );
  }

  Widget _thirdRow() {
    bool isPlan = widget.entrustTabType == MSXFuturesEntrustTabType.plan;
    // 持仓数量
    bool foreType = _symbolModel!.contractType != "PREDICT" ? false : true;
    // 单位
    final amountsUnit = foreType == true
        ? "USDT"
        : _coinType.amountsUnit(
            ref: ref, unitType: _unitType, symbolModel: _symbolModel);
    //
    String origQtyValue = "0.0";
    // String executedQtyValue = "0.0";
    String price = _orderModel.price;
    if (widget.entrustTabType == MSXFuturesEntrustTabType.plan) {
      // 只有计划委托的时候才判断是不是市价
      bool isMarketPrice = _orderModel.entrustType.contains("MARKET");
      if (isMarketPrice) {
        price = _orderModel.stopPrice;
        // price = MSXFuturesDataCenter.getMathPrice(coinType: _coinType, symbol: _orderModel.symbol, priceType: MSXJCCoinSelectedPrice.NEW);
      }
    }
    if (widget.entrustTabType == MSXFuturesEntrustTabType.takeover) {
      price = _orderModel.markPrice;
      final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.positionSize.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      origQtyValue = origQtyAmount.quantityFormat(digits: _maxF);
      //
      // final executedQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
      //   unitType: _unitType,
      //   isUBased: _coinType.isUBased,
      //   zhang: _orderModel.positionSize.decimal,
      //   par: _symbolModel!.contractSize.toString(),
      //   price: price,
      // );
      // executedQtyValue = executedQtyAmount.quantityFormat(digits: _maxF);
    } else {
      // 持仓数量, 张转为对应单位的数量
      final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.origQty.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      origQtyValue = origQtyAmount.quantityFormat(digits: _maxF);
      //
      // final executedQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
      //   unitType: _unitType,
      //   isUBased: _coinType.isUBased,
      //   zhang: _orderModel.executedQty.decimal,
      //   par: _symbolModel!.contractSize.toString(),
      //   price: price,
      // );
      // executedQtyValue = executedQtyAmount.quantityFormat(digits: _maxF);
    }
    // 成交数量/数量(张) 5/5
    final amounts = _filledAmounts();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          isPlan
              ? context.l10n().futures_trust_amount
              : // 委托量
              context.l10n().wallet_fiat_deposit_amount, // "数量",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        isPlan
            ? RichText(
                text: TextSpan(
                children: [
                  TextSpan(
                    text: origQtyValue,
                    style: valueTextStyle(context),
                  ),
                  const TextSpan(text: " "),
                  TextSpan(
                    text: amountsUnit,
                    style: valueTextStyle(context),
                  ),
                ],
              ))
            : RichText(
                textAlign: TextAlign.left,
                text: TextSpan(children: [
                  TextSpan(
                    text: amounts.first,
                    style: valueTextStyle(context),
                  ),
                  TextSpan(
                    text: " / ",
                    style: valueTextStyle(context).copyWith(
                      color: context.cvColors().textThird,
                    ),
                  ),
                  TextSpan(
                    text: amounts.second,
                    style: valueTextStyle(context).copyWith(
                      color: context.cvColors().textThird,
                    ),
                  ),
                  TextSpan(
                    text: " ",
                    style: valueTextStyle(context).copyWith(
                      color: context.cvColors().textThird,
                    ),
                  ),
                  TextSpan(
                    text: amountsUnit,
                    style: valueTextStyle(context),
                  ),
                ]),
              )
      ],
    );
  }

  Widget _fourthRow() {
    String avgPrice = "--";
    String price = "--";
    bool isPlan = widget.entrustTabType == MSXFuturesEntrustTabType.plan;
    if (widget.entrustTabType == MSXFuturesEntrustTabType.takeover) {
      if (_orderModel.markPrice.isNotNullOrEmpty) {
        avgPrice =
            _orderModel.markPrice.decimal.formatString(digits: _pricePrecision);
      }
      if (_orderModel.markPrice.isNotNullOrEmpty) {
        price =
            _orderModel.markPrice.decimal.formatString(digits: _pricePrecision);
      }
    } else {
      if (_orderModel.avgPrice.isNotNullOrEmpty) {
        avgPrice =
            _orderModel.avgPrice.decimal.formatString(digits: _pricePrecision);
      }
      if (_orderModel.price.isNotNullOrEmpty) {
        price = _orderModel.price.decimal.formatString(digits: _pricePrecision);
      }
      if (widget.entrustTabType == MSXFuturesEntrustTabType.plan &&
          _orderModel.entrustType.contains("MARKET")) {
        price = context.l10n().market_price;
      }
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          isPlan
              ? context.l10n().txt_entrust_price_title
              : context.l10n().price, // "价格",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        isPlan
            ? Text(
                price,
                style: valueTextStyle(context),
              )
            : RichText(
                textAlign: TextAlign.left,
                text: TextSpan(children: [
                  TextSpan(
                    text: avgPrice,
                    style: valueTextStyle(context),
                  ),
                  TextSpan(
                    text: " / ",
                    style: valueTextStyle(context),
                  ),
                  TextSpan(
                    text: price,
                    style: valueTextStyle(context).copyWith(
                      color: context.cvColors().textThird,
                    ),
                  ),
                ]),
              )
      ],
    );
  }

  //新价格
  Widget _newPriceRow() {

    String liqPriceValue = "--";
    String price = "--";
    bool isPlan = widget.entrustTabType == MSXFuturesEntrustTabType.plan;

    if (_orderModel.liqPrice.isNotNullOrEmpty) {
      liqPriceValue =
          _orderModel.liqPrice.decimal.formatString(digits: _pricePrecision);
    } else {
      liqPriceValue =
          _orderModel.avgPrice.decimal.formatString(digits: _pricePrecision);
    }

    if (_orderModel.price.isNotNullOrEmpty) {
      price = _orderModel.price.decimal.formatString(digits: _pricePrecision);
    }
    if (widget.entrustTabType == MSXFuturesEntrustTabType.plan &&
        _orderModel.entrustType.contains("MARKET")) {
      price = context.l10n().market_price;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          isPlan
              ? context.l10n().txt_entrust_price_title
              : context.l10n().price, // "价格",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        isPlan
            ? Text(
          price,
          style: valueTextStyle(context),
        )
            : RichText(
          textAlign: TextAlign.left,
          text: TextSpan(children: [
            TextSpan(
              text: liqPriceValue,
              style: valueTextStyle(context),
            ),
            TextSpan(
              text: " / ",
              style: valueTextStyle(context),
            ),
            TextSpan(
              text: price,
              style: valueTextStyle(context).copyWith(
                color: context.cvColors().textThird,
              ),
            ),
          ]),
        )
      ],
    );
  }

  /// cell上面的分享
  void _shareBtnClick() {
    MSXFuturesRepository(type: _coinType)
        .orderReleaseMargin(orderId: _orderModel.id)
        .then((marginFrozenValue) {



      final value = MSXMMKVUtil.getInt(kJCCoinSelectedPrice);
      Decimal marginFrozen = _orderModel.marginFrozen.decimal;
      if (marginFrozenValue > 0.decimal) {
        marginFrozen = marginFrozenValue;
      }
      late MSXJCFuturesShareModel shareBean = shareModelWithOrderModel(
        ref,
        context,
        _coinType,
        MSXJCCoinSelectedPrice.fromInt(value) ?? MSXJCCoinSelectedPrice.NEW,
        _orderModel,
        marginFrozen,
      );
      showShareDialog(
        coinType: _coinType,
          context: context,
          type: MSXFuturesShareType.history,
          bean: shareBean,
          shareTime: _orderModel.updatedTime,
          priceText: _orderModel.openPrice.decimal
              .formatString(digits: _pricePrecision));

    });
  }

  List<String> _filledAmounts() {
    String origQtyValue = "0.0";
    String executedQtyValue = "0.0";
    String price = _orderModel.quantityDisplayPrice;
    if (widget.entrustTabType == MSXFuturesEntrustTabType.takeover) {
      price = _orderModel.markPrice;
      final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.positionSize.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      origQtyValue = origQtyAmount.quantityFormat(digits: _maxF);
      //
      final executedQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.positionSize.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      executedQtyValue = executedQtyAmount.quantityFormat(digits: _maxF);
    } else {
      // 持仓数量, 张转为对应单位的数量
      final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.origQty.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      origQtyValue = origQtyAmount.quantityFormat(digits: _maxF);
      //
      final executedQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.executedQty.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      executedQtyValue = executedQtyAmount.quantityFormat(digits: _maxF);
    }
    return [executedQtyValue, origQtyValue];
  }
}

class MSXJCFuturesHistoryCellShimmer extends StatelessWidget {
  const MSXJCFuturesHistoryCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 102, height: 15, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Row(
                children: [
                  Container(
                          width: 108,
                          height: 11,
                          color: context.cvColors().white)
                      .intoShimmer(context),
                  const SizedBox(
                    width: 4.5,
                  ),
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                    width: 8,
                    height: 8,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textThird,
                        BlendMode.srcATop),
                  ),
                ],
              )
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 59, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60, height: 20, color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(
                      width: 26 + 5 + 50 + 3 + 26,
                      height: 13,
                      color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(
                      width: 60 + 5.5 + 41,
                      height: 13,
                      color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
        ],
      ),
    );
  }
}
