import 'dart:async';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/src/date_picker_constants.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_pay/msx_card/msx_dialog/msx_cexcard_document_type.dart';
import 'package:msx/msx_pay/msx_card/msx_dialog/msx_cexcard_country_selector.dart';
import 'package:msx/msx_pay/msx_card/msx_widget/msx_cexcard_date_picker.dart';

import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_decorate/msx_apply_jucard_ext.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_apply_request.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';
import 'package:msx/msx_pay/msx_card/msx_utils/msx_cexcard_prefs.dart';

class MSXApplyJuCardController extends GetxController {
  ///申请状态
  Rx<MSXAuthCardType?> cardType = Rx<MSXAuthCardType?>(null);

  ///国籍
  Rx<String?> nation = Rx<String?>(null);
  ///所属国家
  Rx<String?> liveCountry = Rx<String?>(null);

  ///生日
  Rx<String?> birthDate = Rx<String?>(null);

  ///证件类型
  Rx<String?> certificateType = Rx<String?>(null);

  ///widget是否可修改
  RxBool widgetEnable = true.obs;

  ///控件扩展类
  Rx<MSXApplyJucardExt?> applyJucardExt = Rx<MSXApplyJucardExt?>(null);

  ///申请卡片请求request
  Rx<MSXCardApplyReeqeust> applyJucardRequest =
      Rx<MSXCardApplyReeqeust>(MSXCardApplyReeqeust());

  ///手机号区号
  Rx<String?> phoneCountryCode = Rx<String?>(null);

  ///发送验证码按钮
  Rx<String?> sendPhoneCodeButton = Rx<String?>(null);

  ///倒计时器
  Rx<Timer?> timer = Rx<Timer?>(null);

  ///倒计时
  RxInt countdown = 60.obs;

  ///可以申请
  RxBool canApply = false.obs;

  ///前置图片
  Rx<String?> documentFront = Rx<String?>(null);

  ///后置图片
  Rx<String?> documentBack = Rx<String?>(null);

  /// 图片上传相关
  Rx<MSXImagePickerUtil> imagePickerUtil = Rx<MSXImagePickerUtil>(MSXImagePickerUtil());

  @override
  void onInit() {
    applyJucardExt.value = MSXApplyJucardExt();
    applyJucardRequest.value = MSXCardApplyReeqeust();
    ///实体卡
    applyJucardRequest.value.cardType = 'Physical';

    ///默认选中身份证
    applyJucardRequest.value.idType = JUCARD_TYPE_NATIONALID;
    certificateType.value = JUCARD_TYPE_NATIONALID;
  }

  ///读取申请数据
  void setApplyJuCardStatus(String status) {
    if (status == JUCARD_STATUS_INIT||status == JUCARD_STATUS_APPROVED) {
      widgetEnable.value = false;
    }
  }

  ///请求jucard详情
  void requestJuCardDetail(String status, String applicationId) {
    MSXLoading.show();
    setApplyJuCardStatus(status);
    MSXCardRepository().requestJucardTable(applicationId).then((value) {
      MSXLoading.dismiss();
      readCache(value);
      _setCountryName(value?.countryAlpha3 ?? '',value?.liveCountryAlpha3??'');
      update();
    }).onError((error, stackTree) {
      MSXLoading.dismiss();
      update();
    });
  }

  ///如果账户KYC认证就是读取KYC信息
  void getKeyInfo() {

    final value = MSXCardPrefs.getApplyInfo();
    if (value != null) {
      readCache(value);
    }
  }


