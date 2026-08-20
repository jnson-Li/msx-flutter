import 'dart:io';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_2fa/msx_security_authentication_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_open_tip_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXWelcomeJoinPage extends StatefulWidget {
  const MSXWelcomeJoinPage(
      {super.key, this.accessToken, this.clientIpCountryCode, this.setPwdId});

  final String? accessToken;
  final String? clientIpCountryCode;
  final String? setPwdId;

  @override
  State<MSXWelcomeJoinPage> createState() => MSX_WelcomeJoinPageState();
}

class MSX_WelcomeJoinPageState extends State<MSXWelcomeJoinPage> {
  final _loginRepository = MSXLoginRepository();
  final _securityAuthenticationRepository = MSXSecurityAuthenticationRepository();
  final _hostRepository = MSXHostAppRepository();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(),
      body: SafeArea(
        child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 60),
                SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxLoginWelcomeJoin),
                  width: 80,
                  height: 80,
                ),
                const SizedBox(height: 24),
                Text(context.l10n().welcome_to_join_jucoin,
                    style: context.cvColors().textFirst.s26W700),
                const SizedBox(height: 12),
                Text(
                  context.l10n().create_password_tips,
                  style: context
                      .cvColors()
                      .textSecond
                      .s12W400
                      .copyWith(height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 60),
                MSXCommonButton(
                  context.l10n().create_login_password,
                  enableBackgroundColor: context.cvColors().bgInversePrimary,
                  onTap: () {
                    MSXSecurityCenterRouters.pushToCreatePasswordPage(context,
                        pushType: '1',
                        accessToken: widget.accessToken,
                        clientIpCountryCode: widget.clientIpCountryCode,
                        setPwdId: widget.setPwdId);
                  },
                ),
                const SizedBox(height: 24),
                MSXCommonButton(
                  context.l10n().not_created_time_being,
                  enableTextColor: context.cvColors().textFirst,
                  enableBackgroundColor: context.cvColors().bgSecond,
                  onTap: () {
                    _onTapSkip();
                  },
                ),
              ],
            )),
      ),
    );
  }

  void _onTapSkip() {
    eventBus.fire(MSXUserInfoUpdateEvent(accessToken: widget.accessToken));
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    _getFaEnableStatus(clientIpCountryCode: widget.clientIpCountryCode);
    _pop();
  }

  void _getFaEnableStatus({String? clientIpCountryCode}) {
    _securityAuthenticationRepository.getFaEnableStatus().then((value) {
      bool userPassKey = value
              ?.firstWhere(
                  (element) => element.type == MSXValidateItemType.passKey)
              .enable ??
          false;
      passkeysEnable().then((passkeysValue) {
        if (passkeysValue &&
            !userPassKey &&
            (MSXUserInfoManager().getUserInfo()?.isMasterAccount() ?? true) &&
            !(Platform.isAndroid &&
                clientIpCountryCode?.toUpperCase() == 'CN')) {
          //1.通行密钥服务可用；2.用户没有设置通行密钥；3.用户是主账户 4.除去用户使用安卓App 且 登录/注册 IP为中国大陆
          //则跳转到引导用户设置通行密钥的页面
          _pop();
          showPasskeysOpenTipWidget(context).then((value) {
            // 设置指纹图形引导页面
            // gestureOrLocalAuthSetPage();
          });
        } else {
          // 设置指纹图形引导页面
          gestureOrLocalAuthSetPage();
        }
      });
    }).onError((error, stackTrace) {
      _pop();
    });
  }

  //ios:设置面容或者指纹；
  //android：设置指纹或者设置图形密码
  void gestureOrLocalAuthSetPage() {


    final value = _loginRepository.getPromptForLocalAuth();
    if (!value) {
      _hostRepository.hostAppInfoApi.getLocalAuthType().then((value) {
        _pop();
        if (Platform.isIOS) {
          //1:指纹 2:面容
          MSXLoginRouters.startLocalAuthSetPage(context, authType: value);
        } else if (Platform.isAndroid) {
          //1.指纹，null:图形
          if (value != null) {
            MSXLoginRouters.startLocalAuthSetPage(context, authType: value);
          } else {
            //图形设置
            MSXSecurityCenterRouters.goGesturePasswordPage(context,
                type: MSXGesturePasswordType.open, isLoginForGuide: true);
          }
        }
      });
    } else {
      _pop();
    }
  }

  void _pop() {
    if (context.canPoPLocation(MSXLoginRouters.registerGuidePage)) {
      context.go(MSXRouterManifest.mainPage);
    } else {
      try {
        context.popUntil(MSXLoginRouters.registerPage);
        context.popUntil(MSXLoginRouters.loginPage);
        context.popHybrid();
      } catch (e) {
      }
    }
  }
}
