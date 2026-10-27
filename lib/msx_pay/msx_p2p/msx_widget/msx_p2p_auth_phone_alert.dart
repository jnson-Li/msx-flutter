import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/main.dart';
import 'package:msx/generated/jc_assets.dart';

///
Future p2pAuthPhoneAlert(BuildContext context) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return WillPopScope(
            child: AnimatedPadding(
              padding: MediaQuery.of(context).viewInsets,
              duration: const Duration(milliseconds: 50),
              child: const MSXP2pAuthPhoneDialog(),
            ),
            onWillPop: () async => true);
      });
}

class MSXP2pAuthPhoneDialog extends StatefulWidget {
  const MSXP2pAuthPhoneDialog({super.key});

  @override
  State<MSXP2pAuthPhoneDialog> createState() => MSXP2pAuthPhoneDialogState();
}

class MSXP2pAuthPhoneDialogState extends State<MSXP2pAuthPhoneDialog> {
  @override
  Widget build(BuildContext context) {
    int authLevel = MSXUserInfoManager().getUserInfo()?.authLevel ?? 0;
    return SafeArea(
      child: SingleChildScrollView(
        child: Container(
          // width: double.infinity,
          // decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.fromLTRB(MSXUIConstants.commonPageMargin, 0,
              MSXUIConstants.commonPageMargin, MSXUIConstants.px_20),
          child: Column(
            // crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              MSXCommonDialogHeaderWidget(
                title: context.l10n().otc_open_p_to_p_trade,
                isShowCloseBtn: false,
              ),
              // Row(
              //   children: [
              //     Expanded(
              //         child: Text(
              //       context.l10n().otc_open_p_to_p_trade,
              //       style: TextStyle(
              //           fontSize: 17,
              //           fontWeight: FontWeight.w600,
              //           color: context.cvColors().textFirst),
              //     )),
              //     InkWell(
              //       onTap: () {
              //         Navigator.of(context).pop();
              //       },
              //       child: Image.asset(
              //           width: 20,
              //           height: 20,
              //           context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              //     )
              //   ],
              // ),
              const SizedBox(
                height: MSXUIConstants.px_16,
              ),
              Row(children: [
                Text(context.l10n().otc_complete_conditions,
                    style: context.font12().copyWith(
                        color: context.cvColors().textSecond))
              ]),
              const SizedBox(
                height: 15,
              ),
              _getItem(context,
                  icon: MsximageAsset.assetSvgMsxP2pImgVerified,
                  title: context.l10n().auth_verification, onTap: () {
                context.popHybrid();
                BuildContext? mContext =
                    Global.navigatorKey.currentState?.context;
                mContext?.let((self) =>
                    MSXIdentityVerificationRouters.goIdentityVerificationMainPage(
                        self));
              }, isAuth: authLevel > 0),
              const SizedBox(
                height: 20,
              ),
              _getItem(context,
                  icon: MsximageAsset.assetSvgMsxP2pIconBindingPhone,
                  title: context.l10n().otc_bind_phone, onTap: () {
                if (MSXUserInfoManager().getUserInfo()?.mobileAuth != 1) {
                  context.popHybrid();
                  BuildContext? mContext =
                      Global.navigatorKey.currentState?.context;
                  mContext?.let((self) =>
                      MSXSecurityFaItemCheckHelper.getCheckItem(self,
                          faBizType: MSXFaBizType.bindMobile));
                }
              },
                  isAuth:
                      MSXUserInfoManager().getUserInfo()?.mobile.isNotNullOrEmpty),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getItem(BuildContext context,
      {required String icon,
      required String title,
      required VoidCallback onTap,
      bool? isAuth}) {
    return InkWell(
      onTap: () {
        onTap.call();
      },
      child: Container(
        // height: 56,
        padding: const EdgeInsets.fromLTRB(MSXUIConstants.px_18, MSXUIConstants.px_18,
            MSXUIConstants.px_16, MSXUIConstants.px_18),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.cvColors().buttonBorder)),
        child: Row(
          children: [
            // Image.asset(
            //   icon,
            //   width: 24,
            //   height: 24,
            // ),
            // const SizedBox(
            //   width: 12,
            // ),

            SvgPicture.asset(
              context.asset(icon, noDark: true),
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                  context.cvColors().iconFillColor, BlendMode.srcIn),
            ),
            const SizedBox(
              width: MSXUIConstants.px_10,
            ),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    context.font16().copyWith(fontWeight: MSXFontWeightXT.medium),
              ),
            ),
            const SizedBox(
              width: 12,
            ),
            Visibility(
              visible: isAuth != true,
              child: Text(
                context.l10n().otc_to_complete,
                style:
                    context.font14().copyWith(color: context.cvColors().main),
              ),
            ),
            Visibility(
                child: (isAuth ?? false)
                    ? SvgPicture.asset(
                        MsximageAsset.assetSvgMsxIconsToastSuccess,
                        width: 20,
                        height: 20,
                      )
                    : SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                            noDark: true),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textDisable,
                            BlendMode.srcIn),
                      ))
          ],
        ),
      ),
    );
  }
}
