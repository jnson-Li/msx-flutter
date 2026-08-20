import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_balance_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXStockConvertPage extends StatefulWidget {
  MSXStockConvertPage({
    super.key,
  });

  @override
  State<MSXStockConvertPage> createState() => MSX_StockConvertPageState();
}

class MSX_StockConvertPageState extends State<MSXStockConvertPage> {
  String fromCurrency = '';
  String toCurrency = '';
  String fromCurrencyId = '';
  String toCurrencyId = '';

  final _fromTextFieldController = TextEditingController();

  FocusNode _fromFocusNode = FocusNode();

  double? price;

  MSXStockConvertModel? stockConvertModel;

  String convertToString = '';
  String? errorText;

  Map<String, MSXStockAsset> assetMap = {};

  Timer? timer = null;

  bool inConverting = false;
  bool inUpdatePrice = false;

  @override
  void initState() {
    getBalance();
    getData();
    _fromTextFieldController.addListener(() {
      double input = _fromTextFieldController.text.toDouble();
      MSXStockAsset? asset = assetMap[fromCurrency];
      double available = asset?.availableAmount?.toDouble() ?? 0;
      if (input > available) {
        errorText = context.l10n().stock_convert_insufficient;
      } else {
        errorText = null;
      }

      setState(() {
        if (price != null && _fromFocusNode.hasFocus) {
          if (_fromTextFieldController.text.isEmpty) {
            convertToString = '';
          } else {
            syncAmount();
          }
        }
      });
    });
    timer = Timer.periodic(Duration(seconds: 10), (timer) {
      getPrice();
    });
    super.initState();
  }

  void syncAmount() {
    convertToString =
        (price! * (_fromTextFieldController.text.toDoubleOrNull() ?? 0))
                .toDecimalString(
              scale: stockConvertModel?.maxPrecision ?? 2,
              isNeedGroupSeparator: false,
            ) ??
            '';
  }

  Future<void> getBalance() async {
    final assetList = await MSXStocksApi.getStockAssetData();
    assetList?.forEach((e) {
      assetMap[e.currency ?? ''] = e;
    });
    setState(() {});
  }

  Future<void> getData() async {
    stockConvertModel = await MSXStocksApi.getStockConvertData();

    fromCurrency = stockConvertModel?.currencies?.first ?? '';
    toCurrency = stockConvertModel?.currencies?.last ?? '';

    fromCurrencyId = stockConvertModel?.convert?[fromCurrency] ?? fromCurrency;
    toCurrencyId = stockConvertModel?.convert?[toCurrency] ?? toCurrency;

    getPrice();
  }

