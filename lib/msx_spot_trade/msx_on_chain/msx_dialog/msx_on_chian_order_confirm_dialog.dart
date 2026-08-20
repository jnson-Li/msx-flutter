import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';

/// 链上交易下单确认弹框
Future showOnChainOrderConfirmationDialog(BuildContext context,
    {MSXOnChainTokenDetailModel? onChainDetailModel,
    String? symbol,
    String? chain,
    String? chainCoinSymbol,
    int? state,
    String? price,
    String? amount,
    String? volume,
    String? fee,
    String? totalOrderAmount,
    String? esFee,
    String? qty,
    String? avaiable,
    String? estimatedAcquisition}) {
  return showModalBottomSheet(
      isScrollControlled: false,
      isDismissible: true,
      enableDrag: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXOnChianOrderConfirmDialog(
            onChainDetailModel: onChainDetailModel,
            symbol: symbol,
            chain: chain,
            chainCoinSymbol: chainCoinSymbol,
            state: state,
            price: price,
            amount: amount,
            esFee: esFee,
            totalOrderAmount: totalOrderAmount,
            qty: qty,
            avaiable: avaiable,
            estimatedAcquisition: estimatedAcquisition);
      });
}

class MSXOnChianOrderConfirmDialog extends StatefulWidget {
  const MSXOnChianOrderConfirmDialog(
      {super.key,
      this.onChainDetailModel,
      this.symbol,
      this.chain,
      this.chainCoinSymbol,
      this.state,
      this.price,
      this.amount,
      this.totalOrderAmount,
      this.esFee,
      this.qty,
      this.avaiable,
      this.estimatedAcquisition});

  /// 币对详情
  final MSXOnChainTokenDetailModel? onChainDetailModel;

  ///市场名称
  final String? symbol;
  final String? chain;
  final String? chainCoinSymbol;

  ///买入，卖出
  final int? state;

  ///委托价格
  final String? price;

  /// 委托金额
  final String? amount;

  /// 预估买入数量
  final String? qty;

  //订单总额
  final String? totalOrderAmount;

  //预估手续费
  final String? esFee;

  /// 可用
  final String? avaiable;

  /// 预估买入/预估获得
  final String? estimatedAcquisition;

  @override
  State<StatefulWidget> createState() => MSXOnChianOrderConfirmDialogState();
}

class MSXOnChianOrderConfirmDialogState extends State<MSXOnChianOrderConfirmDialog> {
  bool checkBox = false;