  ///读取jucard本地缓存
  void readCache(MSXCardApplyReeqeust? value) {
    applyJucardRequest.value = value ?? MSXCardApplyReeqeust();
    nation.value = value?.countryName ?? '';
    liveCountry.value=value?.liveCountryName??'';
    applyJucardExt.value?.cityCler.text = value?.city ?? '';
    applyJucardExt.value?.streetAddressCler.text = value?.line1 ?? '';
    applyJucardExt.value?.addressCler.text = value?.line2 ?? '';
    applyJucardExt.value?.firstNickCler.text = value?.firstNameCn ?? '';
    applyJucardExt.value?.lastNickCler.text = value?.lastNameCn ?? '';
    applyJucardExt.value?.enNameClerFirst.text = value?.firstName ?? '';
    applyJucardExt.value?.enNameClerLast.text = value?.lastName ?? '';
    birthDate.value = value?.birthDate;
    phoneCountryCode.value = value?.areaCode ?? '';
    applyJucardExt.value?.phoneCler.text = value?.phone ?? '';
    applyJucardExt.value?.IdNumberCler.text = value?.idNumber ?? '';
    certificateType.value = value?.idType ?? '';
    documentFront.value = value?.documentFront;
    documentBack.value = value?.documentBack;
    update();
  }

  void _setCountryName(String shortName,String liveCountryCode) async {
    var countryInfoModel =
        await MSXCountryCacheManager().getCountryInfo(behavior: MSXUserBehavior.all);
    var country = countryInfoModel?.countryList
        ?.firstWhere((e) => e.shortNameAlph3 == shortName);
    nation.value = country?.name ?? shortName;
    var liveCountryTemp = countryInfoModel?.countryList
        ?.firstWhere((e) => e.shortNameAlph3 == liveCountryCode);
    liveCountry.value=liveCountryTemp?.name??liveCountryCode;
    update();
  }

  /// 开始倒计时
  void _startTimer(BuildContext context) {
    cancelTimer();
    const period = Duration(seconds: 1);
    timer.value = Timer.periodic(period, (timer) {
      countdown.value--;
      sendPhoneCodeButton.value = '${countdown.toString()}s';
      update();
      if (countdown <= 0) {
        sendPhoneCodeButton.value = context.l10n().jucard_resend_code;
        cancelTimer();
      }
    });
  }

  /// 结束倒计时
  void cancelTimer() {
    countdown.value = 60;
    if (timer.value != null) {
      timer.value?.cancel();
      timer.value = null;
    }
  }



  /**
   * 国籍选择
   * 居住国家 1
   * 所属国籍 2
   */
  void onChangeCountry(BuildContext context,int type) {
    showJucardCountrySelector(
      context,
      behavior: type==1 ? MSXUserBehavior.juCard : MSXUserBehavior.all,
      isOnlyLocation: true,
    ).then((value) {
      if (value == null) return;
      if(type==1){
        applyJucardRequest.value.liveCountryAlpha3 = value.shortNameAlph3 ?? '';
        applyJucardRequest.value.liveCountryName=value.name;
        liveCountry.value=value.name??'';
      }else{
        applyJucardRequest.value.countryAlpha3 = value.shortNameAlph3 ?? '';
        applyJucardRequest.value.countryName = value.name ?? '';
        nation.value = value.name ?? '';
      }
      update();
    });
  }

  ///日期选择 - 使用 JuCard 定制样式
  void onChangeDatePicker(BuildContext context) {
    showJuCardDatePickerWithCustomButtons(
      context,
      dateFormat: 'yyyy,MM,dd',
      minDateTime: DateTime.parse(DATE_PICKER_MIN_DATETIME),
      maxDateTime: DateTime.now(),
      initialDateTime: birthDate.value != null
          ? DateTime.tryParse(birthDate.value!)
          : null,
      onConfirmBlock: (date, indexes) {
        birthDate.value = DateFormat('yyyy-MM-dd').format(date);
        applyJucardRequest.value.birthDate = birthDate.value;
        checkCanApply();
        update();
      },
      onResetBlock: () {
        // Reset 按钮点击时清空已选日期
        birthDate.value = null;
        applyJucardRequest.value.birthDate = null;
        checkCanApply();
        update();
      },
    );
  }

