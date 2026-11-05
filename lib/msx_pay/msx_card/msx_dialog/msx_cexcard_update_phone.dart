import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart' show MSXCardRepository;
import 'package:msx/msx_pay/msx_card/msx_widget/msx_cexcard_phone_widget.dart';

Future showUpdatePhone(
    BuildContext context, String? phone, String juCardId, String areaCode) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return AnimatedPadding(
          padding: MediaQuery.of(context).viewInsets,
          duration: const Duration(microseconds: 100),
          child: MSXUpdatePhone(
              title: context.l10n().msx_card_update_phone_num,
              phone: phone,
              areaCode: areaCode,
              msxCardId: juCardId),
        );
      });
}

class MSXUpdatePhone extends StatefulWidget {
  dynamic selectModel;
  String areaCode;
  String msxCardId;
  String? phone;
  String title;

  MSXUpdatePhone(
      {super.key,
      required this.title,
      required this.msxCardId,
      required this.phone,
      required this.areaCode});

  @override
  State<StatefulWidget> createState() {
    return MSX_UpdatePhoneState();
  }
}

class MSX_UpdatePhoneState extends State<MSXUpdatePhone> {
  List<dynamic>? searchFiats;
  bool canUpdate = false;

  ///手机号区号
  String? _phoneCountryCode;

  ///发送验证码按钮
  String? _newSendPhoneCodeButton;

  ///新手机Controller
  var _newPhoneController = TextEditingController();
  var _newVerifyCodeController = TextEditingController();

  ///新手机号
  String? _newPhoneNum;

  ///新手机验证码
  String? _newValidateCode;

  ///倒计时器
  Timer? _newTimer;

  ///倒计时
  int _newCountdown = 60;

  ///旧手机Controller
  var _oldVerifyCodeController = TextEditingController();

  ///旧手机验证码
  String? _oldValidateCode;

  ///旧手机号吗
  String _oldPhoneNum = '';

  ///倒计时器
  Timer? _oldTimer;

  ///倒计时
  int _oldCountdown = 60;
  String? _oldSendPhoneCodeButton;

  @override
  void initState() {
    super.initState();
    _phoneCountryCode = widget.areaCode;
    MSXCardRepository().requestMSXCardEncryptPhone(widget.msxCardId).then((value) {
      setState(() {
        _oldPhoneNum = value?.encryptPhone ?? '';
      });
    });
  }

  @override
  void dispose() {
    super.dispose();
    _cancelTimer_old();
    _cancelTimer_new();
  }

  ///新旧验证嘎
  void sendPhoneCode(bool isNew) {
    if (isNew) {
      var matchPhoneNum = MSXJCRegexp.phone.regexp.hasMatch(_newPhoneNum ?? '');
      if (!matchPhoneNum) {
        XCMToast.error(MSXJCRegexp.phone.regexpWarning(context));
        return;
      }
      _sendPhoneCode(_newPhoneNum ?? '', _phoneCountryCode ?? '', () {
        _startTimer_new();
      });
    } else {
      _sendPhoneCode(widget.phone ?? '', widget.areaCode, () {
        _startTimer_old();
      });
    }
  }

