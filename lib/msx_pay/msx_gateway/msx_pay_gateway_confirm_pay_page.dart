import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_constants/msx_pay_network_code.dart';
import 'package:msx/msx_pay/msx_widgets/msx_commonSafeAreaPadding/msx_cexpay_common_safe_area_padding.dart';

import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_pay_password_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_recharge_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_enter_amount_page_args.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_qr_result_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_price_calculator_tool.dart';

class MSXPayGatewayConfirmPayPage extends StatefulWidget {
  /** 'scan' , 'tranfer' */
  final MSXPayEnterAmountPageArgs? enterAmountPageArgs;

  const MSXPayGatewayConfirmPayPage({Key? key, required this.enterAmountPageArgs}) : super(key: key);

  @override
  State<MSXPayGatewayConfirmPayPage> createState() => MSX_JuPayGatewayConfirmPayPageState();
}

class MSX_JuPayGatewayConfirmPayPageState extends State<MSXPayGatewayConfirmPayPage> {
  final payHomeController = Get.find<MSXPayHomeController>();
  final networkRepository = MSXPayRepository();
  bool _enableNextStep = false;
  String _amount = '';
  String _converCoin = '';
  bool _isTheBalanceSufficientForTransfer = true;
  bool _isTransferOrPaying = false;
  MSXUserInfoModel? _userInfo;
  MSXPayQrResultModel? _qrResultModel;
  MSXPriceInfo? _priceInfo;
  MSXPayAssetItemModel? _currentAsset;
  int _decimalPlace = 4;

  final GlobalKey<MSXPayPasswordState> payPasswordKey = GlobalKey<MSXPayPasswordState>();

  void initState() {
    super.initState();
    _currentAsset = payHomeController.assetOverviewModel?.assets?.first ??
        MSXPayAssetItemModel(currency: 'USDT');
    _qrResultModel = widget.enterAmountPageArgs?.qrCodeResult;
    _currentAsset = payHomeController.assetOverviewModel?.assets?.firstWhereOrNull(
        (t) => t.currency?.toLowerCase() == _qrResultModel?.currency?.toLowerCase());
    if (_currentAsset == null) {
      context.pop();
    }
    _userInfo = MSXUserInfoModel(
        userId: _qrResultModel?.userInfo?.userId, nickName: _qrResultModel?.userInfo?.nickname);
    _calculateAmountEntered('${_qrResultModel?.amount ?? 0}');
  }

  ///处理输入密码错误情况
  bool _handlerInputPwd(String code) {
    //支付密码错误
    if (code == MSXPayNetworkCode.psdError) {
      payPasswordKey.currentState?.showErrorMsg(context.l10n().jupay_input_pwd_error_hint);
      return true;
    }
    //冻结
    else if (code == MSXPayNetworkCode.accountFreeze) {
      payPasswordKey.currentState?.closePayDialog();
      payHomeController.isFrozen = true;
      showBasicDialog(
        title: context.l10n().jupay_account_frozen,
        content: context.l10n().jupay_account_frozen_24h,
        positiveText: context.l10n().jc_i_know,
        positiveOnPressed: () => context.popUntil(MSXPayRouterManifest.juPayHome),
        context: context,
      );
      return true;
    }
    return false;
  }

  void _createScanQRPaymentOrder(
      String QRCodeId, String currency, String amount, String paymentPin, String? remark) async {
    setState(() {
      _isTransferOrPaying = true;
    });
    // MSXLoading.show();
    final result = await networkRepository
        .createScanPayOrder(
      qrcodeId: QRCodeId,
      currency: currency,
      amount: amount,
      paymentPin: paymentPin,
      apiErrorHandler: (error) {
        setState(() {
          _isTransferOrPaying = false;
        });
        return _handlerInputPwd(error.message);
      },
    )
        .onError((error, stackTree) {
      setState(() {
        _isTransferOrPaying = false;
      });
      return null;
    });
    setState(() {
      _isTransferOrPaying = false;
    });
    // MSXLoading.dismiss();
    if (result != null) {
      payPasswordKey.currentState?.closePayDialog();
      payHomeController.pullDownRequestData();
      context.push(MSXPayRouterManifest.MSXPayGatewayTransferInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(transaction: result, isBackHome: true));
    }
  }

