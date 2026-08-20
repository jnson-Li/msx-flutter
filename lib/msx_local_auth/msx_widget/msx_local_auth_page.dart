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
  MSXLocalAuthPage({super.key, required this.isFaceId});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        top: false,
        bottom: false,
        child: Container(
      alignment: Alignment.center,
      color: context.cvColors().bgFirst,
      child: Column(
        children: [
          const SizedBox(
            height: 76,
          ),
          Text(
            context.l10n().login_welcome_login,
            style: context.cvColors().textFirst.s24W600,
          ),
          const Spacer(),
          _buildAuthBtn(context),
          const Spacer(),
          _buildLogin(context),
          const SizedBox(
            height: 86,
          ),
        ],
      ),
    ));
  }

  _buildAuthBtn(BuildContext context) {
    return InkWell(
        onTap: () {
          MSXLocalAuth().authenticate(context).then((success) {
            if (success) {
              MSXLocalAuth().entry?.remove();
            }
          });
        },
        child: Column(
          children: [
            SvgPicture.asset(
                isFaceId
                    ? MsximageAsset.assetSvgMsxLoginFaceId
                    : MsximageAsset.assetSvgMsxLoginFinger,
                width: 72,
                height: 72,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcATop)),
            const SizedBox(height: 8),
            Text(isFaceId ? context.l10n().click_verify_face_id : context.l10n().click_verify_touch_id)
          ],
        ));
  }

  _buildLogin(BuildContext context) {
    return InkWell(
        onTap: () {
          MSXLocalAuth().entry?.remove();
          MSXUserCenterRepository().logoutClearData();
          MSXUserInfoManager().clearUserInfo();
          MSXHomeRepository().setSetCountryPopTime(0);
          eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
          pushToLogin();
        },
        child: Text(context.l10n().click_to_use_password_login,
            style: context.cvColors().main.s14W600));
  }
}
