import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';

class MSXFastWithdrawSettingsPage extends StatefulWidget {
  const MSXFastWithdrawSettingsPage({super.key});

  @override
  State<MSXFastWithdrawSettingsPage> createState() =>
      MSX_FastWithdrawSettingsPageState();
}

class MSX_FastWithdrawSettingsPageState extends State<MSXFastWithdrawSettingsPage>
    with LifecycleAware, LifecycleMixin {
  final _repository = MSXSecurityCenterRepository();

  /// 是否开启快捷提币
  bool _isOpenWithdrawFast = false;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _getData();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().wallet_withdraw_setting),
      body: Container(
        padding: EdgeInsets.only(
            left: MSXUIConstants.px_20,
            right: MSXUIConstants.px_20,
            top: MSXUIConstants.px_20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n().wallet_quick_withdrawals,
                        style: context
                            .font15()
                            .copyWith(fontWeight: MSXFontWeightXT.medium),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        context.l10n().wallet_quick_withdrawals_remind,
                        style: context.font12().copyWith(
                            color: context.cvColors().textDisable),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                MSXJCSwitch(
                  onToggle: _onToggle,
                  value: _isOpenWithdrawFast,
                ),
              ],
            ),
            const SizedBox(height: 20),
            // InkWell(
            //   onTap: () {
            //     // 如何添加白名单地址
            //     final lan = MSXAppInfoManager().getZendeskLang();
            //     final url =
            //         'https://jcwork.zendesk.com/hc/$lan/articles/900002133843';
            //     pushToWebView(url: url);
            //   },
            //   child: Text(
            //     context.l10n().wallet_quick_withdrawals_remind_help,
            //     style: context
            //         .font13()
            //         .copyWith(color: context.cvColors().textFirst),
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  /// 加载配置数据
  void _getData() {
    _repository.getFastWithdrawStatus().then((value) {
      setState(() {
        _isOpenWithdrawFast = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 切换开关
  void _onToggle(bool isOpen) {
    if (isOpen) {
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
            _changeStatus(status: '1', faResultId: faResultId);
          }
        });
      });
    } else {
      showBasicDialog(
        context: context,
        title: context.l10n().jc_reminder,
        content: context.l10n().wallet_quick_withdrawals_close_remind,
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().confirm,
        positiveOnPressed: () {
          context.popHybrid();
          _changeStatus(status: '0');
        },
      );
    }
  }

  /// 改变快捷提币状态
  void _changeStatus({required String status, String faResultId = ''}) {
    MSXLoading.show();
    _repository
        .fastWithdrawChangeStatus(
            faResultId: faResultId, fastWithdrawStatus: status)
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().jc_operation_successful);
      _getData();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}
