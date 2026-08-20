import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_broken_circles_page.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_widget.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

///单位设置的弹窗
void showCheckFaItemDialog(
    {required BuildContext context, required MSXUserFaConfigs configs}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      backgroundColor: context.cvColors().bgFirst,
      builder: (context) {
        return MSXCheckFaItem(
          configs: configs,
        );
      });
}

class MSXCheckFaItem extends StatefulWidget {
  const MSXCheckFaItem({super.key, required this.configs});

  final MSXUserFaConfigs configs;

  @override
  State<StatefulWidget> createState() {
    return MSX_CheckFaItem();
  }
}

class MSX_CheckFaItem extends State<MSXCheckFaItem> {
  @override
  Widget build(BuildContext context) {
    String levelContent = '';
    int level = widget.configs.levelNum(hasLoginPwd: true);
    if (level == 2 || level == 3) {
      levelContent = context.l10n().tfa_middle;
    } else if (level == 4) {
      levelContent = context.l10n().tfa_high;
    } else {
      levelContent = context.l10n().tfa_low;
    }
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(
              child: MSXCommonDialogHeaderWidget(
                isShowCloseBtn: false,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 14,bottom: 16),
              child: Text(context.l10n().security_auth,style: context.cvColors().textFirst.s18W600),
            ),
            Text(
                context
                    .l10n()
                    .tfa_safe_level_tip_title
                    .format([levelContent]),
                style: context.cvColors().textFirst.s14W400),
            const SizedBox(height: 12),
            MSXSecurityLevelWidget(current: level),
            const SizedBox(height: 12),
            Text(
                context
                    .l10n()
                    .tfa_safe_level_tip_content
                    .format([context.l10n().tfa_low]),
                style: context.cvColors().textThird.s14W400),
            const SizedBox(height: 20),
            getItem(),
            const SizedBox(height: 16),
            Container(
              height: 1,
              color: context.cvColors().bgButtonGray,
            ),
            const SizedBox(
              height: 16,
            ),
            getGaItem(),
            Platform.isAndroid ?
            const SizedBox(
              height: 20,
            ) : const SizedBox(),
          ],
        ),
      ),
    );
  }

  Widget getItem() {
    return InkWell(
      onTap: () {
        context.pop();
        if (widget.configs.email.bind == 0) {
          MSXSecurityCenterRouters.goFaItemManagementPage(context,
              faType: MSXSecurityFaType.email, configs: widget.configs);
        } else if (widget.configs.mobile.bind == 0) {
          MSXSecurityCenterRouters.goFaItemManagementPage(context,
              faType: MSXSecurityFaType.mobile, configs: widget.configs);
        }
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            widget.configs.email.bind == 1
                ? context.l10n().wallet_withdraw_phone_number
                : context.l10n().wallet_withdraw_email,
            style: context.cvColors().textFirst.s16W400,
          ),
          Spacer(),
          Text(context.l10n().binding,style: context.cvColors().textSecond.s14W400),
          SizedBox(width: 8),
          SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonArrowRight),
            colorFilter: ColorFilter.mode(
                context.cvColors().textDisable,
                BlendMode.srcIn),
          ),
        ],
      ),
    );
  }

  Widget getGaItem() {
    return InkWell(
      onTap: () {
        context.pop();
        MSXSecurityCenterRouters.goFaItemManagementPage(context,
            faType: MSXSecurityFaType.ga, configs: widget.configs);
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            context.l10n().ga_verify,
            style: context.font16(),
          ),
          Spacer(),
          Text(context.l10n().binding,style: context.cvColors().textSecond.s14W400),
          SizedBox(width: 8),
          SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonArrowRight),
            colorFilter: ColorFilter.mode(
                context.cvColors().textDisable,
                BlendMode.srcIn),
          ),
        ],
      ),
    );
  }
}
