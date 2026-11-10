import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_aeon/msx_pay_aeon_controller.dart';
import 'package:msx/msx_pay/msx_constants/msx_pay_network_code.dart';
import 'package:msx/msx_pay/msx_pay/msx_cert/msx_cexpay_kyc_person_tool.dart';
import 'package:msx/msx_pay/msx_pay/msx_cert/msx_cexpay_user_bind_email_tool.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_cexpay_transfer_by_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_cexpay_qr_parse_tool.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_price_calculator_tool.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_adaptive_row_text_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_pay_password_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_quick_function_more_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_balance_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_enter_amount_page_args.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_qr_result_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_pay_home_child_base_controller.dart';

/// 控制器：MSXPayHomeController
class MSXPayHomeController extends GetxController {
  MSXPayHomeController({Future<MSXPayQrResultModel?> Function(String)? parseQr})
      : _parseQrOverride = parseQr;

  final networkRepository = MSXPayRepository();
  final Future<MSXPayQrResultModel?> Function(String)? _parseQrOverride;

  Future<MSXPayQrResultModel?> _parseQr(String code) =>
      _parseQrOverride?.call(code) ?? networkRepository.parseQR(qrCodeId: code);

  final GlobalKey<MSXPayPasswordState> _payPasswordkey = GlobalKey<MSXPayPasswordState>();
  MSXPayQrResultModel? _qrResultModel;
  Rx<MSXWalletBalanceModel> balanceModel = MSXWalletBalanceModel().obs;
  var isInitHomePageNetworkLoaded = false.obs;
  RxString balance = ''.obs;
  RxString unit = ''.obs;
  RxBool isShowMoreButton = false.obs;
  bool? _userHasPassword;
  bool? isFrozen;
  bool? _isEmailBind;
  bool? _isCompletePersonKyc;
  RxInt decimalPlace = 4.obs;

  MSXUserInfoModel? userInfoModel;
  List<MSXPayBalanceModel> balances = [];

  //总资产的数据
  MSXPayAssetOverviewModel? assetOverviewModel;

  MSXPayAssetItemModel? defaultQrReceivedAsset;

  MSXPayBalanceModel? currentPaymentBalance;
  RxBool isShowAsset = true.obs;
  final RefreshController refreshController = RefreshController(initialRefresh: false);
  final isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";

  //from home qrcode
  String? fromQrcode;

  //handle AEON Controller;
  MSXJpAeonController? aeonController;

  //manage subview controller
  List<MSXPayHomeChildBaseController> _childControllers = [];

  ///just UI control for update
  RxInt navigationBarColorAlpha = 0.obs;

  void onInit() async {
    super.onInit();
    userInfoModel = await MSXUserInfoManager().getUserInfo();
    pullDownRequestData(isInit: true);
  }

  //
  void addChildController(MSXPayHomeChildBaseController controller) {
    if (!_childControllers.contains(controller)) {
      _childControllers.add(controller);
    }
  }

  /// 处理支付页扫码和外部传入的支付二维码。
  Future<void> handleScanQrCode(BuildContext context, String value) async {
    if (!context.mounted || isClosed) return;
    try {
      final decoded = decodeIfBase64(value) ?? value;
      final aeonCurrency = MSXPayQRParseTool.isAEONBusiness(decoded);
      if (MSXPayQRParseTool.isMSXPayBusiness(decoded)) {
        if (!_checkUserBeAllowPaymentOrTransfer(context, MSXPayFeatureId.scan)) return;
        await _handleMSXPayQRBusiness(context, decoded);
      } else if (aeonCurrency != null) {
        await _handleAEONQRBusiness(context, decoded, aeonCurrency);
      } else {
        final query = MSXPayQRParseTool.isGatewayBusiness(decoded);
        if (query == null) {
          _tipNotSupportQR(context);
        } else if (_checkUserBeAllowPaymentOrTransfer(context, MSXPayFeatureId.scan)) {
          await _handleGatewayQRBusiness(context, decoded, query);
        }
      }
    } catch (error) {
      debugPrint('[PayScan] processing failed: ${error.runtimeType}');
    }
  }

  void _tipNotSupportQR(BuildContext context) {
    showBasicDialog(
      title: context.l10n().tips,
      content: context.l10n().msx_pay_scan_supported_qr,
      positiveText: context.l10n().i_know,
      context: context,
    );
  }

