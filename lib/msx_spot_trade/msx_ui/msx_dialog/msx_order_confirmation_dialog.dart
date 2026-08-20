import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

Future showOrderConfirmationDialog(BuildContext context,
    {String? symbol,
    MSXSpotMarketConfig? symbolConfig,
    int? state,
    required MSXSpotDoOrderModel orderType,
    String? triggerPrice,
    String? price,
    String? amount,
    String? volume,
    String? fee,
    String? total,
    String? serialId,
    String? esFee, //预估手续费
    required int amountIndex,
    required MSXJCFuturesTrackType trackType,
    String? trackTypeValue, //回调幅度的值
    String? activationPrice //激活价格
    }) {
  return showModalBottomSheet(
      isScrollControlled: false,
      isDismissible: true,
      enableDrag: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXOrderConfirmationDialog(
            symbol: symbol,
            symbolConfig: symbolConfig,
            state: state,
            orderType: orderType,
            triggerPrice: triggerPrice,
            price: price,
            amount: amount,
            volume: volume,
            fee: fee,
            esFee: esFee,
            total: total,
            serialId: serialId,
            amountIndex: amountIndex,
            trackType: trackType,
            activationPrice: activationPrice,
            trackTypeValue: trackTypeValue);
      });
}

class MSXOrderConfirmationDialog extends StatefulWidget {
  final String? symbol; //市场名称

  final int? state; //买入，卖出
  final MSXSpotDoOrderModel orderType; //限价单，市价单,止盈止损，跟踪委托
  final String? triggerPrice; //触发价
  final String? price; //委托价格
  final String? amount; //数量
  final String? volume; //成交额
  final String? fee; //手续费

  final String? total; //总计
  final String? serialId; //id
  final String? esFee; //预估手续费
  final MSXSpotMarketConfig? symbolConfig;

  final int amountIndex;
  //跟踪委托
  final MSXJCFuturesTrackType trackType; //跟踪委托类型

  final String? activationPrice; //激活价格
  final String? trackTypeValue; //回调幅度的值
  const MSXOrderConfirmationDialog(
      {super.key,
      this.symbol,
      this.symbolConfig,
      this.state,
      required this.orderType,
      this.triggerPrice,
      this.price,
      this.amount,
      this.volume,
      this.fee,
      this.total,
      this.serialId,
      this.esFee,
      required this.amountIndex,
      required this.trackType,
      this.activationPrice,
      this.trackTypeValue});

  @override
  State<StatefulWidget> createState() => MSXOrderConfirmationDialogState();
}

