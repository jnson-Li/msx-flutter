import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

/// 股票下单确认弹框
Future showStockOrderConfirmationDialog(BuildContext context,
    {String? symbol,
    MSXSpotMarketConfig? symbolConfig,
    int? state,
    required MSXSpotDoOrderModel orderType,
    String? triggerPrice,
    String? price,
    String? amount,
    String? volume}) {
  return showModalBottomSheet(
      isScrollControlled: false,
      isDismissible: true,
      enableDrag: true,
      barrierColor: context.cvColors().toastBackground,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXStockOrderConfirmationDialog(
          symbol: symbol,
          symbolConfig: symbolConfig,
          state: state,
          orderType: orderType,
          price: price,
          amount: amount,
          volume: volume,
        );
      });
}

class MSXStockOrderConfirmationDialog extends StatefulWidget {
  final String? symbol; //市场名称
  final int? state; //买入，卖出
  final MSXSpotDoOrderModel orderType; //限价单，市价单,止盈止损，跟踪委托
  final String? price; //委托价格
  final String? amount; //数量
  final String? volume; //成交额
  final MSXSpotMarketConfig? symbolConfig;

  const MSXStockOrderConfirmationDialog(
      {super.key,
      this.symbol,
      this.symbolConfig,
      this.state,
      required this.orderType,
      this.price,
      this.amount,
      this.volume});

  @override
  State<StatefulWidget> createState() =>
      MSXStockOrderConfirmationDialogState();
}

class MSXStockOrderConfirmationDialogState
    extends State<MSXStockOrderConfirmationDialog> {
  bool checkBox = false;

  /// 数量单位
  String get amountUnit {
    return widget.symbolConfig?.stockMarketType == MSXStockMarketType.hk
        ? context.l10n().stock_unit_lots
        : context.l10n().stock_unit_shares;
  }

  @override
  Widget build(BuildContext context) {
    String baseCurrency = stocksDataController
            .getStockCurrency(widget.symbolConfig?.baseCurrency ?? '')
            ?.displayName ??
        '';
    String quoteCurrency = stocksDataController
            .getStockCurrency(widget.symbolConfig?.quoteCurrency ?? '')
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
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                  maxWidth: kJCScreenUtil.screenWidth - 130),
                              child: AutoSizeText(
                                '$baseCurrency/$quoteCurrency',
                                style: context.cvColors().textFirst.s16W600,
                                maxLines: 10,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                            Text(
                                '${widget.symbolConfig?.baseCurrency?.toUpperCase() ?? ''}.${widget.symbolConfig?.market ?? ''}', // ws不停的变动的
                                style: context.cvColors().textThird.s12W600,
                                strutStyle: const StrutStyle(
                                  forceStrutHeight: true,
                                )),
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
                            value: widget.orderType.getTypeName(context)),
                        MSXJCTitleValueRowWidget(
                            title: context.l10n().jc_order_price,
                            marginTop: 10,
                            titleStyle: context.cvColors().textThird.s14W400,
                            valueStyle: context.cvColors().textFirst.s14W500,
                            value: widget.orderType != MSXSpotDoOrderModel.market
                                ? '${widget.price} $quoteCurrency'
                                : context.l10n().market_price),
                        MSXJCTitleValueRowWidget(
                          title: context.l10n().count,
                          marginTop: 10,
                          titleStyle: context.cvColors().textThird.s14W400,
                          valueStyle: context.cvColors().textFirst.s14W500,
                          value: '${widget.amount} $amountUnit',
                        ),
                        Visibility(
                          visible: widget.orderType == MSXSpotDoOrderModel.limit,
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
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_30,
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
                                borderRadius: BorderRadius.circular(24),
                                color: context.cvColors().bgInversePrimary),
                            width: double.infinity,
                            child: Text(context.l10n().jc_sure,
                                style: context
                                    .cvColors()
                                    .textInverseMain
                                    .s16W500),
                          ),
                        )
                      ],
                    ),
                  ),
                ],
              ),
          )
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
  }
}
