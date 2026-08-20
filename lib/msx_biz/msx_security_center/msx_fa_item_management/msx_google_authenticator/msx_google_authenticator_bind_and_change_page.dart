import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';

import '../../../../main.dart';

/// 谷歌认证器绑定和修改
class MSXGoogleAuthenticatorBindAndChangePage extends StatefulWidget {

  final String faResultId;
  final bool isBind;


  MSXGoogleAuthenticatorBindAndChangePage({required this.faResultId,required this.isBind});

  @override
  State<MSXGoogleAuthenticatorBindAndChangePage> createState() =>
      MSX_GoogleAuthenticatorBindAndChangePageState();
}

class MSX_GoogleAuthenticatorBindAndChangePageState
    extends State<MSXGoogleAuthenticatorBindAndChangePage> {
  /// 2FA 验证结果 ID
  final _repository = MSXSecurityCenterRepository();

  final faBizType = MSXUserInfoManager().isSubAccount()
      ? MSXFaBizType.bindSubAccountGa
      : MSXFaBizType.bindGa;

  /// 输入谷歌的验证码
  String? _inputGoogleCode;

  String? _secretKey;

  final _myVerificationCode = GlobalKey<MSXPinputExampleState>();

  @override
  void initState() {
    super.initState();
    _getGoogleSecret();
  }

  // 添加生成谷歌验证器URI的方法
  String _generateGoogleAuthenticatorUri() {
    if (_secretKey == null || _secretKey!.isEmpty) {
      return '';
    }
    
    // 获取用户信息
    final userInfo = MSXUserInfoManager().getUserInfo();
    final accountName = userInfo?.userName ?? userInfo?.email ?? 'MSXUser';
    final issuer =  Global.channelConfigModel?.appName ?? ""; // 您的应用名称
    // 构建符合谷歌验证器标准的URI
    final uri = 'otpauth://totp/$issuer:$accountName?secret=$_secretKey&issuer=$issuer';
    
    return uri;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().tfa_bindGoogle),
      body: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: context.cvColors().bgOrange,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    SvgPicture.asset(
                        MsximageAsset.assetSvgMsxSecurityGoogleAuthenticatorBindTipIcon,
                        width: 16,
                        height: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: AutoSizeText(
                          minFontSize: 8,
                          maxLines: 1,
                          context.l10n().tfa_bindGoogle_tip,
                          style: context.cvColors().textFirst.s12W400),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 24, bottom: 16),
                child: QrImageView(
                  padding: const EdgeInsets.all(4),
                  // 修改这里：使用正确的URI格式
                  data: _generateGoogleAuthenticatorUri(),
                  size: 128,
                  backgroundColor: Colors.white,
                ),
              ),
              // 二维码
              Text(context.l10n().tfa_bindGoogle_tip2,
                  style: context.cvColors().textFirst.s12W400,
                  textAlign: TextAlign.center),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                    padding: const EdgeInsets.only(top: 44, bottom: 4),
                    child: Text('key', style: context.cvColors().textFirst.s12W400)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                height: 48,
                decoration: BoxDecoration(
                  color: context.cvColors().bgInput,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Text(_secretKey??'',style: context.cvColors().textFirst.s14W500),
                    Spacer(),
                    InkWell(
                      onTap: (){
                        final text = _secretKey;
                        if (text != null) {
                          Clipboard.setData(ClipboardData(text: text));
                          XCMToast.success(context.l10n().copy_success);
                        }
                      },
                      child: Row(
                        children: [
                          SizedBox(width: 8),
                          SvgPicture.asset(MsximageAsset.assetSvgMsxSecurityGoogleAuthenticatorBindCopyIcon),
                          SizedBox(width: 4),
                          Text(context.l10n().jc_copy,style: context.cvColors().main.s14W400)
                        ],
                      ),
                    )
                  ],
                ),
              ),

              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                    padding: const EdgeInsets.only(top: 20, bottom: 4),
                    child:
                    Text(context.l10n().google_code_new, style: context.cvColors().textFirst.s12W400)),
              ),

              _buildCodeTextField(),
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: _onPaste,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8,bottom: 20),
                    child: Text(context.l10n().paste,
                        style: context.font13().copyWith(
                            color: context.cvColors().main)),
                  ),
                ),
              ),

              MSXCommonButton(
                context.l10n().copytrade_next_step,
                height: 48,
                enable: _inputGoogleCode?.length == 6 && _secretKey?.isNotEmpty == true,
                enableTextColor: context.cvColors().textInverseMain,
                disableTextColor: context.cvColors().textDisable,
                enableBackgroundColor: context.cvColors().bgInversePrimary,
                disableBackgroundColor: context.cvColors().bgDisable,
                onTap: (){
                  _bindGa();
                },
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCodeTextField() {
    return FractionallySizedBox(
      widthFactor: 1,
      child: MSXPinputExample(key: _myVerificationCode, onCompleted: inputCompleted),
    );
  }


  void inputCompleted(value) {
    setState(() {
      _inputGoogleCode = value;
    });
  }

  /// 粘贴
  void _onPaste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text != null && MSXJCRegexp.code.regexp.hasMatch(text)) {
      ///设置验证码数据
      setState(() {
        _myVerificationCode.currentState?.pasteFromButton(text);
      });
    }
  }

  /// 获取/更新密钥
  void _getGoogleSecret() {
    MSXLoading.show();
    MSXSecurityCenterRepository().getGoogleSecret().then((value) {
      MSXLoading.dismiss();
      setState(() {
        _secretKey = value;
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 绑定谷歌
  void _bindGa() {
    final googleCode = _inputGoogleCode;
    if (_secretKey != null && googleCode != null) {
      MSXLoading.show();
      final request = faBizType == MSXFaBizType.bindGa
          ? _repository.bindGoogleAuth(
              faResultId: widget.faResultId,
              googleSecret: _secretKey!,
              googleCode: googleCode)
          : _repository.subAccountBindGoogle(
              faResultId:  widget.faResultId,
              googleSecret: _secretKey!,
              googleCode: googleCode);
      request.then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().tfa_bindGoogle_ok);
        MSXUserInfoManager().getUserInfoFromApi();
        context.popUntil(MSXSecurityCenterRouters.faItemManagement);
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    } else {
      MSXLoading.dismiss();
    }
  }
}
