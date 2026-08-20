import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_remittance_respository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_pay/msx_event/msx_cexpay_clean_event.dart';
import 'package:msx/msx_pay/msx_p2p/msx_commons/msx_p2p_keys.dart';
import 'package:msx/msx_pay/msx_savo/msx_comoon/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_savo/msx_model/msx_cexpay_savo_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_cert/msx_cexpay_kyc_sumsub_tool.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_common/msx_cexpay_commons_params.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_model/msx_cexpay_remittance_model.dart';

class MSXJpRemittanceController extends MSXBaseController {
  String tradeType = 'sell';
  RxList<MSXSavoCrypto> cryptos = <MSXSavoCrypto>[].obs;
  RxList<MSXSavoCrypto> fiats = <MSXSavoCrypto>[].obs;
  Rx<MSXSavoCrypto> crypto = MSXSavoCrypto().obs;
  Rx<MSXSavoCrypto> fiat = MSXSavoCrypto().obs;
  Rx<MSXSavoChannels> channel = MSXSavoChannels().obs;
  String? fiatAmount;
  String? cryptoAmount;

  TextEditingController fiatController = TextEditingController();
  TextEditingController cryptoController = TextEditingController();
  Rx<MSXSavoModel?>? fiatSavoModel = Rx<MSXSavoModel?>(null);
  Rx<MSXSavoModel?>? cryptoSavoModel = Rx<MSXSavoModel?>(null);
  RxList<MSXSavoChannels> channels = <MSXSavoChannels>[].obs;


  MSXPayAssetOverviewModel? assetOverviewModel;
  ///juPay接口
  final networkRepository = MSXPayRepository();

  late MSXPayRepository _repositry;
  late MSXPayRemittanceRespository _remittanceRespository;
  RxList<MSXRemittanceModel> bankCards = <MSXRemittanceModel>[].obs;
  Rx<MSXRemittanceModel?> bankCard = Rx<MSXRemittanceModel?>(null);
  Rx<MSXQuoteSell> quoteSell = MSXQuoteSell().obs;

  Rx<MSXRemittanceOrderDetail?> remittanceOrderDetail =
      MSXRemittanceOrderDetail().obs;

  ///收款类型
  RxList<MSXPaymentType> paymentTypes = <MSXPaymentType>[].obs;

  ///页面加载状态
  RxBool isLoading = true.obs;
  RxBool isLoadBank = true.obs;
  RxBool isLoadAlipay = true.obs;
  RxBool isLoadConfirmOrder = true.obs;
  RxBool isLoadOrderDetail = true.obs;
  RxBool isLoadPaymentType = true.obs;

  ///下一步按钮
  Rx<bool> payCanNext =false.obs;
  Rx<bool> addBankCanNext = false.obs;

