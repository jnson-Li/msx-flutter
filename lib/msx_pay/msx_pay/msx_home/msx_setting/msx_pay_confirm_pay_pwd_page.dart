import 'dart:async';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_pinput_pwd_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';

class MSXPayConfirmPayPwdPage extends StatefulWidget {
  final String pin;
  final String faResultId;
  // final bool
  const MSXPayConfirmPayPwdPage(
      {Key? key, required this.pin, required this.faResultId})
      : super(key: key);

  @override
  State<MSXPayConfirmPayPwdPage> createState() => MSX_JuPayConfirmPayPwdPageState();
}

class MSX_JuPayConfirmPayPwdPageState extends State<MSXPayConfirmPayPwdPage>
    with TickerProviderStateMixin {
  // final _securityCenterRepository = MSXSecurityCenterRepository();
  // final _loginRepository = MSXLoginRepository();

  Completer<AnimationStatus>? tabAnimateToCompleter;
  TextEditingController? pinController;

  /// 验证码输入框相关数据
  String? _code;
  final _myVerificationCode = GlobalKey<MSXPinputExampleState>();
  Color? pwdInputBorderColor;
  final payHomeController = Get.find<MSXPayHomeController>();
  String _inputText='';

  @override
  void initState() {
    pinController = TextEditingController();
    _inputText='';
    super.initState();
  }

  @override
  void dispose() {
    pinController?.dispose();
    super.dispose();
  }

  void inputCompleted(value) {
    setState(() {
      // MSXLoading.show();
      _code = value;
      _handlePinResult();
    });
  }

  void inputChanged(value) {
    setState(() {
      // MSXLoading.show();
      _code = value;
      if ((_code != null && _code!.length < 6)) {
        setState(() {
          pwdInputBorderColor = context.cvColors().textFirst;
        });
      }
    });
  }

  /// 处理支付密码
  void _handlePinResult() {
    //第一次设置支付密码
    if (_code?.length == 6) {
      //第一次输入密码
      var isEqual = _code == widget.pin;
      if (isEqual) {
        _settingPayPwd();
      } else {
        setState(() {
          pwdInputBorderColor = context.cvColors().red;
        });
      }
    }
  }

  bool isShowError() {
    return pwdInputBorderColor == context.cvColors().red;
  }

  void _settingPayPwd() {
    MSXLoading.show();
    MSXPayRepository()
        .requestSettingPayPassword(_code ?? '', widget.faResultId)
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().jupay_setting_pay_password);
      payHomeController.setPaymentPwdDone();
      Navigator.pop(context);
      Navigator.pop(context);
    }).onError((error, stackTree) {
      MSXLoading.dismiss();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: const MSXJCAppBar(
          title: '',
        ),
        body: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() {});
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().jupay_confirm_pay_password,
                  style: context.font28(),
                ),
                const SizedBox(height: 10),
                Text(context.l10n().jupay_setting_pay_password_rule,
                    style: context.font13().copyWith(
                        color: context.cvColors().textSecond)),
                const SizedBox(height: 24),
                _buildCodeTextField(context),
                Visibility(
                    visible: isShowError(),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Text(
                        context.l10n().jupay_password_inconsistency,
                        style: context.cvColors().red.s12W400,
                      ),
                    )),
                Spacer(),
                MSXPayCustomNumericKeyword(pinController,keyboardType: JYPAY_KEYBOARD_PASSWORD,),
              ],
            ),
          ),
        ));
  }
  Decoration getDecoration() {
    return BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(5),
        boxShadow: [
          BoxShadow(
            color: context.cvColors().blackWhiteA8,
            blurRadius: 2, //阴影模糊程度
            spreadRadius: 2, //阴影扩散程度
          )
        ]);
  }

  Widget _buildCodeTextField(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: 1,
      child: MSXPinputPwdWidget(
          pinController,
          key: _myVerificationCode,
          borderColor: pwdInputBorderColor,
          onCompleted: inputCompleted,
          onChanage: inputChanged,
          obscureText: true),
    );
  }
}
