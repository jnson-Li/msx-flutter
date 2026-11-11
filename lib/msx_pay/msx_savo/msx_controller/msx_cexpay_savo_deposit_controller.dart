import 'package:msx/msx_common/msx_exact_money.dart';
import 'dart:async';
import 'dart:convert';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_pay/msx_deposit/msx_controller/msx_pay_deposit_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_pay/msx_krw/msx_model/msx_pay_krw_model.dart';
import 'package:msx/msx_pay/msx_constants/msx_payment_channel_colors.dart';
import 'package:msx/msx_pay/msx_pay/msx_cert/msx_cexpay_kyc_sumsub_tool.dart';
import 'package:msx/msx_pay/msx_pay/msx_cert/msx_cexpay_user_bind_email_tool.dart';
import 'package:msx/msx_pay/msx_savo/msx_comoon/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_savo/msx_model/msx_cexpay_savo_model.dart';

class MSXPaySavoDepositController extends MSXPayDepositController {
  RxList<MSXSavoCrypto> cryptos = <MSXSavoCrypto>[].obs;
  RxList<MSXSavoCrypto> fiats = <MSXSavoCrypto>[].obs;
  Rx<MSXSavoCrypto> crypto = MSXSavoCrypto().obs;
  Rx<MSXSavoCrypto> fiat = MSXSavoCrypto().obs;
  Rx<bool> isWaitting = true.obs;
  RxList<MSXSavoChannels> channels = <MSXSavoChannels>[].obs;
  Rx<MSXSavoChannels> channel = MSXSavoChannels().obs;
  Rx<MSXSavoModel?>? fiatSavoModel = Rx<MSXSavoModel?>(null);
  Rx<MSXSavoModel?>? cryptoSavoModel = Rx<MSXSavoModel?>(null);
  Rx<MSXSavoPayLimit?> limit = Rx<MSXSavoPayLimit?>(null);
  TextEditingController fiatController = TextEditingController();
  TextEditingController cryptoController = TextEditingController();
  late MSXPayRepository _repositry;
  late MSXPayKrwRepository _msxPayKrwRepository;

  String? fiatAmount;
  String? cryptoAmount;

  Rx<bool> isBindCard = false.obs;
  RxList<MSXSavoBankCard>? savoBankCards = <MSXSavoBankCard>[].obs;
  Rx<MSXSavoBankCard?> savoBankCard = Rx<MSXSavoBankCard?>(null);

  Rx<bool> isEdit = false.obs;

  //界面加载动画
  Rx<bool> isLoading = true.obs;

  Rx<bool> payCanNext = false.obs;
  Rx<int> countdownTime = 30.obs;

  /// 轮播的定时器
  Timer? _carouselTimer;

  ///缓存绑定邮箱
  bool? _isEmailBind;

  @override
  void onInit() {
    super.onInit();
    _repositry = MSXPayRepository();
    _msxPayKrwRepository = MSXPayKrwRepository();
    fiatController.addListener(() {
      fiatAmount = fiatController.text;
      checkLimit(fiatController.text);
    });
    cryptoController.addListener(() {
      cryptoAmount = cryptoController.text;
    });
  }

