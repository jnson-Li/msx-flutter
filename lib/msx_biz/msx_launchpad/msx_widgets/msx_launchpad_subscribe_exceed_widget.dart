import 'dart:math';

import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_overview_repository.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_model/msx_launchpad_exceed_model.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_subscribe_result_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_subscribe_widget.dart';

import '../../../msx_common/msx_textfield_widget.dart';

class MSXLaunchpadSubscribeExceedWidget extends StatefulWidget {
  const MSXLaunchpadSubscribeExceedWidget({super.key, required this.model});

  final MSXLaunchpadSubscribeWidgetModel model;

  @override
  State<MSXLaunchpadSubscribeExceedWidget> createState() =>
      MSXLaunchpadSubscribeExceedWidgetState();
}

class MSXLaunchpadSubscribeExceedWidgetState
    extends State<MSXLaunchpadSubscribeExceedWidget>
    with SingleTickerProviderStateMixin {
  final _repository = MSXStarterRepository();

  final _editController = TextEditingController();

  /// 用户可用资产
  String? _availableAmount;

  /// 个人资金限制对应可申购数量
  String? _maxCanSubscribe;

  /// 已持仓数量
  String? _position;

  String _inputText = '';

  String _expectGet = '-';

  String _expectReturn = '-';

  /// 最多可领取数量
  Decimal get _maxReceive {
    final maxCanSubscribe = _maxCanSubscribe?.decimal ?? Decimal.zero;
    final maxMoney = widget.model.maxMoney?.decimal ?? Decimal.zero;
    final maxSetting =
        min(maxCanSubscribe.toDouble(), maxMoney.toDouble()).decimal;

    Decimal canSubScribe = maxSetting - (_position?.decimal ?? Decimal.zero);
    final remainingAmount = widget.model.remaining?.decimal ?? Decimal.zero;
    return max(min(canSubScribe.toDouble(), remainingAmount.toDouble()), 0.0)
        .decimal;
  }

  /// 剩余金额
  Decimal get _remainingMoney {
    final price = widget.model.price?.decimal ?? Decimal.zero;
    return _remainingAmount * price;
  }

  /// 剩余数量
  Decimal get _remainingAmount {
    return widget.model.remaining?.decimal ?? Decimal.zero;
  }

  // 最小认购
  Decimal get _minSubscribe {
    return _minSubscribeMoney;
  }

  // 最小认购金额
  Decimal get _minSubscribeMoney {
    return widget.model.minMoney?.decimal ?? Decimal.zero;
  }

  // 最小认购数量
  Decimal get _minSubscribeAmount {
    final price = widget.model.price?.decimal ?? Decimal.one;
    return _minSubscribeMoney | price;
  }

  // 最大可认购
  Decimal get _maxSubscribe {
    return max(_maxSubscribeMoney.toDouble(), 0.0).decimal;
  }

  // 最大认购金额
  Decimal get _maxSubscribeMoney {
    final maxCanSubscribe = (_maxCanSubscribe?.decimal ?? Decimal.zero);
    Decimal money = maxCanSubscribe - (_position?.decimal ?? Decimal.zero);
    return money;
  }

  /// 已持仓数量
  MSXLaunchpadExceedModel? _exceedModel;

  @override
  void initState() {
    super.initState();
    _getUserFund();
    _getMaxCanSubscribe();
    _fetchPosition();
    _fetchExceedValue();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: AnimatedPadding(
        padding: MediaQuery.of(context).viewInsets,
        duration: const Duration(milliseconds: 50),
        child: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          onPanDown: (_) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: SingleChildScrollView(
            child: _subscribeWidget(context),
          ),
        ),
      ),
    );
  }

  // 认购
  Widget _subscribeWidget(BuildContext context) {
    final currencyPayName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyPay ?? '')
            ?.displayName ??
        widget.model.currencyPay?.toUpperCase();
    final payPrecision = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyPay ?? '')
            ?.maxPrecision ??
        18;
    final currencyReceiveName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyReceive ?? '')
            ?.displayName ??
        widget.model.currencyReceive?.toUpperCase();

    final price = widget.model.price?.decimal ?? Decimal.one;
    bool isAvailable = _inputText.decimal >= _minSubscribe &&
        _inputText.decimal <= _maxSubscribe;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.l10n().launchpad_partition_coefficient,
              style: context.font14().copyWith(
                    color: context.cvColors().textThird,
                  ),
            ),
            Text(
              '1 $currencyReceiveName = ${_exceedModel?.partitionCoefficient?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.ceil) ?? '--'} $currencyPayName',
              style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${context.l10n().subscription_amount}($currencyPayName)',
              style: context.font14().copyWith(),
            ),
            const SizedBox(height: 8),
            MSXTextFieldWidget(
              controller: _editController,
              hintText: _hintText(context),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                MSXNumberTextInputFormatter(
                    decimalDigits: payPrecision,
                    decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                    groupSeparator: MSXAppInfoManager().groupSeparator())
              ],
              onChanged: (text) {
                setState(() {
                  if (text.decimal > _maxSubscribe) {
                    final t = _maxSubscribe.toString().toDecimalString(
                            scale: payPrecision,
                            isNeedGroupSeparator: false,
                            mode: MSXRoundingMode.floor) ??
                        '';
                    _inputText = t;
                    _editController.text = t;
                  } else {
                    _inputText = text;
                  }
                  calExpectGet();
                  calExpectReturn();
                });
              },
              suffixIcon: InkWell(
                onTap: () {
                  final t = _maxSubscribe.toString().toDecimalString(
                          scale: payPrecision,
                          isNeedGroupSeparator: false,
                          mode: MSXRoundingMode.floor) ??
                      '';
                  _editController.text = t;
                  setState(() {
                    _inputText = t;
                  });
                },
                child: Text(
                  context.l10n().maximum,
                  style: context.h3().copyWith(
                        fontWeight: MSXFontWeightXT.medium2,
                        color: context.cvColors().main,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // 可用余额
            Row(
              children: [
                Text(
                  '${context.l10n().jc_available_balance}($currencyPayName)',
                  style: context.h4(),
                ),
                // const SizedBox(width: 8),
                // InkWell(
                //   onTap: () {
                //     context.popHybrid();
                //     pushToTransfer(
                //         to: 'SPOT',
                //         from: 'FUTURES_U',
                //         currency: widget.model.currencyPay);
                //   },
                //   child: SvgPicture.asset(
                //     context.asset(MsximageAsset.assetSvgMsxLaunchpadAdd),
                //     width: 14,
                //     height: 14,
                //   ),
                // ),
                const Spacer(),
                Text(
                  '${_availableAmount?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.floor) ?? zeroFormatted()}',
                  style: context.h4().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // 剩余可认购
            Row(
              children: [
                InkWell(
                  onTap: () {
                    showBasicDialog(
                      context: context,
                      title: context.l10n().hint,
                      content:
                          context.l10n().launchpad_remaining_subscription_desc,
                      positiveText: context.l10n().i_know,
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: RDottedLineBorder(
                        dottedLength: 3,
                        dottedSpace: 2,
                        bottom: BorderSide(
                          color: context.cvColors().textThird,
                        ),
                      ),
                    ),
                    child: Text(
                      '${context.l10n().launchpad_remaining_subscription}($currencyPayName)',
                      style: context.h4(),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${_maxSubscribe.toDouble().toDecimalString(scale: payPrecision, mode: MSXRoundingMode.floor) ?? '-'}',
                  style: context.h4().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            ///预计获得
            Row(
              children: [
                InkWell(
                  onTap: () {
                    showBasicDialog(
                      context: context,
                      title: context.l10n().hint,
                      content: context.l10n().launchpad_expect_hint,
                      positiveText: context.l10n().i_know,
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: RDottedLineBorder(
                        dottedLength: 3,
                        dottedSpace: 2,
                        bottom: BorderSide(
                          color: context.cvColors().textThird,
                        ),
                      ),
                    ),
                    child: Text(
                      '${context.l10n().launchpad_expect_get}($currencyReceiveName)',
                      style: context.h4(),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _expectGet,
                  style: context.h4().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            ///公开发行价
            Row(
              children: [
                Container(
                  child: Text(
                    '${context.l10n().launchpad_public_issue_price}($currencyPayName)',
                    style: context.h4(),
                  ),
                ),
                const Spacer(),
                Text(
                  '1 $currencyReceiveName = ${_exceedModel?.price?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.ceil) ?? '--'} $currencyPayName',
                  style: context.h4().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            ///预计返还金额
            Row(
              children: [
                InkWell(
                  onTap: () {
                    showBasicDialog(
                      context: context,
                      title: context.l10n().hint,
                      content: context.l10n().launchpad_expect_hint,
                      positiveText: context.l10n().i_know,
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: RDottedLineBorder(
                        dottedLength: 3,
                        dottedSpace: 2,
                        bottom: BorderSide(
                          color: context.cvColors().textThird,
                        ),
                      ),
                    ),
                    child: Text(
                      '${context.l10n().launchpad_expect_return}($currencyPayName)',
                      style: context.h4(),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _expectReturn,
                  style: context.h4().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            MSXRoundedButton(
              context.l10n().launchpad_subscribe_now,
              borderRadius: 24,
              height: 48,
              textColor: isAvailable
                  ? context.cvColors().textWhite
                  : context.cvColors().textIconStaticDisabledButtonText,
              backgroundColor: isAvailable
                  ? context.cvColors().main
                  : context.cvColors().mainA40,
              onPressed: () {
                if (isAvailable) {
                  _submit();
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  // text field placeholder
  String _hintText(BuildContext context) {
    String? displayName;
    int? precision;
    final config = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: widget.model.currencyPay ?? '');
    displayName =
        config?.displayName ?? widget.model.currencyPay?.toUpperCase();
    precision = config?.maxPrecision;
    return context.l10n().min_subscribe_money.format([
      _minSubscribe.toDouble().toDecimalString(
              scale: precision ?? 18, mode: MSXRoundingMode.floor) ??
          '--',
      displayName ?? '--'
    ]);
  }

  ///预计获得
  void calExpectGet() {
    final receivePrecision = widget.model.decimalOfNumber ?? 18;
    if (_exceedModel?.partitionCoefficient == null ||
        _exceedModel?.partitionCoefficient == 0) {
      _expectGet = '-';
    } else {
      Decimal expectNum = (_inputText.decimal /
              Decimal.parse(_exceedModel!.partitionCoefficient.toString()))
          .toDecimal(scaleOnInfinitePrecision: receivePrecision);
      setState(() {
        _expectGet = expectNum.toString();
      });
    }
  }

  ///预计返还金额
  void calExpectReturn() {
    final payPrecision = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyPay ?? '')
            ?.maxPrecision ??
        18;
    if (_expectGet == '-' || _inputText.isEmpty) {
      _expectReturn = '-';
    } else {
      Decimal expectReturnNum = _inputText.decimal -
          Decimal.parse(_expectGet) * (widget.model.price ?? 0).decimal;
      setState(() {
        _expectReturn = expectReturnNum.toStringAsFixed(payPrecision);
      });
    }
  }

  // 获取用户资产
  void _getUserFund() {
    final currency = widget.model.currencyPay;
    _repository.getCoinAmount([currency ?? '']).then((value) {
      value?.assets
          ?.firstWhereOrNull((element) => element.currency == currency)
          ?.availableAmount
          ?.let((self) {
        setState(() {
          _availableAmount = self;
        });
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  // 查询个人资金限制对应可申购额
  void _getMaxCanSubscribe() {
    _repository
        .getMaxCanSubscribe(productId: widget.model.id ?? 0)
        .then((value) {
      setState(() {
        _maxCanSubscribe = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  // 用户已持仓数量
  void _fetchPosition() {
    MSXFinanceOverviewRepository()
        .productPosition(productId: widget.model.id ?? 0)
        .then((value) {
      setState(() {
        _position = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  // 用户当前申购
  void _fetchExceedValue() {
    _repository.exceedSubscribe(productId: widget.model.id ?? 0).then((value) {
      setState(() {
        _exceedModel = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 认购
  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    String amount;
    final isAirDrop =
        widget.model.configFormName == MSXLaunchpadProductType.airDrop;
    if (isAirDrop) {
      amount = _maxReceive.toString();
    } else {
      amount = _inputText;
    }
    MSXLoading.show();
    _repository
        .subProduct(
      id: widget.model.id ?? 0,
      amount: amount,
      currency: widget.model.currencyPay ?? '',
    )
        .then((value) {
      MSXLoading.dismiss();
      final context = Global.navigatorKey.currentContext;
      context?.popHybrid();
      if (context != null) {
        _showResult(context);
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 结果展示
  void _showResult(BuildContext context) {
    String amount;
    String? money;
    final isAirDrop =
        widget.model.configFormName == MSXLaunchpadProductType.airDrop;
    if (isAirDrop) {
      amount = _maxReceive.toString();
    } else {
      final price = widget.model.price?.decimal ?? Decimal.one;
      final receivePrecision = widget.model.decimalOfNumber ?? 18;
      money = _inputText;
      amount = (_inputText.decimal | price).toString().toDecimalString(
              isNeedGroupSeparator: false,
              mDecimalSeparator: '.',
              scale: receivePrecision,
              mode: MSXRoundingMode.floor) ??
          '0';
      money = (amount.decimal * price).toString();
    }
    showJCModalBottomSheet2(
      context,
      contentWidget: MSXLaunchpadSubscribeResultWidget(
        model: MSXLaunchpadSubscribeResultModel(
          configFormName: widget.model.configFormName,
          currencyPay: widget.model.currencyPay,
          currencyReceive: widget.model.currencyReceive,
          decimalOfNumber: widget.model.decimalOfNumber,
          price: widget.model.price,
          amount: amount,
          money: money,
        ),
      ),
    );
  }
}