  String get symbolName {
    return widget.symbol ?? '';
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Wrap(
        children: [
          Padding(
              padding: EdgeInsets.only(bottom: kJCScreenUtil.sheetBottomPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
                    child: Column(
                      children: [
                        MSXCommonDialogHeaderWidget(
                          title: context.l10n().jc_order_confirmation,
                          isShowCloseBtn: true,
                        ),
                        Row(
                          children: [
                            MSXOnChainSymbolAvatarWidget(
                              name: widget.onChainDetailModel?.symbol ?? '',
                              chainName: widget.onChainDetailModel?.chain ?? '',
                              symbolImage: widget.onChainDetailModel?.image,
                              chainImage: widget.onChainDetailModel?.chainImage,
                              height: 30,
                              width: 30,
                              chainWidth: 14,
                              chainHeight: 14,
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                            Text('$symbolName',
                                style: context.font18().copyWith(
                                    fontWeight: MSXFontWeightXT.medium, height: 1)),
                            const SizedBox(
                              width: 6,
                            ),
                            Text(
                                widget.state == 0
                                    ? '${context.l10n().market_price}/${context.l10n().flutter_buy}'
                                    : '${context.l10n().market_price}/${context.l10n().flutter_sell}',
                                style: context.font14().copyWith(
                                      fontWeight: MSXFontWeightXT.medium,
                                      height: 1,
                                      color: widget.state == 0
                                          ? context.cvColors().positive
                                          : context.cvColors().negative,
                                    ))
                          ],
                        ),
                        MSXJCTitleValueRowWidget(
                            title: context.l10n().jc_order_price,
                            marginTop: MSXUIConstants.px_26,
                            valueStyle: context.font14().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXFontWeightXT.medium,
                                height: 1),
                            value: context.l10n().market_price),
                        ..._buildContentWidget()
                      ],
                    ),
                  ),
                  SizedBox(
                    height: MSXUIConstants.px_20,
                  ),
                  MSXCommonDividerLine(),
                  SizedBox(
                    height: MSXUIConstants.px_20,
                  ),
                  _buildContent2Widget(),
                  SizedBox(
                    height: MSXUIConstants.px_20,
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
                    child: Column(
                      children: [
                        MSXCheckboxView(
                          value: checkBox,
                          isCenter: true,
                          paddingTop: 0,
                          onChanged: (value) {
                            setState(() {
                              checkBox = value!;
                            });
                          },
                          title: context.l10n().no_tips_reset,
                          textStyle: context.font14().copyWith(
                              color: context.cvColors().textSecond),
                          isAutoSize: true,
                        ),
                        SizedBox(
                          height: MSXUIConstants.px_16,
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop({'isChecked': checkBox});
                          },
                          child: Container(
                            height: MSXUIConstants.px_48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                color: context.cvColors().main),
                            width: double.infinity,
                            child: Text(context.l10n().jc_sure,
                                style: context.font16().copyWith(
                                    color:
                                        context.cvColors().textFirstWhiteBlack,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                        // SizedBox(
                        //   height: MSXUIConstants.px_16,
                        // ),
                      ],
                    ),
                  ),
                ],
              ))
        ],
      ),
    );
  }

  List<Widget> _buildContentWidget() {
    List<Widget> itemChildren = [];
    if (widget.state == 0) {
      itemChildren = [
        MSXJCTitleValueRowWidget(
            title: context.l10n().amount,
            marginTop: MSXUIConstants.px_14,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
                height: 1),
            value:
                '${widget.amount ?? '--'} ${widget.chainCoinSymbol}'),
        MSXJCTitleValueRowWidget(
            title: context.l10n().on_chain_trade_est_buy,
            marginTop: MSXUIConstants.px_14,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
                height: 1),
            value: '${widget.qty ?? '--'} ${widget.symbol}'),
        MSXJCTitleValueRowWidget(
            title: context.l10n().on_chain_trade_order_trading_fee,
            marginTop: MSXUIConstants.px_14,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
                height: 1),
            value: '${widget.esFee ?? '--'} ${widget.chainCoinSymbol}')
      ];
    } else {
      itemChildren = [
        MSXJCTitleValueRowWidget(
            title: context.l10n().count,
            marginTop: MSXUIConstants.px_14,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
                height: 1),
            value: '${widget.amount} ${symbolName}'),
        MSXJCTitleValueRowWidget(
            title: context.l10n().on_chain_trade_order_trading_fee,
            marginTop: MSXUIConstants.px_14,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
                height: 1),
            value: '${widget.esFee ?? '--'} ${widget.chainCoinSymbol}')
      ];
    }
    return itemChildren;
  }

  Widget _buildContent2Widget() {
    List<Widget> itemChildren = [];
    if (widget.state == 0) {
      itemChildren = [
        MSXJCTitleValueRowWidget(
            title: context.l10n().on_chain_trade_order_total_amount,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
                height: 1),
            value: '${widget.totalOrderAmount ?? '--'} ${widget.chainCoinSymbol}'),
        MSXJCTitleValueRowWidget(
            title: context.l10n().available,
            marginTop: MSXUIConstants.px_14,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
                height: 1),
            value: '${widget.avaiable ?? '--'} ${widget.chainCoinSymbol}'),
      ];
    } else {
      itemChildren = [
        MSXJCTitleValueRowWidget(
            title: context.l10n().on_chain_trade_est_receive,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
                height: 1),
            value: '${widget.estimatedAcquisition ?? '--'} ${widget.chainCoinSymbol}'),
      ];
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [...itemChildren],
      ),
    );
  }
}
