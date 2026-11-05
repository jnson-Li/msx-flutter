import 'package:msx/msx_common/msx_exact_money.dart';
import 'dart:io';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_widgets/slider_button/slider_button.dart';
import 'package:msx/msx_widgets/slider_button/src/action_slider_widget.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

class MSXCardRechargePage extends StatefulWidget {
  final String currency;
  final String toAccount;
  final String cardId;

  const MSXCardRechargePage({
    Key? key,
    required this.cardId,
    required this.currency,
    required this.toAccount,
  }) : super(key: key);

  @override
  State<MSXCardRechargePage> createState() => MSX_JuCardRechargePagePageState();
}

class MSX_JuCardRechargePagePageState extends State<MSXCardRechargePage> {
  /// 划转传入数据
  late String? currency = "usdt";
  late String? toAccount = "";

  final _amountTextFieldController = TextEditingController();


  /// 转出账号划转币种金额
  late String? transferAmount = "0";
  late int? currencyPrecision = 0;

  /// 划转按钮样式
  late bool ifCanRecharge = false;

  ///Savo汇率
  MSXSavoExchangeRate? _mSavoExchangeRate;
  Decimal feeRage = Decimal.parse('0.01');

  ///手续费
  Decimal fee = Decimal.zero;

  ///预计得到
  Decimal getUsd = Decimal.zero;
  bool iAgree = false;

  @override
  void initState() {
    super.initState();

    /// 获取传入数据
    currency = widget.currency.toUpperCase();
    toAccount = widget.toAccount;
    requestFounds();
    requestSavoExchangeRate();
  }

  ///资金账户
  void requestFounds() {
    MSXPayRepository().requestAccountBalance().then((value) {
      setState(() {
        if (value?.assets?.isNotEmpty == true) {
          var asset = value?.assets?.firstWhere((assets) =>
          assets.currency?.toLowerCase() == widget.currency.toLowerCase());
          transferAmount = asset?.availableAmount ?? '0';
        }
      });
    }).onError((error, stackTree) {});
  }

  void requestSavoExchangeRate() {
    MSXCardRepository()
        .requestSavoExchangeRate(widget.cardId, 'USDT', 'USD')
        .then((value) {
      setState(() {
        feeRage = msxMoneyDecimal(value?.rechargeFee) ?? Decimal.parse('0.01');
        _mSavoExchangeRate = value;
      });
    }).onError((error, stackTree) {});
  }