  void setBankCard(MSXSavoBankCard? bankCard) {
    savoBankCard.value = bankCard;
    update();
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
      savoModel.lowLimit = msxMoneyDecimal(channel.value.lowLimit);
      savoModel.upLimit = msxMoneyDecimal(channel.value.upLimit);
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
      );
      this.fiatSavoModel?.value?.lowLimit=msxMoneyDecimal(channel.value.lowLimit);
      this.fiatSavoModel?.value?.upLimit=msxMoneyDecimal(channel.value.upLimit);
      this.fiatSavoModel?.value?.inputHint=getFiatHint();
      this.cryptoSavoModel?.value = savoModel2;
    }
    update();
  }

  void changePayChannel(int index) {
    this.channel.value = this.channels[index];
    this.fiatSavoModel?.value?.setInputHint(getFiatHint());
    this.fiatSavoModel?.value?.setLimit(
        msxMoneyDecimal(channel.value.lowLimit),
        msxMoneyDecimal(channel.value.upLimit));
    requestFiatLimit(true,fiatController.text);
    checkLimit(fiatController.text);
    this.channels.refresh();
    this.fiatSavoModel?.refresh();

  }

  void refreshPayState(bool canNext) {
    payCanNext.value = canNext;
    update();
  }

  void getDatas(BuildContext context, String? cryptoCurrency,
      String? fiatAmount, String? fiatCurrency,String? channelName) async {
    try {
      var cryptos = await _repositry.currency('1');
      var fiats = await _repositry.currency('0');

      if (cryptos != null && cryptos.length > 0) {
        this.cryptos.value = cryptos;

        if (cryptoCurrency.isNotNullOrEmpty) {
          crypto.value = this
              .cryptos
              .firstWhere((cyrpto) => cyrpto.currency == cryptoCurrency);
        } else {
          crypto.value = cryptos[0];
        }
      }

      if (fiats != null && fiats.length > 0) {
        this.fiats.value = fiats;
        if (fiatCurrency.isNotNullOrEmpty) {
          var tempFiat = this
              .fiats
              .firstWhereOrNull((fiat) => fiat.currency == fiatCurrency);
          if (tempFiat != null) {
            this.fiat.value = tempFiat;
            fiatController.text = fiatAmount ?? '0';
            this.fiatAmount = fiatAmount;
          } else {
            this.fiat.value = fiats[0];
          }
        } else {
          this.fiat.value = fiats[0];
        }
      }
      for (int i = 0; i < this.fiats.length; i++) {
        MSXSavoCrypto model = this.fiats[i];
        model.colorCode = msxPaymentChannelColors[i % msxPaymentChannelColors.length];
      }
      var channels = await _repositry.channels(
          this.fiat.value.currency ?? '', this.crypto.value.currency ?? '');
      if (channels != null && channels.length > 0) {
        this.channels.value = channels;
        if(channelName.isNotNullOrEmpty){
          this.channel.value = this.channels.firstWhereOrNull((chancel) =>chancel.channel == channelName)??this.channels[0];
        }else {
          this.channel.value = this.channels[0];
        }
        ///判断限制
        checkLimit(fiatController.text);
      }

      ///通过汇率计算数币
      if (fiatAmount.isNotNullOrEmpty) {
        requestFiatLimit(true, fiatAmount ?? '0');
      }

      var savoModel = MSXSavoModel(
        '1',
        context.l10n().msx_pay_savo_you_will_pay,
        getFiatHint(),
        fiat.value.symbol,
        fiat.value.currency ?? "",
        fiat.value.colorCode,
        null,
        fiat.value.precision,
      );
      savoModel.lowLimit = msxMoneyDecimal(channel.value.lowLimit);
      savoModel.upLimit = msxMoneyDecimal(channel.value.upLimit);
      fiatSavoModel?.value = savoModel;
      var savoModel2 = MSXSavoModel(
        '2',
        context.l10n().msx_pay_savo_you_will_receive,
        '0',
        this.crypto.value.iconUrl,
        this.crypto.value.currency ?? '',
        null,
        null,
        this.crypto.value.precision,
      );
      cryptoSavoModel?.value = savoModel2;
      isLoading.value = false;
      update();
    } catch (e) {
      isLoading.value = false;
      update();
    }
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
                : this.crypto.value.currency ?? '')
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
    // 汇率、金额保持十进制精度，换算只在目标币种展示边界截断。
    var rate = getCryptoFiatRate();
    if (rate == null || rate <= Decimal.zero) {
      fiatAmount = null;
      cryptoAmount = null;
      payCanNext.value = false;
      if (isFiat) { cryptoController.clear(); } else { fiatController.clear(); }
      update();
      return;
    }
    if (isFiat) {
      text = _formatAmount(text, this.fiatSavoModel?.value?.precision ?? 4);
      fiatController.text = text;
      this.fiatAmount = text;
      final fiatValue = msxMoneyDecimal(text);
      if (fiatValue == null) return;
      String cryptoAmount = msxMoneyRatioFixed(fiatValue.toString(), rate.toString(),
          digits: this.crypto.value.precision ?? 2) ?? '0.0';
      cryptoSavoModel?.value?.value = cryptoAmount;
      cryptoController.text = cryptoAmount;
    } else {
      text = _formatAmount(text, this.cryptoSavoModel?.value?.precision ?? 4);
      cryptoController.text = text;
      this.cryptoAmount = text;
      final cryptoValue = msxMoneyDecimal(text);
      if (cryptoValue == null) return;
      String fiatAmount = (cryptoValue * rate)
              .toString()
              .toDecimalString(scale: this.fiat.value.precision ?? 2,mGroupingSeparator: '',mode:MSXRoundingMode.floor) ??
          '0.0';
      fiatSavoModel?.value?.value = fiatAmount;
      fiatController.text = fiatAmount;
    }
    update();
  }

  void getBindCardUrl(BuildContext context) async {
    MSXPayKycSumsubTool().isSumsubCert(context, (success, type, error) {
      if (success) {
        MSXLoading.show();
        _repositry
            .getBindCardUrl(
                this.channel.value.channelId ?? 0,
                handleWebViewUrl(
                    MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.msxPayBindCard)))
            .then((url) {
          MSXLoading.dismiss();
          if (url != null) {
            pushToWebView(url: '${url.url}&hidNav=false&backToFinish=true');
          }
        });
      }
    });
  }

  void setEdit(bool edit) {
    this.isEdit.value = edit;
    update();
  }

  RxBool loading = true.obs;
  void requestRate() async {
    await _repositry
        .quoteBuy(savoBankCard.value?.id, channel.value.channelId ?? 0,
            fiat.value.currency ?? '', fiatAmount, this.crypto.value.currency)
        .then((limit) {
      this.limit.value = limit;
      loading.value = false;
      update();
    });
  }

  void requestBankCardList(bool toRequestLimit) async {
    _repositry.bankCardList(channel.value.channelId).then((cards) {
      if (cards != null) {
        savoBankCards?.value = cards;
        sortBankCards();
        if (toRequestLimit && savoBankCard.value != null) {
          requestRate();
        } else if (savoBankCard.value == null) {
          loading.value = false;
        }
        update();
      }
    });
  }

  void delBankCard(int? cardId, int index) async {
    MSXLoading.show();
    _repositry.delBankCard(cardId).then((isSuccess) {
      MSXLoading.dismiss();
      if (isSuccess != null && isSuccess) {
        var tempSavoBankCard = savoBankCards?.removeAt(index);
        if (tempSavoBankCard?.id == this.savoBankCard.value?.id) {
          savoBankCard.value = null;
          sortBankCards();
        }
        update();
      }
    });
  }

  void sortBankCards() {
    savoBankCards?.sort((card1, card2) {
      if (card1.currency == fiat.value.currency &&
          card2.currency != fiat.value.currency) {
        return -1;
      } else {
        return 1;
      }
    });
    if (savoBankCard.value == null) {
      final usdCardIndex = savoBankCards!
          .indexWhere((card) => card.currency == fiat.value.currency);
      if (usdCardIndex != -1) {
        savoBankCard.value = savoBankCards?[usdCardIndex];
        isBindCard.value = true;
      } else {
        isBindCard.value = false;
      }
    }
  }

  void createSavoOrder(BuildContext context, String? fiatAmount, String? fiat,
      String? crypto, int? channelId, int? cardId, String? returnUrl,{BoolCallback? onSuccess}) {
    MSXLoading.show();
    _repositry
        .createSavoOrder(fiatAmount, fiat, crypto, channelId, cardId, returnUrl)
        .then((savoOrder) {
      MSXLoading.dismiss();
      if (savoOrder != null) {
        ///有代支付订单提示
        if (savoOrder.createStatus == 0) {
          showBasicDialog(
              context: context,
              title: context.l10n().msx_pay_savo_hint,
              content: context.l10n().msx_pay_savo_create_order_hint,
              positiveText: context.l10n().i_know);
          onSuccess?.call(false);
          return;
        }
        pushToWebView(
            url: '${savoOrder.paymentUrl}&hidNav=false&backToFinish=true');
        onSuccess?.call(true);
      } else {
        onSuccess?.call(false);
      }
    });
  }

  Decimal? getCryptoFiatRate() {
    return msxMoneyDecimal(channel.value.cryptoFiatRate);
  }

  void checkLimit(String value) {
    bool? canNext = false;
    if (value.isNotNullOrEmpty &&
        channel.value.lowLimit != null &&
        channel.value.upLimit != null) {
      final amount = msxMoneyDecimal(value);
      final lowLimit = msxMoneyDecimal(channel.value.lowLimit);
      final upLimit = msxMoneyDecimal(channel.value.upLimit);
      if (amount != null && lowLimit != null && upLimit != null &&
          amount >= lowLimit && amount <= upLimit) {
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

  void toSumsub(BuildContext context,{BoolCallback? onSuccess}) async {
    MSXPayKycSumsubTool().isSumsubCert(context, (success, type, error) {
      if (success) {
        createSavoOrder(
            context,
            fiatAmount,
            fiat.value.currency,
            crypto.value.currency,
            channel.value.channelId,
            savoBankCard.value?.id,
            handleWebViewUrl(
                MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.msxPayOrder)),onSuccess: onSuccess);
      }
    });
  }

  void hanlderDeposit(BuildContext context) {
    MSXPayKycSumsubTool().isSumsubCert(context, (success, type, error) {
      if (success) {
        if (channel.value.channelCode?.toUpperCase() == ALCHEMY ||
            channel.value.channelCode?.toUpperCase() == CV ||
            channel.value.channelCode?.toUpperCase() == ALCHEMY_INDIA) {
          _handleKrwOrder(context);
        } else {
          context.push(MSXPayRouterManifest.MSXPayDepositConfirmOrder);
        }
      }
    });
  }

  /**
   * 处理韩国订单
   */
  void _handleKrwOrder(BuildContext context) {
    isBindingEmail(context).then((value) {
      if (value ?? false) {
        ///韩国/越南入金预下单
        _msxPayKrwRepository
            .preCheck(channel.value.channelCode ?? '')
            .then((value) {
          if (value?.toUpperCase() == 'OK') {
            if (channel.value.channelCode?.toUpperCase() == CV ||
                channel.value.channelCode?.toUpperCase() == ALCHEMY_INDIA) {
              ///越南入金
              final krwPaymentModel = MSXKrwPaymentModel(channel.value.channelCode,
                  fiat.value.currency, crypto.value.currency, fiatAmount,channelInfo: json.encode(channel.value.toJson()));
              context.push(
                "${MSXPayRouterManifest.MSXPayDepositConfirmOrder}?channelCode=${channel.value.channelCode}",
                extra: krwPaymentModel,
              );
            } else {
              ///韩国入金
              final krwPaymentModel = MSXKrwPaymentModel(channel.value.channelCode,
                  fiat.value.currency, crypto.value.currency, fiatAmount);
              context.push("${MSXPayRouterManifest.MSXPayDepositConfirmOrder}?channelCode=${channel.value.channelCode}",
                  extra: krwPaymentModel);
            }
          } else if (value?.toUpperCase() == 'FIAT_KYC_1004') {
            showBasicDialog(
              iconWidget: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxPayDialogWaring),
                width: 44,
                height: 44,
              ),
              title: context.l10n().msx_pay_country_city_not_supported,
              content: context.l10n().msx_pay_country_city_not_supported_usage,
              positiveText: context.l10n().jc_i_know,
              context: context,
            );
          } else if (value?.toUpperCase() == 'FIAT_ORDER_1000') {
            showBasicDialog(
              title: context.l10n().msx_pay_savo_hint,
              content: context.l10n().msx_pay_savo_create_order_hint,
              positiveText: context.l10n().jc_i_know,
              context: context,
            );
          } else {
            final context = Global.navigatorKey.currentContext;
            if(context != null && context.mounted){
              var valueL10 = MSXLocalizationUtils.getString(context, value ?? '');
              XCMToast.message(valueL10);
            }
          }
        });
      }
    });
  }

  /**
   * 是否绑定邮箱
   */
  Future<bool?> isBindingEmail(BuildContext context) async {
    if (_isEmailBind == null || _isEmailBind == false) {
      MSXLoading.show();
      bool isEmailBind =
          await MSXPayUserBindEmailTool().isBindEmailCert(context,tipContent: context.l10n().msx_pay_krw_email_hint);
      MSXLoading.dismiss();
      _isEmailBind = isEmailBind;
      if (isEmailBind == false) {
        return _isEmailBind;
      }
    }
    return _isEmailBind;
  }

  bool canConfrimOrder() {
    return (isBindCard.value && limit.value != null);
  }

  /**
   * 5秒刷新订单状态
   */
  void startTimer() {
    const period = Duration(seconds: 1);
    _carouselTimer = Timer.periodic(period, (timer) {
      var downTime = countdownTime.value;
      countdownTime.value = (downTime - 1);
      if (countdownTime.value == 0) {
        if (savoBankCard.value != null) {
          requestRate();
        }
        countdownTime.value = 30;
      }
      update();
    });
  }

  void canceTimer() {
    if (_carouselTimer != null) {
      _carouselTimer?.cancel();
      _carouselTimer = null;
    }
  }

  ///清除订单数据
  void clearOrderDetails() {
    savoBankCard.value = null;
    savoBankCards?.clear();
    limit.value = null;
    countdownTime.value = 30;
  }

  String getFiatValueFromRate(String rate) {
    return msxMoneyRatioFixed('1', rate, digits: 4) ?? '--';
  }
}