  ///发送验证码
  Future<void> _sendPhoneCode(String phone, String areaCode, Function callBack) async {
    final challenge = await MSXGt4Utils().verifyChallenge();
    if (!mounted || challenge == null) return;
    MSXLoading.show();
    MSXSecurityCenterRepository()
        .doSendCode(
            data: MSXSendCodeDTO(
                puzzleValidateString: challenge.certificate,
                codeType: MSX_CARD_SEND_PHONE_CODE,
                receiveAddress: phone,
                countryCode: areaCode))
        .then((data) {
      MSXLoading.dismiss();
      if (!mounted) return;
      XCMToast.success(context.l10n().tfa_sms_code_send);
      callBack();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  /// 开始倒计时
  void _startTimer_old() {
    _cancelTimer_old();
    const period = Duration(seconds: 1);
    _oldTimer = Timer.periodic(period, (timer) {
      setState(() {
        _oldCountdown--;
        _oldSendPhoneCodeButton = '${_oldCountdown.toString()}s';
      });
      if (_oldCountdown <= 0) {
        _oldSendPhoneCodeButton = context.l10n().msx_card_resend_code;
        _cancelTimer_old();
      }
    });
  }

  /// 结束倒计时
  void _cancelTimer_old() {
    _oldCountdown = 60;
    if (_oldTimer != null) {
      _oldTimer?.cancel();
      _oldTimer = null;
    }
  }

  /// 开始倒计时
  void _startTimer_new() {
    _cancelTimer_new();
    const period = Duration(seconds: 1);
    _newTimer = Timer.periodic(period, (timer) {
      setState(() {
        _newCountdown--;
        _newSendPhoneCodeButton = '${_newCountdown.toString()}s';
      });
      if (_newCountdown <= 0) {
        _newSendPhoneCodeButton = context.l10n().msx_card_resend_code;
        _cancelTimer_new();
      }
    });
  }

  /// 结束倒计时
  void _cancelTimer_new() {
    _newCountdown = 60;
    if (_newTimer != null) {
      _newTimer?.cancel();
      _newTimer = null;
    }
  }

  void checkCanChangePhoneNum() {
    bool tempCanUpdate = false;
    //发送过验证码
    if (_oldSendPhoneCodeButton != null && _newSendPhoneCodeButton != null) {
      String _oldVerifyCode = _oldVerifyCodeController.text;
      String _newPhoneNum = _newPhoneController.text;
      String _newVerfyCode = _newVerifyCodeController.text;
      if (_oldVerifyCode.isNotNullOrEmpty &&
          _newPhoneNum.isNotNullOrEmpty &&
          _newVerfyCode.isNotNullOrEmpty) {
        tempCanUpdate = true;
      } else {
        tempCanUpdate = false;
      }
    }
    if (canUpdate != tempCanUpdate) {
      setState(() {
        canUpdate = tempCanUpdate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: SizedBox(
          child: Padding(
            padding: const EdgeInsets.only(
                left: 16.0, right: 16.0, top: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  widget.title,
                  style: context.cvColors().textFirst.s18W600,
                ),
                const SizedBox(
                  height: 12,
                ),
                Text(
                  '${context.l10n().msx_card_old_phone_num} （$_oldPhoneNum）',
                  style: context.cvColors().textFirst.s14W400,
                ),
                const SizedBox(
                  height: 4,
                ),
                verifyCodeWidget(),
                const SizedBox(
                  height: 24,
                ),
                Text(
                  context.l10n().msx_card_new_phone_num,
                  style: context.cvColors().textFirst.s14W400,
                ),
                const SizedBox(
                  height: 4,
                ),
                msxCardPhoneWidget(
                    context,
                    _newSendPhoneCodeButton,
                    _phoneCountryCode,
                    _newPhoneController,
                    _newVerifyCodeController, (country) {
                  setState(() {
                    //区域号
                    _phoneCountryCode = country.code;
                  });
                }, (phoneNumber) {
                  //手机号
                  _newPhoneNum = phoneNumber;
                  checkCanChangePhoneNum();
                }, (verificationCode) {
                  //验证码
                  _newValidateCode = verificationCode;
                  checkCanChangePhoneNum();
                }, () {
                  //倒计时结束才可以点击
                  if (_newCountdown == 60) {
                    sendPhoneCode(true);
                  }
                }, true),
                const SizedBox(
                  height: 16,
                ),
                InkWell(
                  onTap: () {
                    if (canUpdate) {
                      updatePhone();
                    }
                  },
                  child: Container(
                    height: 48,
                    width: double.infinity,
                    decoration: BoxDecoration(
                        color: canUpdate
                            ? context.cvColors().main
                            : context.cvColors().bgDisable,
                        borderRadius: BorderRadius.circular(1000)),
                    child: Center(
                      child: Text(context.l10n().jc_sure,
                          style: canUpdate ? context.cvColors().white.s16W700 : context.cvColors().textDisable.s16W700),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  String maskPhoneNumber(String phoneNumber) {
    if (phoneNumber.length < 10) {
      return phoneNumber;
    }
    return phoneNumber.substring(0, 3) + '****' + phoneNumber.substring(7);
  }

  Widget verifyCodeWidget() {
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 8),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: context.cvColors().bgInput),
      child: Row(
        children: [
          Expanded(
            child: TextField(
                controller: _oldVerifyCodeController,
                onChanged: (text) {
                  _oldValidateCode = text;
                  checkCanChangePhoneNum();
                },
                style: context.cvColors().textFirst.s14W500,
                decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: context.l10n().please_input_verification_code,
                    hintStyle: context.cvColors().textThird.s14W500)),
          ),
          InkWell(
            onTap: () {
              if (_oldPhoneNum.isNullOrEmpty) {
                XCMToast.warning(context.l10n().toast_input_phone);
                return null;
              } else {
                sendPhoneCode(false);
              }
            },
            child: Text(
              _oldSendPhoneCodeButton ?? context.l10n().send_code,
              style: context.cvColors().main.s14W500,
            ),
          )
        ],
      ),
    );
  }

  void updatePhone() {
    MSXLoading.show();
    MSXCardRepository()
        .requestUpdatePhone(
      widget.msxCardId,
      widget.phone ?? '',
      _oldValidateCode ?? '',
      _newPhoneNum ?? '',
      _phoneCountryCode ?? '',
      _newValidateCode ?? '',
    )
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().reset_success);
      Navigator.pop(context);
    }).onError((error, stackTree) {
      MSXLoading.dismiss();
    });
  }
}
