import 'dart:io';
import 'package:msx/msx_common/msx_order_input_validation.dart';

import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:keyboard_actions/keyboard_actions.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/generated/jc_assets.dart';

///修改现货委托单的弹窗
Future showModifyOrderDialog(BuildContext context,
    {MSXSpotOrderInfo? spotOrderInfo,
    String? initCurrentMarketPrice,
    MSXTickersChangeController? tickersChangeController,
    String? initPrice,
    String? initAmount,
    Map<String,MSXAvailable>? assets,
    required bool isCurrentMarket,
    MSXAvailableChangeController? availableChangeController,
    required MSXBizType bizType,
    MSXSpotProduct product = MSXSpotProduct.spot,
    required ValueChanged<Map<String, String?>> submitCallback}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) => WillPopScope(
            onWillPop: () async => true, //防止点击返回按键
            child: AnimatedPadding(
              padding: MediaQuery.of(context).viewInsets,
              duration: const Duration(milliseconds: 50),
              child: MSXModifyOrderDialog(
                spotOrderInfo: spotOrderInfo,
                isCurrentMarket: isCurrentMarket,
                initCurrentMarketPrice: initCurrentMarketPrice,
                tickersChangeController: tickersChangeController,
                initPrice: initPrice,
                initAmount: initAmount,
                assets: assets,
                availableChangeController: availableChangeController,
                submitCallback: submitCallback,
                bizType: bizType,
                product: product,
              ),
            ),
          ));
}

class MSXModifyOrderDialog extends StatefulWidget {
  const MSXModifyOrderDialog(
      {super.key,
      this.spotOrderInfo,
      this.tickersChangeController,
      required this.isCurrentMarket,
      this.initCurrentMarketPrice,
      this.initPrice,
      this.initAmount,
      this.assets,
      this.availableChangeController,
      required this.submitCallback,
      required this.bizType,
      this.product = MSXSpotProduct.spot});


  final ValueChanged<Map<String, String?>> submitCallback;

  final MSXAvailableChangeController? availableChangeController;

  //可用
  final Map<String,MSXAvailable>? assets;

  final String? initCurrentMarketPrice;

  final MSXSpotOrderInfo? spotOrderInfo;

  final MSXTickersChangeController? tickersChangeController;

  final bool isCurrentMarket;

  final String? initPrice;
  final String? initAmount;

  final MSXBizType bizType;
  final MSXSpotProduct product;
  @override
  State<StatefulWidget> createState() => MSXModifyOrderDialogState();
}

