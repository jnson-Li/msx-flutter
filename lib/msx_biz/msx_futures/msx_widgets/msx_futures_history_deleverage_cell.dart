
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_widgets/msx_maxwidth_container.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesHistoryDeleverageCell extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryDeleverageCell({
    super.key,
    required this.coinType,
    required this.orderModel,
  });

  //
  final MSXKlineMarketType coinType;
  //
  final MSXFuturesOrderModel orderModel;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesHistoryDeleverageCellState();
  }
}

class MSX_JCFuturesHistoryDeleverageCellState extends ConsumerState<MSXJCFuturesHistoryDeleverageCell> {

  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }
  //
  MSXFuturesOrderModel get _orderModel {
    return widget.orderModel;
  }
  //
  MSXFuturesSymbolModel get _symbolModel {
    return MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: widget.orderModel.symbol);
  }
  ///
  MSXUnitType get _unitType {
    return ref.read(futuresStateProvider(type: _coinType)).unitType;
  }
  int get _maxF {
    return MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolModel);
  }
  int get _pricePrecision {
    return _symbolModel.pricePrecision;
  }
  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  String realizedPnl() {
    int quoteCoinDisplayPrecision = 8;
    String value = "0.0";
    String unit = "USDT";
    if (_coinType == MSXKlineMarketType.uType ||
        _coinType == MSXKlineMarketType.simUType ||
        _coinType == MSXKlineMarketType.forceType ||
        _coinType == MSXKlineMarketType.deUType ) {
      quoteCoinDisplayPrecision = _symbolModel.quoteCoinDisplayPrecision;
      value = _orderModel.realizedProfit.decimal.formatString(digits: quoteCoinDisplayPrecision);
      unit = _symbolModel.quoteCoin.toUpperCase();
    } else if (_coinType == MSXKlineMarketType.cType ||
        _coinType == MSXKlineMarketType.simCType ||
        _coinType == MSXKlineMarketType.deCType) {
      quoteCoinDisplayPrecision = _symbolModel.baseCoinDisplayPrecision;
      value = _orderModel.realizedProfit.decimal.formatString(digits: quoteCoinDisplayPrecision);
      unit = _symbolModel.baseCoin.toUpperCase();
    }
    return "$value $unit";
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    // 委托量
    bool foreType = _symbolModel.contractType != "PREDICT" ? false : true;
    final amountsUnit = foreType == true ? "USDT" : _coinType.amountsUnit(ref: ref, unitType: _unitType, symbolModel: _symbolModel);
    final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: _unitType,
      isUBased: _coinType.isUBased,
      zhang: _orderModel.quantity.decimal,
      par: _symbolModel.tradeContractSize,
      price: _orderModel.quantityDisplayPrice.isNotEmpty
          ? _orderModel.quantityDisplayPrice
          : _orderModel.markPrice,
      lever: _orderModel.leverage,
    );
    String amountsText = origQtyAmount.quantityFormat(digits: _maxF);
    Color valueColor = context.cvColors().main;
    final realizedProfit = _orderModel.realizedProfit.decimal;
    if (realizedProfit > Decimal.zero) {
      valueColor = context.cvColors().green;
    } else if (realizedProfit < Decimal.zero) {
      valueColor = context.cvColors().red;
    }
    List<Widget> childrens = [
      _firstRow(),
      const SizedBox(height: 12,),
      leftTitleRightValue(
        context: context,
        title: context.l10n().futures_trust_amount, // "委托量",
        value: "$amountsText $amountsUnit",
      ),
    ];
    final price = _orderModel.price.decimal.formatString(digits: _pricePrecision);
    childrens.addAll([
      const SizedBox(height: 8,),
      leftTitleRightValue(
          context: context,
          title: context.l10n().jc_order_price, // "委托价格",
          value: price
      ),
      const SizedBox(height: 8,),
      leftTitleRightValue(
        context: context,
        title: context.l10n().realized_pnl, // "平仓盈亏",
        value: realizedPnl(),
        valueColor: valueColor,
      ),
    ]);

    // childrens.addAll([
    //   const SizedBox(height: 12),
    //   _secondRow(),
    // ]);

    // final borderSide = BorderSide(
    //   width: 1,
    //   color: context.cvColors().inputBackground,
    //   style: BorderStyle.solid,
    // );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      // decoration: BoxDecoration(
      //   border: Border(
      //     bottom: borderSide,
      //   ),
      // ),
      child: Column(
        children: childrens,
      ),
    );
  }

  Widget _firstRow() {
    // BTCUSDT 永续
    final singleShowName = widget.orderModel.symbol.toUpperCase().replaceAll("_", "");
    // 永续
    String contractTypeDec = _symbolModel.contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    //
    final createdTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));
    // "平多"
    final title = _orderModel.positionSide == "LONG" ? context.l10n().futures_close_long : context.l10n().futures_close_short;
    Color color = _orderModel.positionSide == "LONG" ? context.cvColors().red : context.cvColors().green;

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
      Container(
        margin: const EdgeInsets.only(left: 4, ),
        child: SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
              noDark: true),
          width: 16,
          height: 16,
          colorFilter: ColorFilter.mode(
              context.cvColors().textThird, BlendMode.srcIn),
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: childrens,
        ),
        const SizedBox(height: 8,),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            historyTypeSideText(
              context: context,
              type: '',
              side: title,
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


    return const Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
      ],
    );
  }

}

class MSXJCFuturesHistoryTpSlCellShimmer extends StatelessWidget {

  const MSXJCFuturesHistoryTpSlCellShimmer({
    super.key
  });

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
              Container(width: 102, height: 15, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Row(
                children: [
                  Container(width: 108, height: 11, color: context.cvColors().white).intoShimmer(context),
                  const SizedBox(width: 4.5,),
                  Image.asset(context.asset(MsximageAsset.assetWebpMsxIconsWalletIconNext), width: 5, height: 8),
                ],
              )
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 59, height: 13, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60, height: 20, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 26 + 5 + 50 + 3 + 26, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60 + 5.5 + 41, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60 + 5.5 + 41, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60 + 5.5 + 41, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60 + 5.5 + 41, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
        ],
      ),
    );
  }
}