  // void handleScanQrCode(BuildContext context, String value) async {
  //   //Kyc 认证 判断
  //   // KYC>支付密码>邮箱
  //   //区分处理
  //   String? qrAEON = null;
  //   if (MSXPayQRParseTool.isJuPayBusiness(value)) {
  //     if (!_checkUserBeAllowPaymentOrTransfer(context, MSXPayFeatureId.scan)) return;
  //     _handleJuPayQRBusiness(context, value);
  //   } else if ((qrAEON = MSXPayQRParseTool.isAEONBusiness(value)).isNotNullOrEmpty) {
  //     if (_isCompletePersonKyc != true) {
  //       _isCompletePersonKyc = await MSXPayKycPersonTool()
  //           .isKycCert(context, (bool success, MSXPayKycPersonErrorType? type, String? error) {});
  //       if (!_isCompletePersonKyc!) return;
  //     }
  //
  //     if (_isEmailBind == null || _isEmailBind == false) {
  //       MSXLoading.show();
  //       bool isEmailBind = await MSXPayUserBindEmailTool().isBindEmailCert(context);
  //       MSXLoading.dismiss();
  //       _isEmailBind = isEmailBind;
  //       if (isEmailBind == false) {
  //         return;
  //       }
  //     }
  //
  //     if (!_checkUserBeAllowPaymentOrTransfer(context, MSXPayFeatureId.scan)) return;
  //
  //     if (_isEmailBind == true) {
  //       _handleAEONQRBusiness(context, value, qrAEON!);
  //     }
  //   } else {
  //     showBasicDialog(
  //       title: context.l10n().tips,
  //       content: context.l10n().jupay_scan_supported_qr,
  //       positiveText: context.l10n().i_know,
  //       context: context,
  //     );
  //   }
  // }

  Future<void> _handleMSXPayQRBusiness(BuildContext context, String value) async {
    MSXLoading.show();
    final MSXPayQrResultModel? result;
    try {
      result = await _parseQr(value);
    } finally {
      MSXLoading.dismiss();
    }
    if (!context.mounted || isClosed) return;
    if (result != null && _checkIfTheUserOwnsThisCoin(context, result.currency ?? 'usdt')) {
      if (result.amountStr.isNotNullOrEmpty) {
        // //直接首页弹框 让用户输入付款信息
        _qrResultModel = result;
        final priceInfo = MSXPriceCalculatorTool.converCoin2CurrencyCoinToPriceInfo(
            result.amountStr?? '',
            coin: result.currency ?? '');
        // final tmpConverAmount = priceInfo == null ? '' : '${priceInfo.unit}${priceInfo.eqPrice}';
        final msxPayTransferByModel = MSXPayTransferByModel(
            3,
            _qrResultModel?.currency?.toUpperCase() ?? '',
            _qrResultModel?.amountStr ?? '',
            priceInfo?.eqPrice ?? '');
        var arg = MSXPayEnterAmountPageArgs(
            transferBy: msxPayTransferByModel,
            fromType: MSXPayEnterAmountFromType.transfer,
            userInfo: MSXUserInfoModel(
                userId: _qrResultModel?.userInfo?.userId,
                nickName: _qrResultModel?.userInfo?.nickname));
        context.push(MSXPayRouterManifest.MSXPayConfirmPayment, extra: arg);

      } else {
        final arg = MSXPayEnterAmountPageArgs(
            fromType: MSXPayEnterAmountFromType.scanPay, userInfo: null, qrCodeResult: result);
        context.push(MSXPayRouterManifest.msxPayEnterAmount, extra: arg);
      }
    }
  }

