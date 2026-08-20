import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';

Future showAdvPublicSheet(BuildContext context, {required bool havePays}) {
  return showJCModalBottomSheet2(
    context,
    title: context.l10n().otc_advert_issue,
    contentWidget: MSXAdvPublishAlert(havePays: havePays),
  );
}

class MSXAdvPublishAlert extends StatefulWidget {
  const MSXAdvPublishAlert({super.key, required this.havePays});

  final bool havePays;

  @override
  State<MSXAdvPublishAlert> createState() => MSX_AdvPublishAlertState();
}

class MSX_AdvPublishAlertState extends State<MSXAdvPublishAlert> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Row(
            children: [
              Text(
                context.l10n().otc_complete_conditions,
                style: context
                    .h3()
                    .copyWith(color: context.cvColors().textDisable),
              ),
            ],
          ),
          const SizedBox(height: 15),
          _itemWidget(
            context,
            icon: MsximageAsset.assetWebpMsxP2pOtcAddPayment,
            title: context.l10n().otc_add_activation_pay_method,
            isAuth: widget.havePays,
            onTap: () {
              context.popHybrid();
              // 个人主页
              MSXP2pRouters.startP2PPersonalCenter(context);
            },
          ),
          const SizedBox(height: 20),
          _itemWidget(
            context,
            icon: MsximageAsset.assetWebpMsxP2pIconBindingPhone,
            title: context.l10n().otc_bind_phone,
            isAuth: MSXUserInfoManager().getUserInfo()?.mobile.isNotNullOrEmpty,
            onTap: () {
              if (MSXUserInfoManager().getUserInfo()?.mobileAuth != 1) {
                context.popHybrid();
                MSXSecurityFaItemCheckHelper.getCheckItem(context,
                    faBizType: MSXFaBizType.bindMobile);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _itemWidget(BuildContext context,
      {required String icon,
      required String title,
      required VoidCallback onTap,
      bool? isAuth}) {
    return InkWell(
      onTap: () {
        onTap.call();
      },
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: context.cvColors().bgStrokePrimaryLine),
        ),
        child: Row(
          children: [
            Image.asset(
              icon,
              width: 28,
              height: 28,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AutoSizeText(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.h3(),
              ),
            ),
            const SizedBox(width: 10),
            Visibility(
              visible: isAuth != true,
              child: Text(
                context.l10n().otc_to_complete,
                style: context.h3().copyWith(color: context.cvColors().main),
              ),
            ),
            Visibility(
              visible: isAuth == true,
              child: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsToastSuccess,
                  width: 20, height: 20),
            ),
          ],
        ),
      ),
    );
  }
}
