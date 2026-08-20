import 'dart:async';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_pinput_pwd_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';

class MSXPaySettingPayPwdPage extends StatefulWidget {
  final String faResultId;
  const MSXPaySettingPayPwdPage({Key? key, required this.faResultId})
      : super(key: key);
  @override
  State<MSXPaySettingPayPwdPage> createState() => MSX_JuPaySettingPayPwdPageState();
}

class MSX_JuPaySettingPayPwdPageState extends State<MSXPaySettingPayPwdPage>
    with TickerProviderStateMixin {
  // final _securityCenterRepository = MSXSecurityCenterRepository();
  // final _loginRepository = MSXLoginRepository();
  Completer<AnimationStatus>? tabAnimateToCompleter;

  /// 验证码输入框相关数据
  String? _code;
  final _myVerificationCode = GlobalKey<MSXPinputExampleState>();
  TextEditingController? pinController;
  String _inputText='';
  @override
  void initState() {
    _inputText='';
    pinController = TextEditingController();
    super.initState();
  }

  @override
  void dispose() {
    pinController?.dispose();
    super.dispose();
  }

  void inputCompleted(value) {
    _code = value;
    if (_code?.length == 6) {
      context.push(
          '${MSXPayRouterManifest.MSXPayConfirmPayPwdPage}?pin=$_code&faResultId=${widget.faResultId}');
    }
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
                  context.l10n().jupay_setting_pay_password,
                  style: context.font28(),
                ),
                const SizedBox(height: 10),
                Text(context.l10n().jupay_setting_pay_password_rule,
                    style: context.font13().copyWith(
                        color: context.cvColors().textSecond)),
                const SizedBox(height: 24),
                _buildCodeTextField(context),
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
        onCompleted: inputCompleted,
        obscureText: true,
      ),
    );
  }
}
