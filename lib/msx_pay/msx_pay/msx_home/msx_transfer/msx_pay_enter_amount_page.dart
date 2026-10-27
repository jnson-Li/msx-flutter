import 'dart:async';
import 'dart:io';

import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_event/msx_cexpay_clean_event.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_enter_amount_page_args.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_cexpay_unit_amount_widget.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_price_calculator_tool.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_pay_password_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_recharge_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_selected_currency_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_qr_result_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_cexpay_transfer_by_model.dart';

class MSXPayEnterAmountPage extends StatefulWidget {
  /** 'scan' , 'tranfer' */
  final MSXPayEnterAmountPageArgs? enterAmoutPageArgs;

  const MSXPayEnterAmountPage({Key? key, required this.enterAmoutPageArgs}) : super(key: key);

  @override
  State<MSXPayEnterAmountPage> createState() => MSX_JuPayEnterAmountPageState();
}

class MSX_JuPayEnterAmountPageState extends State<MSXPayEnterAmountPage> {
  final payHomeController = Get.find<MSXPayHomeController>();
  final networkRepository = MSXPayRepository();
  bool _enableNextStep = false;
  String _amount = '';
  String _converCoin = '';
  bool _isTheBalanceSufficientForTransfer = true;
  bool _isTransferOrPaying = false;
  MSXPayQrResultModel? _qrResultModel;
  MSXPriceInfo? _priceInfo;
  MSXPayAssetItemModel? _currentAsset;
  int _decimalPlace = 4;
  bool _isFirstPaymentOrder = true;
  bool _isEnableChangedPayCurrency = true;
  StreamSubscription? _cleanSub;

  ///键盘输入缓存
  final GlobalKey<MSXPayPasswordState> payPasswordkey = GlobalKey<MSXPayPasswordState>();
  final _amountController = TextEditingController();
  late String type;

  void initState() {
    _currentAsset = payHomeController.assetOverviewModel?.assets?.first ??
        MSXPayAssetItemModel(currency: 'USDT');
    _isFirstPaymentOrder = true;
    if (widget.enterAmoutPageArgs?.fromType == MSXPayEnterAmountFromType.home) {
      type = JUPAY_TRANSFER_TYPE_HOME;
    } else if (widget.enterAmoutPageArgs?.fromType == MSXPayEnterAmountFromType.transfer) {
      type = JUPAY_TRANSFER_TYPE_TRANSFER;
    } else {
      type = JUPAY_TRANSFER_TYPE_SCAN;
      _qrResultModel = widget.enterAmoutPageArgs?.qrCodeResult;
      _isEnableChangedPayCurrency = false;
      _currentAsset = payHomeController.assetOverviewModel?.assets?.firstWhereOrNull(
          (t) => t.currency?.toLowerCase() == _qrResultModel?.currency?.toLowerCase());
      if (_currentAsset == null) {
        context.pop();
      }
    }
    if (_currentAsset?.currency?.toLowerCase() == 'btc') {
      _decimalPlace = 8;
    }
    super.initState();
    _cleanSub = eventBus.on<MSXPayCleanEvent>().listen((event) {
      if (event.isClean && event.type == JUPAY_HOME_TRANSFER) {
        _amountController.clear();
      }
    });
  }

  @override
  void dispose() {
    _cleanSub?.cancel();
    super.dispose();
  }

