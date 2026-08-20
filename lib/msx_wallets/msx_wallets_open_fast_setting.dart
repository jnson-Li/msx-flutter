import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_routers_host.dart';

class MSXWalletsOpenFastSetting extends StatefulWidget {
  const MSXWalletsOpenFastSetting({super.key});

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsOpenFastSetting();
  }
}

class MSX_WalletsOpenFastSetting extends State<MSXWalletsOpenFastSetting> {
  bool open = false;

  @override
  void initState() {
    super.initState();
    _getOpenFastSetting();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().wallet_withdraw_setting),
      body: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            width: double.infinity,
            // color: context.cvColors().red,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().wallet_quick_withdrawals,
                  style: context.h3(),
                ),
                const SizedBox(
                  height: 8,
                ),
                Text(
                  context.l10n().wallet_quick_withdrawals_remind,
                  style: context.h8(),
                ),
                const SizedBox(
                  height: 20,
                ),
                InkWell(
                  onTap: () {
                    String lan = MSXAppInfoManager().getZendeskLang();

                    // hostAppRepository.hostAppInfoApi.navigateWebView("push", hostUUID,
                    //     'https://jcwork.zendesk.com/hc/$lan/articles/900002133843-%E5%A6%82%E4%BD%95%E6%8F%90%E5%B9%A3');
                    pushToWebView(url: "https://jcwork.zendesk.com/hc/$lan/articles/900002133843-%E5%A6%82%E4%BD%95%E6%8F%90%E5%B9%A3");
                  },
                  child: Text(
                    context.l10n().wallet_quick_withdrawals_remind_help,
                    style:
                        context.h8().copyWith(color: context.cvColors().main),
                  ),
                )
              ],
            ),
          ),
          Positioned(
              right: 16,
              child: CupertinoSwitch(
                value: open,
                activeColor: context.cvColors().main,
                dragStartBehavior: DragStartBehavior.down,
                onChanged: (value) {
                  if (value) {
                    getFaCheckItem(
                            faBizType: MSXFaBizType.innerFastWithdraw.value,
                            faCheckId: null,
                            userName: null)
                        .then((value) {
                      MSXSecurityAuthenticationRouters()
                          .flutterPushToAuth(context,
                              faBizType: MSXFaBizType.innerFastWithdraw,
                              model: value,
                              puzzleValidateString: "")
                          .then((faResultId) {
                        if (faResultId != null && faResultId.isNotNullOrBlank) {
                          twoFAResultReturned(
                              null, MSXWalletsConst.fastSettingCode, faResultId);
                        }
                      });
                    });
                  } else {
                    showBasicDialog(
                      context: context,
                      title: context.l10n().jc_reminder,
                      content:
                          context.l10n().wallet_quick_withdrawals_close_remind,
                      positiveText: context.l10n().confirm,
                      negativeText: context.l10n().cancel,
                      negativeOnPressed: () {
                        Navigator.of(context).pop();
                      },
                      positiveOnPressed: () {
                        Navigator.of(context).pop();
                        changeFastStatus("", "0");
                      },
                    );
                  }
                },
              ))
        ],
      ),
    );
  }

  void _getOpenFastSetting() async {
    try {
      final openStatue = await MSXWithdrawRepository().fastWithdrawStatus();
      if (openStatue == 0) {
        open = false;
      } else {
        open = true;
      }
      setState(() {});
    } catch (e) {
      logger.e(e.toString());
    }
  }

  void twoFAResultReturned(
      String? hostUUID, String twoFABizID, String faResultId) {
    logger.e(faResultId);
    changeFastStatus(faResultId, "1");
  }

  changeFastStatus(String faResultId, String status) async {
    try {
      await MSXWithdrawRepository().fastWithdrawChangeStatus(status, faResultId);
      if (status == "1") {
        open = true;
      } else {
        open = false;
      }

      setState(() {});
    } catch (e) {
      logger.e(e.toString());
    }
  }
}