  void _calculateAmountEntered(String val) {
    final result = _isValidAmount(val, _decimalPlace);
    _amount = result ? val : '';
    _priceInfo = MSXPriceCalculatorTool.converCoin2CurrencyCoinToPriceInfo(_amount,
        coin: _currentAsset?.currency ?? 'usdt');
    final tmpConverAmount = _priceInfo == null ? '' : '${_priceInfo?.unit}${_priceInfo?.eqPrice}';

    _converCoin = tmpConverAmount;
    _enableNextStep = result;

    if (result != _enableNextStep) {
      _enableNextStep = result;
    }

    if (_enableNextStep) {
      _enableNextStep = !_amount.endsWith('.');
    }

    if (_enableNextStep) {
      _isTheBalanceSufficientForTransfer =
          _isAmountGreater(_currentAsset?.availableAmount ?? '0.0', _amount);
      _enableNextStep = _isTheBalanceSufficientForTransfer;
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().jupay_confirm_pay,
        ),
        body: LifecycleWrapper(
            onLifecycleEvent: _onLifecycleEvent,
            child: MSXPayCommonSafeAreaPadding(
                isSupportIOSBottomPadding: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 金额输入框
                    const SizedBox(
                      height: 33,
                    ),
                    Center(
                      child: Text(
                        context.l10n().jupay_need_pay_currency,
                        style: context.cvColors().textThird.s14W400,
                      ),
                    ),
                    const SizedBox(
                      height: 8,
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      child: AutoSizeText(
                        '${_qrResultModel?.amount ?? ''} ${_qrResultModel?.currency?.toUpperCase()}',
                        style: context.cvColors().textFirst.s64W500,
                        maxLines: 1,
                        minFontSize: 10,
                        // 币种最小字号
                        maxFontSize: 64,
                      ),
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: Text('≈ ${_converCoin}', // 可以动态换算
                          style: context.font12().copyWith(color: context.cvColors().textThird)),
                    ),
                    Visibility(
                        child: InkWell(
                          onTap: () {
                            showTransferConfirmationDialog(context, null);
                          },
                          child: Align(
                              child: Container(
                            alignment: Alignment.center,
                            margin: const EdgeInsets.only(top: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(context.l10n().jupay_balance_insufficient,
                                    style:
                                        context.font12().copyWith(color: context.cvColors().red)),
                                const SizedBox(width: 8),
                                Text(
                                    '${context.l10n().jupay_get} ${_currentAsset?.currencyConfig?.displayName?.toUpperCase() ?? _currentAsset?.currency?.toUpperCase() ?? ''}',
                                    style: context
                                        .font12()
                                        .copyWith(color: context.cvColors().textFirst)),
                                SvgPicture.asset(
                                  MsximageAsset.assetSvgMsxJupayRightArrow,
                                  width: 12,
                                  height: 12,
                                  colorFilter: ColorFilter.mode(
                                    context.cvColors().textSecond,
                                    BlendMode.srcIn,
                                  ),
                                )
                              ],
                            ),
                          )),
                        ),
                        visible: !_isTheBalanceSufficientForTransfer),
                    const SizedBox(
                      height: 32,
                    ),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: context.cvColors().borderSubtle, width: 1),
                      ),
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(context.l10n().jupay_order_info,
                                style: context.cvColors().textFirst.s14W500),
                          ),
                          // 收款人信息
                          const SizedBox(height: 12),
                          Container(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildInfoRow(context,
                                    label: context.l10n().ju_pay_receiver,
                                    value: '${_qrResultModel?.userInfo?.nickname ?? ''}'),
                                const SizedBox(height: 12),
                                _buildInfoRow(context,
                                    label: 'UID',
                                    value: '${_qrResultModel?.userInfo?.userId ?? ''}'),
                                const SizedBox(height: 12),
                                _buildInfoRow(context,
                                    label: context.l10n().jupay_account,
                                    value: context.l10n().jupay_fund_account),
                                const SizedBox(height: 12),
                                _buildInfoRow(context,
                                    label: context.l10n().jupay_pay_currency,
                                    value: '${_qrResultModel?.currency?.toUpperCase() ?? ''}'),
                                const SizedBox(height: 12),
                                _buildInfoRow(context,
                                    label: context.l10n().ju_pay_available,
                                    value:
                                        '${_currentAsset?.availableAmount ?? 0.0} ${_currentAsset?.currency?.toUpperCase() ?? ''}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),
                    InkWell(
                        onTap: () async {
                          if (_enableNextStep && _isTransferOrPaying == false) {
                            showPayPassword(context, payPasswordKey, (code) {
                              final userCode = code as String?;
                              if (userCode != null) {
                                _createScanQRPaymentOrder(_qrResultModel?.qrcodeId ?? '',
                                    _currentAsset?.currency ?? 'USDT', _amount, userCode, null);
                              }
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                          decoration: BoxDecoration(
                            color: _enableNextStep
                                ? context.cvColors().bgInversePrimary
                                : context.cvColors().bgDisable,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          width: double.infinity,
                          height: 48,
                          alignment: Alignment.center,
                          child: Text(
                            context.l10n().jupay_confirm_pay,
                            style: _enableNextStep
                                ? context.cvColors().textInverseMain.s16W500
                                : context.cvColors().textDisable.s16W500,
                          ),
                        )),
                  ],
                ))));
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.cvColors().textThird.s14W400,
        ),
        Text(
          value,
          style: context.cvColors().textFirst.s14W500,
        ),
      ],
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) async {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        MSXLoading.show();
        await payHomeController.pullDownRequestData();
        MSXLoading.dismiss();
        final newAssets = payHomeController.assetOverviewModel?.assets?.firstWhere(
            (item) => item.currency?.toLowerCase() == _currentAsset?.currency?.toLowerCase());
        _currentAsset = newAssets ?? _currentAsset;
        _calculateAmountEntered(_amount);
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }

    @override
    void dispose() {
      super.dispose();
    }
  }

  bool _isValidAmount(String val, int decimalPlace) {
    if (val.trim().isEmpty) return false;

    // 去除千分位的逗号
    final raw = val.replaceAll(',', '');

    // 是否是有效数字（正数或小数）
    final number = double.tryParse(raw);
    if (number == null || number <= 0) return false;

    // 检查小数部分是否超过 4 位
    final parts = raw.split('.');
    if (parts.length > 1 && parts[1].length > decimalPlace) return false;

    return true;
  }
}

bool _isAmountGreater(String amountStr1, String amountStr2) {
  final a = double.tryParse(amountStr1.replaceAll(',', '')) ?? 0.0;
  final b = double.tryParse(amountStr2.replaceAll(',', '')) ?? 0.0;
  return a >= b;
}