  void _changeValue(String value) {
    // 本金、费率和到账额共享精确预览，非法输入不能启用充值按钮。
    final preview = msxRechargePreview(msxLocalizedMoneyDecimal(value)?.toString() ?? '', transferAmount ?? '', feeRage.toString());
    setState(() {
      fee = preview?.fee ?? Decimal.zero;
      getUsd = preview?.received ?? Decimal.zero;
      ifCanRecharge = preview != null && preview.amount > Decimal.zero;
      final entered = msxLocalizedMoneyDecimal(value);
      if (preview != null && entered != null && entered > preview.amount) {
        _amountTextFieldController.text = preview.amount.toString();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        FocusScope.of(context).requestFocus(FocusNode());
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: context.cvColors().bgFirst,
        resizeToAvoidBottomInset: false,
        appBar: MSXJCAppBar(
          title: context.l10n().msx_card_recharge,
          titleWidget: null,
        ),
        body: SafeArea(child: _transferWidget()),
      ),
    );
  }

  Widget _transferWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _accountWidget(),
              const SizedBox(
                height: 24,
              ),
              _currencyWidget(),
              const SizedBox(
                height: 24,
              ),
              _assetWidget(),
              const SizedBox(
                height: 24,
              ),
              Expanded(child: _exchangeRateWidget()),
              InkWell(
                onTap: () {
                  setState(() {
                    iAgree = !iAgree;
                  });
                },
                child: SizedBox(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MSXCheckboxView(
                          paddingTop: 0,
                          value: iAgree,
                          onChanged: (value) {
                            setState(() {
                              iAgree = !iAgree;
                            });
                          }),
                      const SizedBox(
                        width: 4,
                      ),
                      Expanded(
                        child: Text(
                          context.l10n().msx_card_recharge_hint,
                          style: context.cvColors().textSecond.s12W400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              _rechargeButton()
            ],
          ).intoPadding(
              padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 12,
                  bottom: Platform.isAndroid ? 12 : 12)),
        ),
      ],
    );
  }

  /// 划转账户
  Widget _accountWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding:
          const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 12),
          decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: const BorderRadius.all(Radius.circular(6))),
          child: Column(
            children: [
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 34,
                        alignment: Alignment.center,
                        child: Text(
                          context.l10n().wallet_transfer_from,
                          style: context
                              .cvColors()
                              .textThird
                              .s12W400,
                        ),
                      ),
                      const SizedBox(
                        height: 6,
                      ),
                      Container(
                        height: 34,
                        alignment: Alignment.center,
                        child: Text(
                          context.l10n().wallet_transfer_to,
                          style:
                          context.cvColors().textThird.s12W400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 40),
                  Column(
                    children: [
                      Container(
                        width: 200,
                        height: 34,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          context.l10n().wallet_b_msx_pay_account_f,
                          style:
                          context.cvColors().textFirst.s16W500,
                        ),
                      ),
                      const SizedBox(
                        height: 6,
                      ),
                      Container(
                        width: 200,
                        height: 34,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${context.l10n().card}（****$toAccount）',
                          style:
                          context.cvColors().textFirst.s16W500,
                        ),
                      ),
                    ],
                  )
                ],
              ),

            ],
          ),
        ),
      ],
    );
  }

  /// 币种
  Widget _currencyWidget() {
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: const BorderRadius.all(Radius.circular(6))),
        child: Text(
          currency ?? "--",
          style: context.cvColors().textFirst.s14W500,
        ));
  }

  /// 资金
  Widget _assetWidget() {
    return Container(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n().on_chain_kline_count,
                  style: context.cvColors().textFirst.s14W400,
                ),
              ),
              Row(
                children: [
                  Text(
                    context.l10n().available,
                    style: context.cvColors().textThird.s12W400,
                  ),
                  const SizedBox(
                    width: 4,
                  ),
                  Text(
                    "${transferAmount ?? ''} ${currency?.toUpperCase()}",
                    style: context.cvColors().textFirst.s12W500,
                  ),
                ],
              )
            ],
          ),
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.only(left: 8, right: 8),
            decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: const BorderRadius.all(Radius.circular(6))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ///金额输入框
                Expanded(
                    child: TextField(
                      controller: _amountTextFieldController,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      maxLines: 1,
                      onChanged: _changeValue,
                      textInputAction: TextInputAction.next,
                      textAlign: TextAlign.start,
                      style: context.cvColors().textFirst.s14W500,
                      inputFormatters: [
                        MSXNumberTextInputFormatter(
                          decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                          groupSeparator: MSXAppInfoManager().groupSeparator(),
                          decimalDigits: MSXCurrencyConfigRepository()
                              .getCurrencyConfig(currency: currency ?? 'usdt')
                              ?.maxPrecision ??
                              8,
                        ),
                      ],
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintStyle: context.cvColors().textThird.s14W500,
                        hintText: context.l10n().msx_card_enter_count,
                      ),
                    )),
                Row(
                  children: [
                    Text(
                      currency?.toUpperCase() ?? "USDT",
                      style: context.cvColors().textSecond.s14W500,
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _amountTextFieldController.text =
                              transferAmount ?? "0";
                          _changeValue(_amountTextFieldController.text);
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
        ],
      ),
    );
  }

  Widget _rechargeButton() {

    return SliderButton(
      text:context.l10n().msx_pay_button_slide_recharge,
      enabled: (ifCanRecharge && iAgree),
      onSlideCompleteAdvanced: (controller) async {
        controller.success(expanded: true, highlighted: false);
        if (ifCanRecharge && iAgree) {
          toRecharge(controller);
        }
      },
    );


  }

  void toRecharge(ActionSliderController controller) {
    // 检查24小时安全限制
    MSXWithdrawRepository().riskLimit(1).then((riskModel) {
      if (riskModel != null && riskModel.safeBusinessType != null) {
        // 存在安全限制，Toast提示
        controller.reset();
        XCMToast.error(context.l10n().msx_card_recharge_security_limit);
        return;
      }
      // 无限制，继续充值流程
      _doRecharge(controller);
    }).onError((error, stackTrace) {
      // 接口异常时继续充值流程
      _doRecharge(controller);
    });
  }

  void _doRecharge(ActionSliderController controller) {
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      MSXLoading.show();
      getFaCheckItem(
          faBizType: MSXFaBizType.jucardRecharge.value,
          faCheckId: null,
          userName: null)
          .then((value) {
        MSXLoading.dismiss();
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context,
            faBizType: MSXFaBizType.jucardRecharge,
            model: value,
            puzzleValidateString: "")
            .then((faResultId) {
          MSXLoading.show();
          if (faResultId != null) {
            MSXCardRepository()
                .requestRechargeResult(widget.cardId,
                _amountTextFieldController.text, 'usdt', faResultId)
                .then((value) {
              MSXLoading.dismiss();
              XCMToast.success(context.l10n().deposit_successful);
              Navigator.pop(context);
            }).onError((error, stackTree) {
              // 显示成功状态（不带放大动画）
              controller.reset();
              MSXLoading.dismiss();
            });
          }else{
            MSXLoading.dismiss();
            controller.reset();
          }
        });
      });
    });
  }

  Widget _exchangeRateWidget() {
    return Column(
      children: [
        _exchangeRateItem(context.l10n().change_fiat_name,
            '${_mSavoExchangeRate?.fromToRate ?? '0'} ${_mSavoExchangeRate?.fromCurrency ?? 'USDT'} ≈ ${_mSavoExchangeRate?.toFromRate ?? '0'} ${_mSavoExchangeRate?.toCurrency ?? 'USD'}'),
        const SizedBox(
          height: 16,
        ),
        _exchangeRateItem(context.l10n().fee,
            '${fee.toString().toDecimalString(scale: 4, mode: MSXRoundingMode.truncate)} USDT'),
        const SizedBox(
          height: 16,
        ),
        _exchangeRateItem(context.l10n().msx_card_expected_receive,
            '${getUsd.toString().toDecimalString(scale: 4, mode: MSXRoundingMode.truncate)} USD'),
      ],
    );
  }

  Widget _exchangeRateItem(String title, String value) {
    return Row(
      children: [
        Expanded(
            child: Text(
              title,
              style: context.cvColors().textThird.s14W400,
            )),
        Text(
          value,
          style: context.cvColors().textFirst.s14W500,
        )
      ],
    );
  }
}
