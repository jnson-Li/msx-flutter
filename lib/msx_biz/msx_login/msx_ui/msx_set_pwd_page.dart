import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';

///设置新密码页面
class MSXSetPwdPage extends StatefulWidget {
  const MSXSetPwdPage({super.key, this.faResultId});

  final String? faResultId;

  @override
  State<MSXSetPwdPage> createState() => MSX_SetPwdPageState();
}

class MSX_SetPwdPageState extends State<MSXSetPwdPage> {
  String? _pwdText;
  String? _pwdAgainText;

  final _loginRepository = MSXLoginRepository();

  final MSXSecurityCenterInputController _securityCenterInputController = MSXSecurityCenterInputController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().tfa_set_new_pwd,
      ),
      body: _getBody(),
    );
  }

  Widget _getBody() {
    return Column(
      children: [
        const SizedBox(
          height: 24,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MSXSecurityCenterInputWidget(
            title: context.l10n().safety_new_login_pwd,
            hintText: context.l10n().tfa_input_new_pwd,
            isNeedCheckPassword: true,
            inputType: MSXSecurityCenterInputType.password,
            onChanged: (value) {
              setState(() {
                _pwdText = value;
              });
              setErrorView();
            },
          ),
        ),
        const SizedBox(
          height: 40,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MSXSecurityCenterInputWidget(
            controller: _securityCenterInputController,
            title: context.l10n().tfa_confirm_new_pwd,
            hintText: context.l10n().tfa_input_new_pwd,
            inputType: MSXSecurityCenterInputType.password,
            isNeedCheckPassword: true,
            onChanged: (value) {
              setState(() {
                _pwdAgainText = value;
              });
              setErrorView();
            },
          ),
        ),
        const SizedBox(
          height: 48,
        ),
        Padding(
           padding: const EdgeInsets.symmetric(horizontal: 16),
           child:MSXCommonButton(
               context.l10n().jc_sure,
               enable: _canClick(),
               onTap: (){
                if (_canClick()) {
                  resetLoginPwd();
                }
            }
           )
        )
      ],
    );
  }

  void setErrorView(){
    if(_pwdAgainText == null || _pwdAgainText?.isNullOrEmpty == true){
      _securityCenterInputController.setErrorText(null);
      return;
    }
    if(_pwdText != _pwdAgainText){
      _securityCenterInputController.setErrorText(context.l10n().tfa_two_pwd_inconsistent);
    }else {
      _securityCenterInputController.setErrorText(null);
    }
  }
  void resetLoginPwd() {
    MSXLoading.show();
    _loginRepository
        .resetLoginPwd(faResultId: widget.faResultId, loginPwd: _pwdAgainText)
        .then((value) {
      MSXLoading.dismiss();
      if (value != null) {
        XCMToast.success(context.l10n().reset_ok);
        context.popHybrid();
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  bool _canClick() {
    return _pwdText?.isNotEmpty == true &&
        _pwdAgainText?.isNotEmpty == true &&
        _pwdText == _pwdAgainText;
  }
}