  void _calculateAmountEntered(String val) {
    final result = _isValidAmount(val, _decimalPlace);
    _amount = result ? val : '';
    _priceInfo = MSXPriceCalculatorTool.converCoin2CurrencyCoinToPriceInfo(_amount,
        coin: _currentAsset?.currency ?? 'usdt');
    final tmpConverAmount =
        _priceInfo == null ? '' : '${_priceInfo?.unit}${_priceInfo?.eqPrice ?? '0'}';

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
    late double screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
        appBar: widget.enterAmoutPageArgs?.fromType == MSXPayEnterAmountFromType.home
            ? null
            : MSXJCAppBar(
                title: context.l10n().jupay_enter_amount,
              ),
        body: LifecycleWrapper(
          onLifecycleEvent: _onLifecycleEvent,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 金额输入框
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MSXPayUnitAmountWidget(
                        controller: _amountController,
                        decimalPlace: _decimalPlace,
                        width: screenWidth - 32,
                        hintText: '0',
                        onChanged: (val) {
                          _calculateAmountEntered(val);
                        },
                        unitText:
                            '${_currentAsset?.currencyConfig?.displayName?.toUpperCase() ?? _currentAsset?.currency?.toUpperCase() ?? ''}',
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.center,
                        child: Text('≈ ${_converCoin ?? '0'}', // 可以动态换算
                            style: context.cvColors().textThird.s14W400),
                      ),
                      const SizedBox(height: 12),
                      Visibility(
                          child: InkWell(
                            onTap: () {
                              ///充值交易
                              showTransferConfirmationDialog(context, null);
                            },
                            child: Align(
                                alignment: Alignment.center,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.only(top: Platform.isIOS?1.0:0.0),
                                      child: Text(context.l10n().jupay_balance_insufficient,
                                          // 可以动态换算
                                          style: context.cvColors().red.s12W500),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                        '${context.l10n().jupay_get} ${_currentAsset?.currencyConfig?.displayName?.toUpperCase() ?? _currentAsset?.currency?.toUpperCase() ?? ''}',
                                        // 可以动态换算
                                        style: context.cvColors().textFirst.s12W500),
                                    SvgPicture.asset(
                                      MsximageAsset.assetSvgMsxJupayRightArrow20x20WithPadding,
                                      width: 20,
                                      height: 20,
                                      colorFilter: ColorFilter.mode(
                                        context.cvColors().textFirst,
                                        BlendMode.srcIn,
                                      ),
                                    )
                                  ],
                                )),
                          ),
                          visible: !_isTheBalanceSufficientForTransfer)
                    ],
                  ).intoPadding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
                  child: InkWell(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: MSXUIConstants.px_12, vertical: MSXUIConstants.px_12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.cvColors().borderSubtle, width: 1),
                      ),
                      child: Row(
                        children: [
                          Center(
                            child: SizedBox(
                              child: MSXJCNetWorkImage(_currentAsset?.currencyConfig?.logo ?? '',
                                  isCircle: true,
                                  fit: BoxFit.fill,
                                  placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault)),
                              // 替换为你的 USDT 图标路径
                              width: 32,
                              height: 32,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${_currentAsset?.currencyConfig?.displayName?.toUpperCase() ?? _currentAsset?.currency?.toUpperCase() ?? ''}',
                                    style: context.cvColors().textFirst.s14W500,
                                  ),
                                  // const Spacer(), // 自动撑开两边
                                  const SizedBox(
                                    width: MSXUIConstants.px_12,
                                  ),
                                  Visibility(
                                      visible: _isFirstPaymentOrder && _isEnableChangedPayCurrency,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: context.cvColors().yellow,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        padding:
                                            const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        child: Text(
                                          context.l10n().jupay_priority_payment,
                                          style: context.cvColors().black.s10W500,
                                        ),
                                      )),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text('${_currentAsset?.currencyConfig?.fullName ?? ''}',
                                  style: context.cvColors().textThird.s12W400),
                            ],
                          ),
                          Expanded(
                            child: Container(),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${(_currentAsset?.availableAmount?.toDecimalString() ?? '0.0')}',
                                style: context.cvColors().textFirst.s14W500,
                              ),
                              const SizedBox(height: 4),
                              Text(context.l10n().jc_available_balance,
                                  style: context.cvColors().textThird.s12W400),
                            ],
                          ),
                          Visibility(
                              visible: _isEnableChangedPayCurrency,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 4.0),
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: SvgPicture.asset(
                                    context.asset(
                                        MsximageAsset.assetSvgMsxJupayRightArrow20x20WithPadding,
                                        noDark: true),
                                    width: 20,
                                    height: 20,
                                    colorFilter: ColorFilter.mode(
                                        context.cvColors().textFirst, BlendMode.srcIn),
                                  ),
                                ),
                              ))
                        ],
                      ),
                    ),
                    onTap: () {
                      if (!_isEnableChangedPayCurrency) return;
                      juPayShowUseCurrencyToPay(
                          context, payHomeController.assetOverviewModel?.assets ?? [], (item) {
                        Navigator.pop(context);
                        if (_currentAsset?.currency?.toUpperCase() !=
                            item.currency?.toUpperCase()) {
                          setState(() {
                            _isFirstPaymentOrder =
                                (payHomeController.assetOverviewModel?.assets ?? [])
                                        .indexOf(item) ==
                                    0;
                            _currentAsset = item;
                            _decimalPlace = _currentAsset?.currency?.toLowerCase() == 'btc' ? 8 : 4;
                            _amount = '0';
                            _amountController.clear();
                            _isTheBalanceSufficientForTransfer = true;
                          });
                        }
                      });
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: MSXUIConstants.px_12, horizontal: MSXUIConstants.commonPageMarginPro),
                  child: MSXCommonButton(
                    context.l10n().next_step,
                    height: MSXUIConstants.px_52,
                    enableTextColor: context.cvColors().white,
                    enableBackgroundColor: context.cvColors().main,
                    enable: (_enableNextStep && _isTransferOrPaying == false),
                    onTap: () {
                      if (_enableNextStep && _isTransferOrPaying == false) {
                        if (widget.enterAmoutPageArgs?.fromType ==
                            MSXPayEnterAmountFromType.scanPay) {
                          /// 使用QR 的currency 就需要限制用户 不选择操作
                          final juPayTransferByModel = MSXPayTransferByModel(
                              1,
                              _currentAsset?.currencyConfig?.displayName?.toUpperCase() ??
                                  _currentAsset?.currency?.toUpperCase() ??
                                  '',
                              _amount,
                              _converCoin);
                          if (_qrResultModel?.userInfo != null) {
                            var arg = MSXPayEnterAmountPageArgs(
                                transferBy: juPayTransferByModel,
                                fromType: MSXPayEnterAmountFromType.transfer,
                                userInfo: MSXUserInfoModel(
                                    userId: _qrResultModel?.userInfo?.userId,
                                    nickName: _qrResultModel?.userInfo?.nickname));
                            context.push(MSXPayRouterManifest.JuPayConfirmPayment, extra: arg);
                          } else {
                            context.push(
                                '${MSXPayRouterManifest.juPayTransfer}?type=${JUPAY_TRANSFER_TYPE_SCAN}',
                                extra: juPayTransferByModel);
                          }
                        } else {
                          /// home页转账
                          final args = MSXPayTransferByModel(
                              1,
                              _currentAsset?.currencyConfig?.displayName?.toUpperCase() ??
                                  _currentAsset?.currency?.toUpperCase() ??
                                  '',
                              _amount,
                              _converCoin);
                          context.push(
                              '${MSXPayRouterManifest.juPayTransfer}?type=${JUPAY_TRANSFER_TYPE_HOME}',
                              extra: args);
                        }
                      }
                    },
                  ),
                ),
                MSXPayCustomNumericKeyword(_amountController),
                const SizedBox(height: MSXUIConstants.px_12),
              ],
            ),
          ),
        ));
  }

  void _onLifecycleEvent(LifecycleEvent event) async {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        // MSXLoading.show();
        await payHomeController.pullDownRequestData();
        // MSXLoading.dismiss();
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
