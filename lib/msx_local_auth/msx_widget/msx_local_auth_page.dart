import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';

class MSXLocalAuthPage extends StatelessWidget {
  final bool isFaceId;
  final VoidCallback? onAuthTap;
  final VoidCallback? onPasswordLoginTap;
  const MSXLocalAuthPage({
    super.key,
    required this.isFaceId,
    this.onAuthTap,
    this.onPasswordLoginTap,
  });

  @override
  Widget build(BuildContext context) {
    // 面容ID/指纹解锁页面：主体居中展示通行密钥登录同款图标与解锁提示，底部展示“使用密码登录”入口
    return Material(
      color: context.cvColors().bgFirst,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const Spacer(flex: 3),
              _buildAuthBtn(context),
              const Spacer(flex: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: _buildLogin(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 解锁按钮区域：面容ID使用通行密钥登录页面的图标（63x63），文字间距 20，字号 16
  Widget _buildAuthBtn(BuildContext context) {
    return InkWell(
      key: const ValueKey('local-auth-verify-btn'),
      onTap: onAuthTap ??
          () {
            MSXLocalAuth().authenticate(context).then((success) {
              if (success) {
                MSXLocalAuth().entry?.remove();
              }
            });
          },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SvgPicture.asset(
              isFaceId
                  ? context.asset(MsximageAsset.assetSvgMsx2faImgFidoAuth)
                  : MsximageAsset.assetSvgMsxLoginFinger,
              width: 63,
              height: 63,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              isFaceId
                  ? context.l10n().click_verify_face_id
                  : context.l10n().click_verify_touch_id,
              style: context.h2(),
            ),
          ),
        ],
      ),
    );
  }

  // 底部切换密码登录入口：保留“使用密码登录”文案，样式对齐通行密钥登录页底部文案
  Widget _buildLogin(BuildContext context) {
    return InkWell(
      key: const ValueKey('local-auth-password-login-btn'),
      onTap: onPasswordLoginTap ??
          () {
            MSXLocalAuth().entry?.remove();
            MSXUserCenterRepository().logoutClearData();
            MSXUserInfoManager().clearUserInfo();
            MSXHomeRepository().setSetCountryPopTime(0);
            eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
            pushToLogin();
          },
      child: Text(
        context.l10n().click_to_use_password_login,
        style: context.cvColors().textFirst.s14W400,
      ),
    );
  }
}
