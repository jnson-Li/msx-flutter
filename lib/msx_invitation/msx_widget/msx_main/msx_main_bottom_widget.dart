import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

// 邀请返佣主页未登录底部按钮：点击跳转登录
class MSXMainBottomWidget extends StatelessWidget {
  const MSXMainBottomWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return  MSXUserInfoManager().isLogin() ? Container() : _bottomWidget(context);
  }

  Widget _bottomWidget(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Text(
            //   context.l10n().earn_commission,
            //   style:
            //       context.h11().copyWith(
            //           color: context.cvColors().textFirst,
            //           fontWeight: FontWeight.w500
            //       )
            // ),
            // const SizedBox(height: 20),
            MSXCommonButton(
              context.l10n().earn_commission,
              height: 48,
              borderRadius: 24,
              onTap: () {
                // if (MSXUserInfoManager().isLogin()) {
                //   // MSXInvitationUtils.getApplyH5Url();
                //   context.push(MSXRouterManifest.jcPlanPath);
                // } else {
                  pushToLogin();
                // }
              },
            )
          ],
        ),
      ),
    );
  }
}