  Future<void> _handleAEONQRBusiness(BuildContext context, String value, String qrAEON) async {
    //Kyc 认证 判断
    // KYC>支付密码>邮箱
    //区分处理
    if (_isCompletePersonKyc != true) {
      _isCompletePersonKyc = await MSXPayKycPersonTool()
          .isKycCert(context, (bool success, MSXPayKycPersonErrorType? type, String? error) {});
      if (!context.mounted || isClosed || _isCompletePersonKyc != true) return;
    }
    if (_isEmailBind == null || _isEmailBind == false) {
      MSXLoading.show();
      final bool isEmailBind;
      try {
        isEmailBind = await MSXPayUserBindEmailTool().isBindEmailCert(context);
      } finally {
        MSXLoading.dismiss();
      }
      if (!context.mounted || isClosed) return;
      _isEmailBind = isEmailBind;
      if (isEmailBind == false) {
        return;
      }
    }
    if (!_checkUserBeAllowPaymentOrTransfer(context, MSXPayFeatureId.scan) ||
        _isEmailBind == false) {
      return;
    }
    if (aeonController == null && (aeonController = MSXPayService.aeonController) == null) {
      aeonController = MSXPayService.initController<MSXJpAeonController>(
            () => MSXJpAeonController(),
        delCache: true,
        permanent: true,
      );
    }
    aeonController?.handleQrCode(context, value, qrAEON);
  }

  Future<void> _handleGatewayQRBusiness(BuildContext context, String value, Map queryParameters) async {
    String? qr;
    try {
      qr = queryParameters['qr'];
    } catch (e) {
      _tipNotSupportQR(context);
      return;
    }
    if (qr == null) {
      _tipNotSupportQR(context);
      return;
    }
    MSXLoading.show();
    final MSXPayQrResultModel? result;
    try {
      result = await _parseQr(qr);
    } finally {
      MSXLoading.dismiss();
    }
    if (!context.mounted || isClosed) return;
    if (result != null && _checkIfTheUserOwnsThisCoin(context, result.currency ?? 'usdt')) {
      if (result.amount != null && result.amount! > 0) {
        //模拟测试
        final arg = MSXPayEnterAmountPageArgs(
            fromType: MSXPayEnterAmountFromType.gatewayScanPay,
            userInfo: null,
            qrCodeResult: result);
        context.push(MSXPayRouterManifest.MSXPayGatewayConfirmPayPage, extra: arg);
        return;
      }
    }
  }

  bool _checkIfTheUserOwnsThisCoin(BuildContext context, String currency) {
    final result = assetOverviewModel?.assets
        ?.firstWhereOrNull((t) => t.currency?.toLowerCase() == currency.toLowerCase());
    if (result == null) {
      showBasicDialog(
        title: context.l10n().msx_pay_tip,
        content: context.l10n().msx_pay_scan_update,
        positiveText: context.l10n().msx_pay_update,
        positiveOnPressed: () {
          context.pop();
          pullDownRequestData(isInit: true);
        },
        context: context,
      );
      return false;
    }
    return true;
  }

  void handleFeatureTap(
      BuildContext context, MSXPayFeatureId itemId, Function(MSXPayFeatureId)? callBack) {
    switch (itemId) {
      case MSXPayFeatureId.scan:
        if (_checkUserBeAllowPaymentOrTransfer(context, itemId)) {
          _scanPayQr(context);
        }
        break;
      case MSXPayFeatureId.pay:
      // Handle pay action
        break;
      case MSXPayFeatureId.receive:
        context.push(MSXPayRouterManifest.msxPayQrPage);
        // Handle receive action
        break;
      case MSXPayFeatureId.transfer:
        if (_checkUserBeAllowPaymentOrTransfer(context, itemId)) {
          if (callBack != null) {
            callBack.call(MSXPayFeatureId.transfer);
          }
          // context.push(MSXPayRouterManifest.juPayTransfer);
        }
        break;
      case MSXPayFeatureId.topup:
        pushToDeposit(type: "1");
        // Handle topup action
        break;
      case MSXPayFeatureId.savo:
        context.push(MSXPayRouterManifest.MSXPaySavoBuy);
        break;
      case MSXPayFeatureId.remittance:
        if (callBack != null) {
          callBack.call(MSXPayFeatureId.remittance);
        }
        // context.push(MSXPayRouterManifest.JuPayRemittanceHomePage);
        break;
      case MSXPayFeatureId.redPacket:
      // Handle red packet action
        break;
      case MSXPayFeatureId.order:
        context.push(MSXPayRouterManifest.MSXPayOrderRecordPage);
        break;
      case MSXPayFeatureId.c2c:
        pushP2pTrading(context);
        break;
      case MSXPayFeatureId.quickBuyCoin:
        pushThirdParty(context);
        break;
      case MSXPayFeatureId.financial:
        openFinancingPageNew(context);
        break;
      case MSXPayFeatureId.more:
        showQuickFunctionMoreDialog(context, onFeatureTap: (MSXPayFeatureId onTapItemId) {
          handleFeatureTap(context, onTapItemId, callBack);
        });
        break;
      default:
        break;
    }
  }