  ///收款下标
  RxInt selectIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    _repositry = MSXPayRepository();
    _remittanceRespository = MSXPayRemittanceRespository();
    fiatController.addListener(() {
      fiatAmount = fiatController.text;
      checkLimit(fiatController.text);
    });
    cryptoController.addListener(() {
      cryptoAmount = cryptoController.text;
    });
  }


  void getDatas(BuildContext context) async {
    try {
      assetOverviewModel = await networkRepository.balance();
      var cryptos = await _repositry.currency('1', tradeType: tradeType);
      var fiats = await _repositry.currency('0', tradeType: tradeType);

      if (cryptos != null && cryptos.length > 0) {
        this.cryptos.value = cryptos;
        crypto.value = cryptos[0];
      }

      if (fiats != null && fiats.length > 0) {
        this.fiats.value = fiats;
        this.fiat.value = fiats[0];
      }
      for (int i = 0; i < this.fiats.length; i++) {
        MSXSavoCrypto model = this.fiats[i];
        model.colorCode = colorCodes[i % 5];
      }
      var channels = await _repositry.channels(
          this.fiat.value.currency ?? '', this.crypto.value.currency ?? '',
          tradeType: tradeType);
      if (channels != null && channels.length > 0) {
        this.channels.value = channels;
        this.channel.value = this.channels[0];
      }

      var savoModel = MSXSavoModel(
        '1',
        context.l10n().jupay_remittance_estimated_amount_received,
        getFiatHint(),
        fiat.value.symbol,
        fiat.value.currency ?? "",
        fiat.value.colorCode,
        null,
        fiat.value.precision,
      );
      savoModel.lowLimit = double.tryParse(channel.value.lowLimit ?? '0.0');
      savoModel.upLimit = double.tryParse(channel.value.upLimit ?? '0.0');
      fiatSavoModel?.value = savoModel;
      var savoModel2 = MSXSavoModel(
        '2',
        context.l10n().ju_pay_payment_amount,
        '0',
        this.crypto.value.iconUrl,
        this.crypto.value.currency ?? '',
        null,
        null,
        this.crypto.value.precision,
        isShowAvailable: true,
        avaiableAmount: getCryptoBalance(crypto.value.currency ?? ''),
      );
      cryptoSavoModel?.value = savoModel2;
      isLoading.value = false;
      update();
    } catch (e) {
      isLoading.value = false;
      update();
    }
  }

  void refreshAvalibleAmount() {
    networkRepository.balance().then((value){
      assetOverviewModel=value;
      cryptoSavoModel?.value?.avaiableAmount= getCryptoBalance(crypto.value.currency ?? '');
      cryptoSavoModel?.refresh();
    });
  }

  String getFiatHint() {
    if (channels.length <= 0) {
      return '0';
    }
    return '${channel.value.lowLimit} ~ ${channel.value.upLimit}';
  }

  void requestChannels(bool isFiat, MSXSavoCrypto savoCrypto) async {
    _repositry
        .channels(
            isFiat ? savoCrypto.currency ?? '' : this.fiat.value.currency ?? '',
            !isFiat
                ? savoCrypto.currency ?? ''
                : this.crypto.value.currency ?? '',
            tradeType: tradeType)
        .then((channels) {
      if (channels != null&&channels.length>0) {
        this.channels.value = channels;
        this.channel.value = this.channels[0];
      } else{
        this.channels.clear();
        this.channel.value=MSXSavoChannels();
      }

        setSavoFiat(isFiat, savoCrypto);
        requestFiatLimit(
            isFiat, isFiat ? fiatAmount ?? '0.0' : cryptoAmount ?? '0.0');
    });
  }

  ///获取数据货币余额
  String? getCryptoBalance(String crypto) {
    var asset = assetOverviewModel?.assets?.firstWhere(
        (assets) => assets.currency?.toUpperCase() == crypto.toUpperCase());
    return asset?.availableAmount?.toDecimalString(
            scale: this.crypto.value.precision ?? 2, mGroupingSeparator: '') ??
        '0.00';
  }

  /**
   * 订单限制
   */
  void hanlderOrderLimit(BuildContext context){
    MSXPayKycSumsubTool().isSumsubCert(context, (success, type, error) {
      if (success) {
        checkCryptoValue();
        _remittanceRespository.checkOrder(tradeType,channel.value.channelId).then((value){
            if(value?.toUpperCase()=='OK'){
              // context.push(MSXPayRouterManifest.JuPayRemittancePaymentType);
              context.push(MSXPayRouterManifest.JuPayRemittanceConfirmOrder);
            }else if(value?.toUpperCase()=='FIAT_ORDER_1000'){
              showBasicDialog(
                title: context.l10n().jupay_savo_hint,
                content: context.l10n().jupay_savo_create_order_hint,
                positiveText: context.l10n().jc_i_know,
                context: context,
              );
            }else {
              var valueL10 = MSXLocalizationUtils.getString(context, value ?? '');
              XCMToast.message(valueL10);
            }
        });
      }
    });

  }

  void setSavoFiat(bool isFiat, MSXSavoCrypto savoCrypto) {
    if (isFiat) {
      this.fiat.value = savoCrypto;
      var savoModel = MSXSavoModel(
        '1',
        fiatSavoModel?.value?.title,
        getFiatHint(),
        fiat.value.symbol,
        fiat.value.currency ?? "",
        fiat.value.colorCode,
        null,
        savoCrypto.precision,
      );
      savoModel.lowLimit = double.tryParse(channel.value.lowLimit ?? '0.0');
      savoModel.upLimit = double.tryParse(channel.value.upLimit ?? '0.0');
      this.fiatSavoModel?.value = savoModel;
      checkLimit(fiatController.text);
    } else {
      this.crypto.value = savoCrypto;
      var savoModel2 = MSXSavoModel(
          '2',
          cryptoSavoModel?.value?.title,
          cryptoSavoModel?.value?.inputHint,
          this.crypto.value.iconUrl,
          this.crypto.value.currency ?? '',
          null,
          null,
          savoCrypto.precision,
          isShowAvailable: true,
          avaiableAmount: getCryptoBalance(crypto.value.currency ?? ''));
      if((cryptoAmount?.toDoubleOrNull()??0.0)>=(savoModel2.avaiableAmount?.toDoubleOrNull()??0.0)){
        cryptoController.text=savoModel2.avaiableAmount??'0';

      }
      this.fiatSavoModel?.value?.lowLimit =
          double.tryParse(channel.value.lowLimit ?? '0.0');
      this.fiatSavoModel?.value?.upLimit =
          double.tryParse(channel.value.upLimit ?? '0.0');
      this.fiatSavoModel?.value?.inputHint = getFiatHint();
      this.cryptoSavoModel?.value = savoModel2;
    }
    update();
  }

  void checkLimit(String value) {
    bool? canNext = false;
    if (value.isNotNullOrEmpty &&
        channel.value.lowLimit != null &&
        channel.value.upLimit != null) {
      var amount = double.tryParse(value) ?? 0.0;
      double lowLimit = double.tryParse(channel.value.lowLimit ?? '0.0') ?? 0.0;
      double upLimit = double.tryParse(channel.value.upLimit ?? '0.0') ?? 0.0;
      if (amount >= lowLimit && amount <= upLimit) {
        canNext = true;
      }
    }
    if (value.isNullOrEmpty) {
      fiatSavoModel?.value?.showFiatError = false;
    } else {
      fiatSavoModel?.value?.showFiatError = !canNext;
    }
    payCanNext.value = canNext;
    fiatSavoModel?.refresh();
    update();
  }

  /// 只在超过指定精度时才进行格式化，否则保持原样
  String _formatAmount(String value, int targetPrecision) {
    if (!value.contains('.')) {
      // 没有小数，不需要处理
      return value;
    }

    final parts = value.split('.');
    final currentPrecision = parts[1].length;

    // 如果当前精度 <= 目标精度，不修改
    if (currentPrecision <= targetPrecision) {
      return value;
    }

    // 超出目标精度才进行处理
    final d = Decimal.parse(value);
    return d.toStringAsFixed(targetPrecision);
  }

  ///获取限制
  void requestFiatLimit(bool isFiat, String text) {
    if (text.isNullOrEmpty) {
      text = '0';
    }
    var rate = getCryptoFiatRate();
    if (isFiat) {
      text = _formatAmount(text, this.fiatSavoModel?.value?.precision ?? 4);
      fiatController.text = text;
      this.fiatAmount = text;
      var fiatValue = double.tryParse(text);
      if (fiatValue == null) fiatValue = 1;
      String cryptoAmount = (fiatValue / rate).toString().toDecimalString(
              scale: this.crypto.value.precision ?? 2,
              mGroupingSeparator: '',
              mode: MSXRoundingMode.floor) ??
          '0.0';
      cryptoSavoModel?.value?.value = cryptoAmount;
      cryptoController.text = cryptoAmount;
      // if(cryptoSavoModel?.value?.isShowAvailable??false){
      //   if(cryptoAmount.toDouble() >=(cryptoSavoModel?.value?.avaiableAmount??'0.0').toDouble()){
      //     cryptoAmount=cryptoSavoModel?.value?.avaiableAmount??'0.0';
      //     var cryptoValue = double.tryParse(text);
      //     if (cryptoValue == null) cryptoValue = 1.0;
      //     String fiatAmount = (cryptoValue * rate).toString().toDecimalString(
      //         scale: this.fiat.value.precision ?? 2, mGroupingSeparator: '',mode:MSXRoundingMode.floor) ??
      //         '0.0';
      //     requestFiatLimit(false,fiatAmount);
      //   }
      // }
    } else {
      text = _formatAmount(text, this.cryptoSavoModel?.value?.precision ?? 4);
      cryptoController.text = text;
      this.cryptoAmount = text;
      var cryptoValue = double.tryParse(text);
      if (cryptoValue == null) cryptoValue = 1.0;
      String fiatAmount = (cryptoValue * rate).toString().toDecimalString(
              scale: this.fiat.value.precision ?? 2,
              mGroupingSeparator: '',
              mode: MSXRoundingMode.floor) ??
          '0.0';
      fiatSavoModel?.value?.value = cryptoAmount;
      fiatController.text = fiatAmount;
    }
    update();
  }

  /**
   * 数币.结尾删除
   */
  void checkCryptoValue() {
    var isEndWithD = cryptoAmount?.endsWith('.');
    if (isEndWithD ?? false) {
      if ((cryptoAmount?.length ?? 0) > 0) {
        var newCrypto = cryptoAmount!.substring(0, cryptoAmount!.length - 1);
        cryptoAmount = newCrypto;
        cryptoSavoModel?.value?.value = cryptoAmount;
        cryptoController.text = cryptoAmount ?? '0';
      }
    }
  }

  double getCryptoFiatRate() {
    return double.tryParse((channel.value.cryptoFiatRate ?? '1.0')) ?? 1.0;
  }

  /**
   * 添加银行卡
   */
  void addBankCard(BuildContext context, MSXRemittanceModel remittanceModel) {
    MSXLoading.show();
    _remittanceRespository.addBankCard(remittanceModel,(error){
      return _handleCreateOrderError(context,error);
    }).then((isSuccess) {
      MSXLoading.dismiss();
      if (isSuccess ?? false) {
        XCMToast.message(context.l10n().success);
        context.popHybrid(true);
      }
    });
  }

  bool _handleCreateOrderError(BuildContext context, MSXJCBizError code) {
    ///金额限制
    final paymentAmountLimitError = 'RECEIVE_WAY_OVER_LIMIT';
    //支付密码错误 closePayDialog
    if (code.message == paymentAmountLimitError) {
      var infoContent =context.l10n().jupay_remittance_max_add_bank.format([code.ma[0],code.ma[1]]);
      XCMToast.message(infoContent);
      return true;
    }
    return false;
  }
  void updateBandCard(BuildContext context, MSXRemittanceModel remittanceModel) {
    MSXLoading.show();
    _remittanceRespository.updateBankCard(remittanceModel).then((isSuccess) {
      MSXLoading.dismiss();
      if (isSuccess ?? false) {
        XCMToast.message(context.l10n().success);
        context.popHybrid();
      }
    });
  }

  void isAddCardCanNext(MSXRemittanceModel? remittanceModel) {
    if (remittanceModel != null &&
        remittanceModel.lastName.isNotNullOrEmpty &&
        remittanceModel.firstName.isNotNullOrEmpty &&
        remittanceModel.cardNum.isNotNullOrEmpty &&
        remittanceModel.city.isNotNullOrEmpty &&
        remittanceModel.address.isNotNullOrEmpty&&
        remittanceModel.certificateNum.isNotNullOrEmpty&&
        remittanceModel.birthDay.isNotNullOrEmpty
    ) {
      addBankCanNext.value = true;
    } else {
      addBankCanNext.value = false;
    }
    update();
  }

  /**
   * 渠道
   */
  void changePayChannel(int index) {
    this.channel.value = this.channels[index];
    this.fiatSavoModel?.value?.setInputHint(getFiatHint());
    this.fiatSavoModel?.value?.setLimit(
        double.tryParse(channel.value.lowLimit ?? '0.0'),
        double.tryParse(channel.value.upLimit ?? '0.0'));
    requestFiatLimit(true,fiatController.text);
    checkLimit(fiatController.text);
    this.channels.refresh();
    this.fiatSavoModel?.refresh();
  }

  /**
   * 银行卡，支付宝列表
   */
  Future<bool?> getBankCards(String? type) async{
   return await  _remittanceRespository
        .getBankCards(channel.value.channelId, type,fiat.value.currency??'')
        .then((remittances) {
      if (remittances != null) {
        bankCards.value = remittances;
        if (remittances.length > 0 && bankCard.value == null) {
          bankCard.value = remittances[0];
        }
        if (type == ALIPAY) {
          isLoadAlipay.value = false;
        } else {
          isLoadBank.value = false;
        }
      }
      update();
      return true;
    });
  }

  /**
   * 报价
   */
  void getQuoteSell() {
    _remittanceRespository
        .getQuoteSell(channel.value.channelId, fiat.value.currency,
            crypto.value.currency, cryptoAmount, bankCard.value?.id)
        .then((value) {
      if (value != null) {
        quoteSell.value = value;
        isLoadConfirmOrder.value = false;
        update();
      }
    });
  }

  /**
   * 创建订单
   */
  void createOrder(BuildContext context, {BoolCallback? onSuccess}) {
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      MSXLoading.show();
      getFaCheckItem(
              faBizType: MSXFaBizType.settingJuPayPwd.value,
              faCheckId: null,
              userName: null)
          .then((value) {
        MSXLoading.dismiss();
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context,
                faBizType: MSXFaBizType.settingJuPayPwd,
                model: value,
                puzzleValidateString: "")
            .then((faResultId) {
          MSXLoading.show();
          if (faResultId != null) {
            _remittanceRespository
                .createOrder(channel.value.channelId, fiat.value.currency,
                    crypto.value.currency, cryptoAmount, bankCard.value?.id,faResultId)
                .then((value) {
              MSXLoading.dismiss();
              if (value?.createStatus != 0) {
                Navigator.popUntil(context, (route) {
                  return route.settings.name == MSXPayRouterManifest.juPayHome;
                });
                eventBus.fire(MSXPayCleanEvent(true, JUPAY_HOME_REMITTANCE));
                context.push(
                    '${MSXPayRouterManifest.JuPayRemittanceOrderDetail}?orderId=${value?.orderNo ?? ''}');
                onSuccess?.call(true);
              } else {
                XCMToast.message(context.l10n().jupay_remittance_order_pendding);
                onSuccess?.call(false);
              }
            });
          }else{
            onSuccess?.call(false);
            MSXLoading.dismiss();
          }
        });
      });
    });
  }

  Future<bool?> delBankCard(int? cardId, int index) async {
    MSXLoading.show();
    return await _repositry.delBankCard(cardId).then((isSuccess) {
      MSXLoading.dismiss();
      if (isSuccess != null && isSuccess) {
        bankCards.removeAt(index);
        if (bankCards.length > 0) {
          bankCard.value = bankCards[0];
        } else {
          bankCard.value = null;
        }
        update();
        return true;
      }
    });
  }

  /**
   * 通过订单id查询订单详情
   */
  void getOrderDetailById(String? id) {
    _remittanceRespository.getOrderDetailById(id).then((value) {
      isLoadOrderDetail.value = false;
      remittanceOrderDetail.value = value;
      update();
    });
  }

  /**
   * 通过txid查询订单详情
   */
  void getOrderDetailByTxId(String? id) {
    _remittanceRespository.getOrderDetailByTxId(id).then((value) {
      isLoadOrderDetail.value = false;
      remittanceOrderDetail.value = value;
      update();
    });
  }

  void getPaymentTypeList() {
    _remittanceRespository
        .getPaymentTypeList(channel.value.channelId ?? 0, 'CHN',fiat.value.currency??'')
        .then((value) {
      if (value != null) paymentTypes.value = value;
      isLoadPaymentType.value = false;
      update();
    });
  }

  void changeBankcard(int index) {
    bankCard.value = bankCards[index];
    bankCards.refresh();
  }
}
