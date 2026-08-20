import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

class MSXMainBottomWidget extends StatelessWidget {
  final bool? isPartner;

  const MSXMainBottomWidget({super.key, required this.isPartner});

  @override
  Widget build(BuildContext context) {
    return  MSXUserInfoManager().isLogin() ? Container() : _bottomWidget(context);
  }

  Widget _bottomWidget(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
          image: DecorationImage(
              fit: BoxFit.fill,
              image: AssetImage("assets/invitation/invitation_bottom_bg.png"))),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              context.l10n().earn_commission,
              style:
                  context.h11().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500
                  )
            ),
            const SizedBox(height: 20),
            MSXCommonButton(
              MSXUserInfoManager().isLogin()
                  ? context.l10n().apply
                  : context.l10n().login,
              height: 40,
              onTap: () {
                // if (MSXUserInfoManager().isLogin()) {
                //   // MSXInvitationUtils.getApplyH5Url();
                //   context.push(MSXRouterManifest.jcPlanPath);
                // } else {
                  pushToLogin();
                // }
              },
              // child: Container(
              //   padding: const EdgeInsets.symmetric(horizontal: 16),
              //   alignment: Alignment.center,
              //   height: 40,
              //   decoration: BoxDecoration(
              //       borderRadius: BorderRadius.circular(20),
              //       color: context.cvColors().textFirst),
              //   child: Text(
              //     MSXUserInfoManager().isLogin()
              //         ? context.l10n().apply
              //         : context.l10n().login,
              //     textAlign: TextAlign.center,
              //     overflow: TextOverflow.ellipsis,
              //     softWrap: true,
              //     style: TextStyle(
              //         fontSize: 14,
              //         color: context.cvColors().textWhite,
              //         fontWeight: MSXFontWeightXT.medium),
              //   ),
              // ),
            ).intoSizedBox(width: 124)
          ],
        ),
      ),
    );
  }
}