  /// 切换证件类型
  void onChangeCardType(BuildContext context) {
    var cardTypes = [MSXAuthCardType.idCard, MSXAuthCardType.passport];


    showJucardDocumentTypeDialog(
      context,
      actions: cardTypes.map((e) => e.title(context)).toList(),
      title: context.l10n().primary_card_name,
      defaultSelect: certificateType.value == JUCARD_TYPE_NATIONALID ? 0 : 1,
      itemClicked: (value) {
        cardType.value = cardTypes[value];
        if (cardType.value == MSXAuthCardType.idCard) {
          applyJucardRequest.value.idType = JUCARD_TYPE_NATIONALID;
        } else if (cardType.value == MSXAuthCardType.passport) {
          applyJucardRequest.value.idType = JUCARD_TYPE_PASSPORT;
          applyJucardRequest.value.documentBack='';
          documentBack.value='';
        }
        checkCanApply();
        certificateType.value = applyJucardRequest.value.idType;
        update();
      }
    );


    // showActionChooseBottomSheet2(
    //   context,
    //   actions: cardTypes.map((e) => e.title(context)).toList(),
    //   itemClicked: (value) {
    //     cardType.value = cardTypes[value];
    //     if (cardType.value == MSXAuthCardType.idCard) {
    //       applyJucardRequest.value.idType = JUCARD_TYPE_NATIONALID;
    //     } else if (cardType.value == MSXAuthCardType.passport) {
    //       applyJucardRequest.value.idType = JUCARD_TYPE_PASSPORT;
    //       applyJucardRequest.value.documentBack='';
    //       documentBack.value='';
    //     }
    //     checkCanApply();
    //     certificateType.value = applyJucardRequest.value.idType;
    //     update();
    //   },
    // );
  }

  ///发送验证码
  Future<void> sendPhoneCode(BuildContext context) async {
    var matchPhoneNum =
        MSXJCRegexp.phone.regexp.hasMatch(applyJucardRequest.value.phone ?? '');
    if (!matchPhoneNum) {
      XCMToast.error(MSXJCRegexp.phone.regexpWarning(context));
      return;
    }
    final challenge = await MSXGt4Utils().verifyChallenge();
    if (challenge == null || !context.mounted) return;
    MSXLoading.show();
    MSXSecurityCenterRepository()
        .doSendCode(
            data: MSXSendCodeDTO(
                puzzleValidateString: challenge.certificate,
                codeType: JUCARD_SEND_PHONE_CODE,
                receiveAddress: applyJucardRequest.value.phone ?? '',
                countryCode: applyJucardRequest.value.areaCode ?? ''))
        .then((data) {
      MSXLoading.dismiss();
      if (!context.mounted) return;
      XCMToast.success(context.l10n().tfa_sms_code_send);
      _startTimer(context);
      Future.delayed(const Duration(milliseconds: 1500), () {
        checkCanApply();
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  ///校验是否可以提交申请
  void checkCanApply() {
    var canRequestNotwork = applyJucardRequest.value.canRequestNotwork();
    //sendPhoneCodeButton==null 说明没有发送验证码
    if (canRequestNotwork && sendPhoneCodeButton.value == null) return;
    if (canRequestNotwork &&
        sendPhoneCodeButton.value != null) {
      canApply.value = canRequestNotwork;
      update();
    }
  }

  ///申请jucard
  void applyJuCard(BuildContext context) async{
    MSXLoading.show();
     bool isStartCard= await MSXCardRepository().requestStartJuCard(context);
     if(isStartCard) {
       MSXCardRepository().requestJuCard(applyJucardRequest.value).then((value) {
         MSXLoading.dismiss();
         MSXCardPrefs.clearApplyInfo();
         MSXCardRouters.startJuCardApplyComplete(context);
       }).onError((error, stackTree) {
         MSXLoading.dismiss();
       });
     }else{
       showDialog(context);
     }
  }

  void showDialog(BuildContext context){
    showBasicDialog(
        context: context,
        title: context.l10n().jc_notes,
        content: context.l10n().jucard_start_jucard_limit_hint,
        positiveText: context.l10n().i_know,
        negativeText: context.l10n().copytrade_to_transfers,
        negativeOnPressed: () {
          String path = MSXRouterManifest.transferMain(
              MSXTransferAccountTag.Spot.value,
              MSXTransferAccountTag.JuPay.value,
              "usdt",
              "");
          context.push(path);
        });
  }
}
