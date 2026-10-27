
import 'package:msx/msx_biz/msx_futures/msx_extension/msx_futures_extension.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_widgets/msx_maxwidth_container.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_state_button.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesHistoryTrackCell extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryTrackCell({
    super.key,
    required this.coinType,
    required this.orderModel,
    required this.onTap,
  });

  //
  final MSXKlineMarketType coinType;
  //
  final MSXFuturesOrderModel orderModel;
  //
  final GestureTapCallback? onTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesHistoryTrackCellState();
  }
}

class MSX_JCFuturesHistoryTrackCellState extends ConsumerState<MSXJCFuturesHistoryTrackCell> {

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
  int get _maxF {
    return MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolModel);
  }
  Decimal get _zhangOrigQty {
    return _orderModel.origQty.decimal;
  }
  String get _amountsOrigQty {
    return MSXFuturesDataCenter.zhangDecimalToShowAmounts(coinType: _coinType, symbolM: _symbolModel, zhang: _zhangOrigQty, leverage: _orderModel.leverage, price: _orderModel.quantityDisplayPrice);
  }
  //
  String get _unitText {
    return _coinType.amountsUnit(ref: ref, symbolModel: _symbolModel);
  }
  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  @override
  Widget build(BuildContext context) {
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
      const SizedBox(height: 12,),
      _thirdRow(),
      const SizedBox(height: 8,),
      _fourthRow(),
      const SizedBox(height: 8,),
      _fifthRow(),
      const SizedBox(height: 8,),
      _sijchRow(),
      const SizedBox(height: 8,),
      _secondRow(),
    ];
    return InkWell(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
    final singleShowName = widget.orderModel.symbol.toUpperCase().replaceAll("_", "");
    // 永续
    String contractTypeDec = _symbolModel?.contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    //
    final createdTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));
    // "跟踪委托/平多"
    late String type = _orderModel.getTypeText(context);
    late String side = _orderModel.getSideText2(context);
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
    var amountsText = _amountsOrigQty.quantityFormat(digits: _maxF);
    if (_orderModel.closeType == "ALL") {
      amountsText = context.l10n().futures_all_position;
    } else {
      amountsText = "$amountsText $_unitText";
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().futures_trust_amount, // "委托量",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        RichText(
          textAlign: TextAlign.left,
          text: TextSpan(
              children: [
                TextSpan(
                  text: amountsText,
                  style: valueTextStyle(context),
                ),
              ]
          ),
        )
      ],
    );
  }

  Widget _fourthRow() {
    String callbackUnitText = "%";
    String callbackVal = "";
    if (_orderModel.callback == MSXJCFuturesTrackType.ratio.callbackType) {
      // 比例
      callbackUnitText = "%";
      callbackVal = (_orderModel.callbackVal.decimal * 100.decimal).formatString(digits: 1);
    } else {
      // 价距
      callbackUnitText = _coinType.isUBased ? "USDT" : "USD";
      callbackVal = _orderModel.callbackVal.decimal.formatString(digits: 1);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().futures_callback_amplitude, // "回调幅度",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        RichText(
          textAlign: TextAlign.left,
          text: TextSpan(
              children: [
                TextSpan(
                  text: "$callbackVal $callbackUnitText",
                  style: valueTextStyle(context),
                ),
              ]
          ),
        )
      ],
    );
  }

  Widget _fifthRow() {
    Decimal stopPrice = _orderModel.stopPrice.decimal;
    String stopPriceStr = stopPrice.formatString(digits: _symbolModel.pricePrecision);
    if (stopPrice == 0.decimal) {
      stopPriceStr = "--";
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().jc_trigger_price, // "触发价格",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        RichText(
          textAlign: TextAlign.left,
          text: TextSpan(
              children: [
                TextSpan(
                  text: stopPriceStr,
                  style: valueTextStyle(context),
                ),
              ]
          ),
        )
      ],
    );
  }

  Widget _sijchRow() {
    String activatePrice = _orderModel.activatePrice(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().futures_activate_price, // "激活价格",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        RichText(
          textAlign: TextAlign.left,
          text: TextSpan(
              children: [
                TextSpan(
                  text: activatePrice,
                  style: valueTextStyle(context),
                ),
              ]
          ),
        )
      ],
    );
  }

}

class MSXJCFuturesHistoryTrackCellShimmer extends StatelessWidget {

  const MSXJCFuturesHistoryTrackCellShimmer({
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
        ],
      ),
    );
  }
}