  bool _checkUserBeAllowPaymentOrTransfer(BuildContext context, MSXPayFeatureId itemId) {
    if (_userHasPassword != null && _userHasPassword == false) {
      final content = itemId == MSXPayFeatureId.scan
          ? context.l10n().msx_pay_need_set_pin_before_qrpay
          : context.l10n().msx_pay_need_set_pin_before_transfer;

      showBasicDialog(
        title: context.l10n().msx_pay_please_set_payment_pin,
        content: content,
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().msx_pay_set_now,
        context: context,
        positiveOnPressed: () {
          context.pop();
          _setPayPwd(context);
        },
      );
      return false;
    } else if (isFrozen == true) {
      showBasicDialog(
        title: context.l10n().msx_pay_account_frozen,
        content: context.l10n().msx_pay_account_frozen_24h,
        positiveText: context.l10n().jc_i_know,
        context: context,
      );
      return false;
    }
    return true;
  }

  void setPaymentPwdDone() {
    _userHasPassword = true;
  }

  Future<bool> initRequestData() async {
    assetOverviewModel = await networkRepository.balance();
    if (assetOverviewModel != null) {
      _handleBalance(assetOverviewModel!);
    }
    await checkUserhasPassword();
    await checkUserFrozenStatus();
    return assetOverviewModel != null;
  }

  //##Mark -network
  // update user balance data and transfer record
  Future<bool> pullDownRequestData({bool isInit = false}) async {
    if (Global.channelConfigModel?.appConfig?.hindLegalTender != false) {
      return false;
    }
    if (isInit == true) {
      isInitHomePageNetworkLoaded.value = false;
    }
    assetOverviewModel = await networkRepository.balance();
    if (assetOverviewModel != null) {
      _handleBalance(assetOverviewModel!);
    }
    _childControllers.forEach((c) async => await c.pullRefreshData());
    // fetchNewTransferRecord();
    if (isInit == true) {
      await checkUserhasPassword();
      await checkUserFrozenStatus();
      isInitHomePageNetworkLoaded.value = true;
    }

    return assetOverviewModel != null;
  }

  //check user setting pwd
  Future<bool?> checkUserhasPassword() async {
    return _userHasPassword = await networkRepository.checkUserHasPassword();
  }

  Future<bool?> checkUserFrozenStatus() async {
    return isFrozen = await networkRepository.checkUserFrozenStatus();
  }

  void _createScanQRPaymentOrder(BuildContext context, String QRCodeId, String currency,
      String amount, String paymentPin, String? remark) async {
    MSXLoading.show();
    final result = await networkRepository.createScanPayOrder(
        qrcodeId: QRCodeId,
        currency: currency,
        amount: amount,
        paymentPin: paymentPin,
        apiErrorHandler: (error) {
          return _handleInputPwd(error.message, context);
        });
    MSXLoading.dismiss();
    if (result != null) {
      _payPasswordkey.currentState?.closePayDialog();
      context.push(MSXPayRouterManifest.MSXPayTransferRecordInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(transaction: result, isBackHome: true));
    }
  }

  //##Mark -- privete methods
  Future<void> _scanPayQr(BuildContext context) async {
    try {
      final value = await context.push<Object>(
          '${MSXRouterManifest.scanQrPage}?isSemiTransparent=false');
      if (!context.mounted || isClosed || value is! String) return;
      await handleScanQrCode(context, value);
    } catch (error) {
      debugPrint('[PayScan] request failed: ${error.runtimeType}');
    }
  }