class MSXModifyOrderDialogState extends State<MSXModifyOrderDialog>
    with MSXTickerListener {
  late MSXTickerRepository _tickersRepository;

  //最新价
  String? close;

  late TextEditingController _textEditingPriceController;
  late FocusNode _focusPriceNode;
  bool hadFocusPrice = false;

  late TextEditingController _textEditingAmountController;
  late FocusNode _focusAmountNode;
  bool hadFocusAmount = false;

  MSXSpotMarketConfig? _config;

  //最大买入，卖出数量
  // String? _maxAmount;
  //
  // Map<String,MSXAvailable>? _assets;

  @override
  void initState() {
    super.initState();
    // _assets = widget.assets;
    // widget.availableChangeController?.addListener(() {
    //   if (widget.availableChangeController?.asset != null) {
    //     _assets = widget.availableChangeController?.asset;
    //     setMaxValue(price: _textEditingPriceController.text);
    //     if (_textEditingAmountController.text.isNotEmpty &&
    //         _maxAmount.isNotNullOrEmpty) {
    //       if (_textEditingAmountController.text.toDouble() >
    //           _maxAmount!.toDouble()) {
    //         _maxAmount?.let((self) {
    //           _textEditingAmountController.text = self;
    //           _textEditingAmountController.selection = TextSelection(
    //               affinity: TextAffinity.downstream,
    //               extentOffset: _textEditingAmountController.text.length,
    //               baseOffset: _textEditingAmountController.text.length);
    //         });
    //       }
    //     }
    //   }
    // });
    _tickersRepository = MSXSpotTickerRepository(delegate: this, product: widget.product);
    _config = MSXSpotMarketConfigRepository.forProduct(widget.product)
        .getSpotMarketConfig(symbol: widget.spotOrderInfo?.symbol ?? '');

    if (widget.isCurrentMarket) {
      setState(() {
        close = widget.initCurrentMarketPrice;
      });
    } else {
      _startWsFollow();
    }
    widget.tickersChangeController?.addListener(() {
      if (widget.isCurrentMarket) {
        setState(() {
          widget.tickersChangeController?.mNewPrice
              ?.let((self) => close = self);
        });
      }
    });

    _textEditingPriceController = TextEditingController();
    widget.initPrice
        ?.toDecimalString(
          scale: _config?.pricePrecision ?? 8,
          isNeedGroupSeparator: false,
        )
        ?.let((self) => _textEditingPriceController.text = self);
    _focusPriceNode = FocusNode();
    // _textEditingPriceController.addListener(() {
    //   setMaxValue(price: _textEditingPriceController.text);
    // });
    _focusPriceNode.addListener(() {
      setState(() {
        hadFocusPrice = _focusPriceNode.hasFocus;
      });
    });

    _textEditingAmountController = TextEditingController();
    widget.initAmount
        ?.toDecimalString(
          scale: _config?.quantityPrecision ?? 8,
          isNeedGroupSeparator: false,
        )
        ?.let((self) => _textEditingAmountController.text = self);
    _focusAmountNode = FocusNode();
    // _textEditingAmountController.addListener(() {
    //   if (_textEditingAmountController.text.isNotEmpty &&
    //       _maxAmount.isNotNullOrEmpty) {
    //     if (_textEditingAmountController.text.toDouble() >
    //         _maxAmount!.toDouble()) {
    //       _textEditingAmountController.text = _maxAmount!;
    //       _textEditingAmountController.selection = TextSelection(
    //           affinity: TextAffinity.downstream,
    //           extentOffset: _textEditingAmountController.text.length,
    //           baseOffset: _textEditingAmountController.text.length);
    //     }
    //   }
    // });
    _focusAmountNode.addListener(() {
      setState(() {
        hadFocusAmount = _focusAmountNode.hasFocus;
      });
    });

    // setMaxValue(price: widget.initPrice);
  }

  // void setMaxValue({String? price}) {
  //   if (widget.spotOrderInfo?.side == Side.buy.value) {
  //     getMaxBuyAmount(price: price);
  //   } else {
  //     getMaxSellAmount();
  //   }
  // }

  @override
  void dispose() {
    super.dispose();
    if (!widget.isCurrentMarket) {
      _stopWsFollow();
    }
  }

  void _startWsFollow() {
    widget.spotOrderInfo?.symbol
        ?.let((self) => _tickersRepository.startTickerFollow(symbol: self));
  }

  void _stopWsFollow() {
    _tickersRepository.stopTickerFollow();
  }

  // 两类现货改单均拦截空值与非正数；保留零值输入以便继续键入 0.1 等小数。
  // 键入、粘贴与初始回填均实时展示对应字段错误，提交时再次检查原始输入。
  bool _hasInvalidRequiredInput(TextEditingController controller) {
    return msxHasInvalidOrderInput(controller.text.doubleSubmit());
  }

  void _onInputChanged(String value) {
    setState(() {});
  }

  // 错误紧随对应输入框展示，不占用原有 46px 输入行和右侧币种单位的空间。
  Widget _inputError(String message, Key key) => Padding(
    key: key,
    padding: const EdgeInsets.only(top: 6),
    child: Text(message,
      style: context.h4().copyWith(color: context.cvColors().negative)),
  );

  @override
  Widget build(BuildContext context) {
    var quantityPrecision = _config?.quantityPrecision ?? 8;
    var pricePrecision = _config?.pricePrecision ?? 8;
    final invalidPrice = _hasInvalidRequiredInput(_textEditingPriceController);
    final invalidAmount = _hasInvalidRequiredInput(_textEditingAmountController);
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
            child: Padding(
                padding: EdgeInsets.fromLTRB(
                    16, 20, 16, Platform.isAndroid ? 20 : 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(
                          context.l10n().modify_order,
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: context.cvColors().textFirst),
                        )),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Image.asset(
                              width: 20,
                              height: 20,
                              context.asset(
                                  MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                        )
                      ],
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    Row(
                      children: [
                        Text(_config?.displayName ?? '', style: context.h7()),
                        const SizedBox(
                          width: 4,
                        ),
                        Text(
                          widget.spotOrderInfo?.side == MSXSpotTradeSide.buy
                              ? context.l10n().flutter_buy
                              : context.l10n().flutter_sell,
                          style: context.h7().copyWith(
                              color: widget.spotOrderInfo?.side == MSXSpotTradeSide.buy
                                  ? context.cvColors().positive
                                  : context.cvColors().negative),
                        )
                      ],
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(context.l10n().jc_last_price,
                            style: context.h4().copyWith(height: 1)),
                        Text(
                          '${close?.toDecimalString(minDigits: _config?.pricePrecision ?? 18,scale: _config?.pricePrecision ?? 18) ?? ''} ${_config?.quoteCurrency?.toUpperCase()}',
                          style: context.h8().copyWith(
                              color: context.cvColors().textFirst),
                        )
                      ],
                    ),
                    Container(
                      height: 46,
                      margin: const EdgeInsets.only(top: 8),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      width: double.infinity,
                      decoration: BoxDecoration(
                          color: context.cvColors().inputBackground,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                              color: hadFocusPrice
                                  ? context.cvColors().main
                                  : context.cvColors().bgFirst)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: KeyboardActions(
                              config: buildConfig(context: context, focusNode: _focusPriceNode),
                              child: Center(
                                child: TextField(
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [
                                    MSXNumberTextInputFormatter(
                                        decimalSeparator:
                                            MSXAppInfoManager().decimalSeparator(),
                                        groupSeparator:
                                            MSXAppInfoManager().groupSeparator(),
                                        decimalDigits: pricePrecision),
                                  ],
                                  autofocus: false,
                                  minLines: 1,
                                  controller: _textEditingPriceController,
                                  onChanged: _onInputChanged,
                                  focusNode: _focusPriceNode,
                                  style: context.h8().copyWith(
                                      height: 1,
                                      color:
                                          context.cvColors().textFirst),
                                  decoration: InputDecoration(
                                      isCollapsed: true,
                                      border: InputBorder.none,
                                      hintText: context.l10n().jc_order_price,
                                      hintStyle: context.h8().copyWith(
                                          height: 1,
                                          color: context
                                              .cvColors()
                                              .textDisable,
                                          fontWeight: MSXFontWeightXT.medium),
                                      counterText: ''),
                                ),
                              ),
                            ),
                          ),
                          Text(_config?.quoteCurrency?.toUpperCase() ?? '',
                              style: context.h8().copyWith(
                                  height: 1,
                                  color:
                                      context.cvColors().textFirst,
                                  fontWeight: MSXFontWeightXT.medium)),
                        ],
                      ),
                    ),
                    if (invalidPrice) _inputError(
                      context.l10n().spot_modify_order_price_must_be_positive,
                      const ValueKey('modify-order-price-error')),
                    Container(
                      height: 46,
                      margin: const EdgeInsets.only(top: 8),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      width: double.infinity,
                      decoration: BoxDecoration(
                          color: context.cvColors().inputBackground,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                              color: hadFocusAmount
                                  ? context.cvColors().main
                                  : context.cvColors().bgFirst)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: KeyboardActions(
                              config: buildConfig(context: context, focusNode: _focusAmountNode),
                              child: Center(
                                child: TextField(
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [
                                    MSXNumberTextInputFormatter(
                                        decimalSeparator:
                                            MSXAppInfoManager().decimalSeparator(),
                                        groupSeparator:
                                            MSXAppInfoManager().groupSeparator(),
                                        decimalDigits: quantityPrecision),
                                  ],
                                  autofocus: false,
                                  minLines: 1,
                                  controller: _textEditingAmountController,
                                  onChanged: _onInputChanged,
                                  focusNode: _focusAmountNode,
                                  style: context.h8().copyWith(
                                      height: 1,
                                      color:
                                          context.cvColors().textFirst),
                                  decoration: InputDecoration(
                                      isCollapsed: true,
                                      border: InputBorder.none,
                                      hintText: context.l10n().count,
                                      hintStyle: context.h8().copyWith(
                                          height: 1,
                                          color: context
                                              .cvColors()
                                              .textDisable,
                                          fontWeight: MSXFontWeightXT.medium),
                                      counterText: ''),
                                ),
                              ),
                            ),
                          ),
                          Text(_config?.baseCurrency?.toUpperCase() ?? '',
                              style: context.h8().copyWith(
                                  height: 1,
                                  fontWeight: MSXFontWeightXT.medium,
                                  color: context
                                      .cvColors()
                                      .textFirst)),
                          // const SizedBox(
                          //   width: 5,
                          // ),
                          // InkWell(
                          //   onTap: () {
                          //     _maxAmount?.let((self) {
                          //       _textEditingAmountController.text = self;
                          //       _textEditingAmountController.selection =
                          //           TextSelection(
                          //               affinity: TextAffinity.downstream,
                          //               extentOffset:
                          //                   _textEditingAmountController
                          //                       .text.length,
                          //               baseOffset: _textEditingAmountController
                          //                   .text.length);
                          //     });
                          //   },
                          //   child: Text(
                          //     context.l10n().all,
                          //     style: context.h8().copyWith(
                          //           height: 1,
                          //           color: context.cvColors().main,
                          //           fontWeight: MSXFontWeightXT.medium,
                          //         ),
                          //   ),
                          // )
                        ],
                      ),
                    ),
                    if (invalidAmount) _inputError(
                      context.l10n().spot_modify_order_quantity_must_be_positive,
                      const ValueKey('modify-order-quantity-error')),
                    // Padding(
                    //   padding: const EdgeInsets.only(top: 6.0),
                    //   child: Text.rich(
                    //     TextSpan(
                    //       children: [
                    //         TextSpan(
                    //             text: widget.spotOrderInfo?.side ==  Side.buy.value
                    //                 ? context.l10n().maximum_purchase_quantity
                    //                 : context.l10n().maximum_sales_quantity,
                    //             style: context.h4().copyWith(height: 1)),
                    //         TextSpan(
                    //             text:
                    //                 '${_maxAmount?.toDecimalString() ?? '--'} ${_config?.baseCurrency?.toUpperCase() ?? ''}',
                    //             style: context.h4().copyWith(
                    //                 height: 1,
                    //                 color: context
                    //                     .cvColors()
                    //                     .textFirst)),
                    //       ],
                    //     ),
                    //   ),
                    // ),
                    Container(
                      margin: const EdgeInsets.only(top: 30),
                      child: InkWell(
                        onTap: invalidPrice || invalidAmount ? null : () {
                          // 提交前仍检查当前值；错误已在输入框下方展示，不再弹 Toast。
                          if (_hasInvalidRequiredInput(_textEditingPriceController) ||
                              _hasInvalidRequiredInput(_textEditingAmountController)) {
                            return;
                          }
                          Map<String,String?> map = {
                            'orderId':widget.spotOrderInfo?.orderId,
                            'price':_textEditingPriceController.text,
                            'quantity':_textEditingAmountController.text,
                          };

                          widget.submitCallback.call(map);
                        },
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          width: double.infinity,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().main,
                              borderRadius: BorderRadius.circular(3)),
                          child: Text(context.l10n().confirm,
                              style: context.h2().copyWith(
                                  color: context.cvColors().textBlack,
                                  fontWeight: MSXFontWeightXT.medium2)),
                        ),
                      ),
                    )
                  ],
                )),
          )
        ],
      ),
    );
  }

  // //最大购买数量 = （当前订单委托价格 * 委托数量 + 剩余可用）/输入委托价格
  // void getMaxBuyAmount({String? price}) {
  //   if (price.isNullOrEmpty || price!.doubleSubmit().toDouble() == 0) {
  //     setState(() {
  //       _maxAmount = null;
  //     });
  //   }
  //   var orderPrice = Decimal.parse(widget.spotOrderInfo?.price ?? '0');
  //   var orderAmount = Decimal.parse(widget.spotOrderInfo?.origQty ?? '0');
  //
  //   String? quoteAvailable;
  //   if(widget.bizType == MSXBizType.spot){
  //     //现货-当前币种的可用资产
  //     var symbolConfig = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: widget.spotOrderInfo?.symbol ?? '');
  //     quoteAvailable= _assets?[symbolConfig?.quoteCurrency ?? '']?.quoteAvailable;
  //   }
  //   if(widget.bizType == MSXBizType.lever){
  //     //杠杆-当前市场的计价币种可用资产
  //     quoteAvailable= _assets?[widget.spotOrderInfo?.symbol]?.quoteAvailable;
  //   }
  //   var availableAmount = Decimal.parse(quoteAvailable ?? '0');
  //   var inputPrice = Decimal.parse(price!.doubleSubmit());
  //   var s1 = orderPrice * orderAmount + availableAmount;
  //   var result = (s1 / inputPrice).toDouble().toString().toDecimalString(
  //       isNeedGroupSeparator: false,
  //       mode: MSXRoundingMode.floor,
  //       scale: _config?.quantityPrecision ?? 8);
  //   setState(() {
  //     result?.let((self) => _maxAmount = self);
  //   });
  // }
  //
  // //最大出售数量 = 当前委托单数量 + 剩余可用数量
  // void getMaxSellAmount() {
  //   var orderAmount = widget.spotOrderInfo?.origQty ?? '0';
  //   String? baseAvailable;
  //   if(widget.bizType == MSXBizType.spot){
  //     //现货-当前币种的可用资产
  //     var symbolConfig = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: widget.spotOrderInfo?.symbol ?? '');
  //     baseAvailable= _assets?[symbolConfig?.baseCurrency ?? '']?.baseAvailable;
  //   }
  //   if(widget.bizType == MSXBizType.lever){
  //     //杠杆-当前市场的计价币种可用资产
  //     baseAvailable= _assets?[widget.spotOrderInfo?.symbol]?.baseAvailable;
  //   }
  //   var availableAmount = baseAvailable ?? '0';
  //   double maxValue = orderAmount.toDouble() + availableAmount.toDouble();
  //   setState(() {
  //     _maxAmount = maxValue.toDecimalString(
  //         mode: MSXRoundingMode.floor,
  //         isNeedGroupSeparator: false,
  //         scale: _config?.quantityPrecision ?? 8);
  //   });
  // }

  @override
  void didReceiveMarkIndexPriceData(MSXFuturesMarkIndexPrice data) {}

  @override
  void didReceiveTickerData(MSXTickerModel data) {
    if (data.symbol == widget.spotOrderInfo?.symbol) {
      setState(() {
        data.close?.let((self) => close = self);
      });
    }
  }
}