  Future<void> getPrice() async {
    if (fromCurrencyId.isNotEmpty) {
      inUpdatePrice = true;
      double? result =
          await MSXStocksApi.getCurrencyPrice(fromCurrencyId, toCurrencyId);

      if (result != null) {
        price =
            result * (1 - (stockConvertModel?.slippage?.toDoubleOrNull() ?? 0));
      }
      inUpdatePrice = false;
      setState(() {});
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        FocusScope.of(context).requestFocus(FocusNode());
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: MSXJCAppBar(
          title: context.l10n().exchange,
          titleWidget: null,
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 16,
              ),
              Text(
                context.l10n().wallet_transfer_from,
                style: context.cvColors().textFirst.s14W400,
              ),
              _fromWidget(),
              _buildConvertButton(),
              Text(
                context.l10n().wallet_transfer_to,
                style: context.cvColors().textFirst.s14W400,
              ),
              toWidget(),
            ],
          ),
        ),
        bottomNavigationBar: _buildButton(),
      ),
    );
    ;
  }

  Widget _buildConvertButton() {
    return Center(
      child: InkWell(
        onTap: () {
          if (fromCurrency.isNotEmpty &&
              toCurrency.isNotEmpty &&
              !inUpdatePrice) {
            setState(() {
              String temp = fromCurrency;
              fromCurrency = toCurrency;
              toCurrency = temp;

              String tempId = fromCurrencyId;
              fromCurrencyId = toCurrencyId;
              toCurrencyId = tempId;
              _fromTextFieldController.text = '';
              convertToString = '';
              price = null;
              getPrice();
            });
          }
        },
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            border:
                BoxBorder.all(color: context.cvColors().borderStrong, width: 1),
            borderRadius: BorderRadius.all(
              Radius.circular(28),
            ),
          ),
          margin: EdgeInsets.symmetric(vertical: 8),
          child: SvgPicture.asset(
            MsximageAsset.assetSvgMsxIconsStockConvertArrow,
            width: 28,
            height: 28,
            colorFilter: ColorFilter.mode(
                context.cvColors().textSecond, BlendMode.srcATop),
          ),
        ),
      ),
    );
  }

  Widget _buildButton() {
    bool enable = _fromTextFieldController.text.isNotEmpty && errorText == null;

    return InkWell(
      onTap: () async {
        if (enable && !inConverting) {
          inConverting = true;
          MSXLoading.show();
          await MSXStocksApi.stockExchange(
              from: fromCurrency,
              to: toCurrency,
              amount: _fromTextFieldController.text);
          _fromTextFieldController.text = '';
          convertToString = '';
          setState(() {});
          inConverting = false;
          MSXLoading.dismiss();
          XCMToast.success(context.l10n().redemption_successful);
          getBalance();
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        width: double.infinity,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enable
              ? context.cvColors().bgInversePrimary
              : context.cvColors().bgDisable,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Text(
          context.l10n().exchange,
          style: (enable
                  ? context.cvColors().textInverseMain
                  : context.cvColors().textDisable)
              .s16W500,
        ),
      ),
    );
  }

  /// 资金
  Widget _fromWidget() {
    MSXStockAsset? asset = assetMap[fromCurrency];
    String? balance = asset?.transferAmount;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: const BorderRadius.all(
                  Radius.circular(6),
                ),
                border: (errorText?.isNotEmpty ?? false)
                    ? Border.all(
                        color: context.cvColors().red,
                        width: 1,
                      )
                    : null),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ///金额输入框
                Expanded(
                    child: TextField(
                  controller: _fromTextFieldController,
                  focusNode: _fromFocusNode,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  maxLines: 1,
                  textInputAction: TextInputAction.next,
                  textAlign: TextAlign.start,
                  style: context.cvColors().textFirst.s14W500,
                  inputFormatters: [
                    MSXNumberTextInputFormatter(
                      decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                      groupSeparator: MSXAppInfoManager().groupSeparator(),
                      decimalDigits: stockConvertModel?.maxPrecision ?? 2,
                    ),
                  ],
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintStyle: context.cvColors().textThird.s14W500,
                  ),
                )),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      fromCurrency.toUpperCase(),
                      style: context.cvColors().textFirst.s14W500,
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 1,
                      height: 12,
                      color: context.cvColors().borderStrong,
                    ),
                    const SizedBox(width: 12),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _fromTextFieldController.text =
                              asset?.transferAmount ?? '';
                          syncAmount();
                        });
                      },
                      child: Text(
                        context.l10n().all,
                        style: context.cvColors().main.s14W500,
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
          const SizedBox(height: 4),
          Visibility(
            visible: errorText?.isNotEmpty ?? false,
            child: Container(
              margin: EdgeInsets.only(bottom: 4),
              child: Text(
                errorText ?? '',
                style: context.cvColors().textError.s12W400,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1 ${fromCurrency.toUpperCase()}≈${price?.toDecimalString(scale: stockConvertModel?.maxPrecision ?? 2) ?? '--'} ${toCurrency.toUpperCase()}',
                style: context.cvColors().textThird.s14W400,
              ),
              Row(
                children: [
                  Text(
                    '${context.l10n().available}: ',
                    style: context.cvColors().textThird.s14W400,
                  ),
                  Text(
                    "${balance?.toDecimalString(scale: stockConvertModel?.maxPrecision ?? 2) ?? '0'} ${fromCurrency.toUpperCase()}",
                    style: context.cvColors().textFirst.s14W400,
                  ),
                ],
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget toWidget() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      margin: const EdgeInsets.only(top: 8),
      height: 48,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
          color: context.cvColors().bgInput,
          borderRadius: const BorderRadius.all(Radius.circular(6))),
      child: Row(
        children: [
          ///金额输入框
          Expanded(
            child: Text(
              convertToString,
              style: context.cvColors().textFirst.s14W500,
            ),
          ),
          Text(
            toCurrency.toUpperCase(),
            style: context.cvColors().textFirst.s14W500,
          ),
        ],
      ),
    );
  }
}