  void _handleBalance(MSXPayAssetOverviewModel assetOverViewModel) {
    if (assetOverViewModel.totalUsdtAmount.isNotNullOrEmpty) {
      currentPaymentBalance =
          MSXPayBalanceModel(available: assetOverViewModel.totalUsdtAmount, currency: 'USDT');
    }
    _setTotalAssets(assetOverViewModel.totalUsdtAmount, assetOverViewModel.totalBtcAmount);
    defaultQrReceivedAsset = assetOverViewModel.assets?.first;
    assetOverViewModel.assets?.forEach((asset) {
      final priceInfo =
      MSXPriceCalculatorTool.converCoin2CurrencyCoinToPriceInfo(asset.convertUsdtAmount ?? '0.0');
      asset.priceInfo = priceInfo;
      asset.currencyConfig =
          MSXCurrencyConfigRepository().getCurrencyConfig(currency: asset.currency ?? '');
      ;
      if (asset.currency?.toLowerCase() == 'usdt') {
        defaultQrReceivedAsset = asset;
      }
    });
    currentPaymentBalance =
        currentPaymentBalance ?? MSXPayBalanceModel(available: '0.0000', currency: 'USDT');
    currentPaymentBalance?.currencyConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: currentPaymentBalance?.currency ?? 'USDT');
    var amount = currentPaymentBalance?.available ?? '';
    amount = amount.replaceAll(',', '');
    currentPaymentBalance?.convertLocalCurrency = MSXConvertRepository().currency;
    currentPaymentBalance?.unit = MSXConvertRepository().getLegalTenderUnit();
    currentPaymentBalance?.eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: currentPaymentBalance?.currency ?? 'USDT',
        amount: amount,
        fiat: MSXConvertRepository().currency) ??
        '';
  }

  //获取折合汇率列表
  void getCoinConvertRateList() async {
    balanceModel.value.isShowAsset.value = (await MSXWalletPrefs.getAssetIsEyes())!;
  }

  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    gettingStatus();
  }

  //获取金额显示状态
  void gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        balanceModel.value.isShowAsset.value = true;
        changeAssetStatus(balanceModel.value.isShowAsset.value);
      } else {
        balanceModel.value.isShowAsset.value = value;
      }
      update();
    });
  }

  //获取资产
  void _setTotalAssets(String? totalAssets, String? tototalAssetsBtc) async {
    if (totalAssets != null) {
      String? convertAmount = MSXWalletRepository()
          .calculatePricingCurrency("usdt", totalAssets.removeGroupingSeparator() ?? '0.00');

      if (balanceModel.value.coinCovert.value.toLowerCase() == 'btc') {
        balanceModel.value.totalAssetsAmount.value =
            tototalAssetsBtc?.removeGroupingSeparator()?.toTotalAssetDecimalString() ?? "0.00";
      } else {
        balanceModel.value.totalAssetsAmount.value =
            totalAssets.removeGroupingSeparator()?.toTotalAssetDecimalString() ?? "0.00";
      }
      balanceModel.value.totalAssetsConvertAmount.value = convertAmount ?? "0.00";
    } else {
      balanceModel.value.totalAssetsAmount.value = getUSDTZeroAssetText();
    }
    update();
  }

  //mark -- UI quick method

  //quick payment
  void _showQuickQRPayment(BuildContext context, String amount, String nickName, int uid,
      MSXCurrencyConfig? currencyConfig, String currency) {
    final priceInfo =
    MSXPriceCalculatorTool.converCoin2CurrencyCoinToPriceInfo(amount, coin: currency);
    final tmpConverAmount = priceInfo == null ? '' : '${priceInfo.unit}${priceInfo.eqPrice}';

    final content = Padding(
        padding: const EdgeInsets.only(left: 20, right: 20),
        child: Column(
          children: [
            Text(
              context.l10n().msx_pay_arrival_amount,
              style: context.font14().copyWith(
                color: context.cvColors().textThird,
              ),
            ),
            const SizedBox(
              height: 10,
            ),
            SizedBox(
              height: 24,
              child: Center(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                      child: MSXJCNetWorkImage(currencyConfig?.logo ?? ''), // 替换为你的 USDT 图标路径
                      width: 24,
                      height: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      amount,
                      style: context.font22().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      currencyConfig?.displayName ?? currency.toUpperCase(),
                      style: context.font22().copyWith(
                        color: context.cvColors().textThird,
                        fontWeight: MSXFontWeightXT.bold,
                      ),
                    ),
                  ])),
            ),
            const SizedBox(
              height: 4,
            ),
            Text(
              "≈${tmpConverAmount}",
              style: context.font14().copyWith(
                color: context.cvColors().textThird,
              ),
            ),
            const SizedBox(
              height: 40,
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: context.cvColors().devideThiredLine, width: 0.5),
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Text(context.l10n().msx_pay_receiver_info,
                        textAlign: TextAlign.start,
                        style: context.font12().copyWith(
                          color: context.cvColors().textFirst,
                        )),
                  ),
                  // 收款人信息
                  const SizedBox(height: 12),
                  MSXAdaptiveRowTextWidget(
                    leftText: context.l10n().msx_pay_user_nickname,
                    rightText: nickName,
                    removedSpace: 112,
                  ),
                  const SizedBox(height: 12),
                  MSXAdaptiveRowTextWidget(
                    leftText: 'JU UID',
                    rightText: '${uid}',
                    removedSpace: 112,
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            Container(
              width: double.infinity, // 宽度撑满,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: context.cvColors().bgThird,
                borderRadius: BorderRadius.circular(8),
              ),
              child: IntrinsicHeight(
                // 关键：让 Row 子元素高度一致
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center, // 图标和文字居中对齐
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      // 保证图标垂直居中
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxPayInfo, noDark: true),
                        width: 16,
                        height: 16,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        context.l10n().msx_pay_verify_receiver_info,
                        softWrap: true,
                        style: context.font12().copyWith(
                          color: context.cvColors().textFirst,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(
              height: 24,
            ),
            InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                  showPayPassword(context, _payPasswordkey, (code) {
                    final userCode = code as String?;
                    if (userCode != null) {
                      // Navigator.of(context).pop();

                      _createScanQRPaymentOrder(
                          context,
                          _qrResultModel?.qrcodeId ?? '',
                          _qrResultModel?.currency ?? 'USDT',
                          '${_qrResultModel?.amount}',
                          userCode,
                          null);
                    }
                  });
                },
                child: Container(
                  alignment: Alignment.center,
                  height: 48,
                  decoration: BoxDecoration(
                      color: context.cvColors().main, borderRadius: BorderRadius.circular(24)),
                  child: Text(context.l10n().confirm,
                      style: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.medium, color: context.cvColors().textWhite)),
                )),
            Platform.isIOS ? const SizedBox(height: 20) : const SizedBox(height: 0),
          ],
        ));

    showJCModalBottomSheet(context, context.l10n().msx_pay_confirm_payment, content, 379 + 60,
        titleOnLeft: false);
  }

  ///mark -set payment password
  void _setPayPwd(BuildContext context) {
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      MSXLoading.show();
      getFaCheckItem(faBizType: MSXFaBizType.settingJuPayPwd.value, faCheckId: null, userName: null)
          .then((value) {
        MSXLoading.dismiss();
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context,
            faBizType: MSXFaBizType.settingJuPayPwd, model: value, puzzleValidateString: "")
            .then((faResultId) {
          if (faResultId != null) {
            context.push('${MSXPayRouterManifest.MSXPaySettingPayPwdPage}?=&faResultId=$faResultId');
          }
        });
      });
    });
  }

  ///处理输入密码错误情况
  bool _handleInputPwd(String code, BuildContext context) {
    //支付密码错误 closePayDialog
    if (code == MSXPayNetworkCode.psdError) {
      _payPasswordkey.currentState?.showErrorMsg(context.l10n().msx_pay_input_pwd_error_hint);
      return true;
    }
    //冻结
    else if (code == MSXPayNetworkCode.accountFreeze) {
      _payPasswordkey.currentState?.closePayDialog();
      isFrozen = true;
      showBasicDialog(
        title: context.l10n().msx_pay_account_frozen,
        content: context.l10n().msx_pay_account_frozen_24h,
        positiveText: context.l10n().jc_i_know,
        context: context,
      );
      return true;
    }
    _payPasswordkey.currentState?.closePayDialog();
    return false;
  }

  /// switch web3 or trade
  void handleNavigationChangedMode(BuildContext context, MSXHomeModeSelectionType type) {
    if (type == MSXHomeModeSelectionType.pay) return;
    switch (type) {
      case MSXHomeModeSelectionType.exchange:
        eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: true));
        context.go(MSXRouterManifest.mainPage);
        break;
      case MSXHomeModeSelectionType.web3wallet:
        // 兼容历史模式值，独立钱包已退役。
        break;
      case MSXHomeModeSelectionType.pay:
        break;
    }
  }

  @override
  void onClose() {
    _childControllers.clear();
    super.onClose();
  }
}