class MSXOrderConfirmationDialogState
    extends State<MSXOrderConfirmationDialog> {
  bool checkBox = false;

  @override
  Widget build(BuildContext context) {
    String baseCurrency = MSXCurrencyConfigRepository()
            .getCurrencyConfig(
                currency: widget.symbolConfig?.baseCurrency ?? '')
            ?.displayName ??
        '';
    String quoteCurrency = MSXCurrencyConfigRepository()
            .getCurrencyConfig(
                currency: widget.symbolConfig?.quoteCurrency ?? '')
            ?.displayName ??
        '';

    return SafeArea(
      child: Wrap(
        children: [
          Padding(
              padding:
                  EdgeInsets.only(bottom: kJCScreenUtil.sheetBottomPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: MSXUIConstants.px_16),
                    child: Column(
                      children: [
                        MSXCommonDialogHeaderWidget(
                          title: context.l10n().jc_order_confirmation,
                          titleOnLeft: true,
                          isShowCloseBtn: false,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Text('$baseCurrency/$quoteCurrency',
                                style: context.font16().copyWith(
                                    fontWeight: FontWeight.w600, height: 1)),
                            const SizedBox(
                              width: 6,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                  color: widget.state == 0
                                      ? context.cvColors().positiveA10
                                      : context.cvColors().negativeA10,
                                  borderRadius: BorderRadius.circular(4)),
                              child: Text(
                                widget.state == 0
                                    ? context.l10n().flutter_buy
                                    : context.l10n().flutter_sell,
                                style: (widget.state == 0
                                        ? context.cvColors().positive
                                        : context.cvColors().negative)
                                    .s12W500,
                              ),
                            )
                          ],
                        ),
                        MSXJCTitleValueRowWidget(
                            title: context.l10n().jc_type,
                            marginTop: MSXUIConstants.px_20,
                            titleStyle: context.cvColors().textThird.s14W400,
                            valueStyle: context.cvColors().textFirst.s14W500,
                            value: (widget.symbolConfig?.isCallAuction ?? false)
                                ? context.l10n().trade_listing_title
                                : widget.orderType.getTypeName(context)),
                        Visibility(
                            visible:
                                widget.orderType == MSXSpotDoOrderModel.tracking,
                            child: MSXJCTitleValueRowWidget(
                              title: context.l10n().futures_callback_amplitude,
                              marginTop: 10,
                              titleStyle:
                                  context.cvColors().textThird.s14W400,
                              valueStyle:
                                  context.cvColors().textFirst.s14W500,
                              value: widget.trackType ==
                                      MSXJCFuturesTrackType.ratio
                                  ? '${widget.trackTypeValue}%'
                                  : '${widget.trackTypeValue} $quoteCurrency',
                            )),
                        Visibility(
                            visible:
                                widget.orderType == MSXSpotDoOrderModel.profitLoss,
                            child: MSXJCTitleValueRowWidget(
                              title: context.l10n().jc_trigger_price,
                              marginTop: 10,
                              titleStyle:
                                  context.cvColors().textThird.s14W400,
                              valueStyle:
                                  context.cvColors().textFirst.s14W500,
                              value: '${widget.triggerPrice} $quoteCurrency',
                            )),
                        Offstage(
                          offstage:
                              widget.orderType == MSXSpotDoOrderModel.tracking,
                          child: MSXJCTitleValueRowWidget(
                              title: context.l10n().jc_order_price,
                              marginTop: 10,
                              titleStyle:
                                  context.cvColors().textThird.s14W400,
                              valueStyle:
                                  context.cvColors().textFirst.s14W500,
                              value: widget.orderType != MSXSpotDoOrderModel.market
                                  ? '${widget.price} $quoteCurrency'
                                  : context.l10n().market_price),
                        ),
                        Visibility(
                          visible:
                              (widget.orderType == MSXSpotDoOrderModel.limit ||
                                      widget.orderType ==
                                          MSXSpotDoOrderModel.profitLoss) ||
                                  widget.amountIndex == 0,
                          child: MSXJCTitleValueRowWidget(
                            title: context.l10n().count,
                            marginTop: 10,
                            titleStyle: context.cvColors().textThird.s14W400,
                            valueStyle: context.cvColors().textFirst.s14W500,
                            value: '${widget.amount} $baseCurrency',
                          ),
                        ),
                        Visibility(
                          visible:
                              ((widget.orderType == MSXSpotDoOrderModel.limit ||
                                      widget.orderType ==
                                          MSXSpotDoOrderModel.profitLoss) ||
                                  widget.amountIndex == 1),
                          child: MSXJCTitleValueRowWidget(
                              title: context.l10n().spot_entrust_amount_title,
                              marginTop: 10,
                              titleStyle:
                                  context.cvColors().textThird.s14W400,
                              valueStyle:
                                  context.cvColors().textFirst.s14W500,
                              value:
                                  '${widget.orderType == MSXSpotDoOrderModel.limit || widget.orderType == MSXSpotDoOrderModel.profitLoss ? widget.volume : widget.amount} $quoteCurrency'),
                        ),
                        Visibility(
                            visible: widget.activationPrice != null,
                            child: MSXJCTitleValueRowWidget(
                              title: context.l10n().futures_activate_price,
                              marginTop: 10,
                              titleStyle:
                                  context.cvColors().textThird.s14W400,
                              valueStyle:
                                  context.cvColors().textFirst.s14W500,
                              value: '${widget.activationPrice} $quoteCurrency',
                            )),
                        MSXJCTitleValueRowWidget(
                            title: context.l10n().estimated_fee,
                            marginTop: 10,
                            titleStyle: context.cvColors().textThird.s14W400,
                            valueStyle: context.cvColors().textFirst.s14W500,
                            value:
                                '${widget.esFee ?? '--'} ${widget.state == 0 ? baseCurrency : quoteCurrency}'),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_20,
                  ),
                  // MSXCommonDividerLine(),
                  const SizedBox(
                    height: MSXUIConstants.px_10,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: MSXUIConstants.px_16),
                    child: Column(
                      children: [
                        MSXCheckboxView(
                          value: checkBox,
                          onChanged: (value) {
                            setState(() {
                              checkBox = value!;
                            });
                          },
                          title: context.l10n().no_tips_reset,
                          textStyle: context.cvColors().textSecond.s12W400,
                          isAutoSize: true,
                        ),
                        const SizedBox(
                          height: MSXUIConstants.px_12,
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop({'isChecked': checkBox});
                          },
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                // color: context.cvColors().bgInversePrimary
                              color: context.cvColors().main
                            ),
                            width: double.infinity,
                            child: Text(context.l10n().jc_sure,
                                style: context.cvColors().black.s16W500),
                          ),
                        )
                      ],
                    ),
                  ),
                ],
              ))
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
  }
}
