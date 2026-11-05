import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';

class MSXPaySettingPage extends StatelessWidget {
  const MSXPaySettingPage({Key? key}) : super(key: key);

  void _onItemTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        // 跳转付款顺序页面
        context.push(MSXPayRouterManifest.MSXPayPaymentOrderPage);
        break;
      case 1:
        // 跳转付款限额页面
        context.push(MSXPayRouterManifest.MSXPayLimitPaymentPage);
        break;
      case 2:
        setPayPwd(context);
        break;
      case 3:
        // 跳转帮助与支持页面（Zendesk 帮助中心网页）
        pushToHelpCenter();
        break;
    }
  }

  void setPayPwd(BuildContext context) {
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      MSXLoading.show();
      getFaCheckItem(
              faBizType: MSXFaBizType.settingJuPayPwd.value,
              faCheckId: null,
              userName: null)
          .then((value) {
        MSXLoading.dismiss();
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context,
                faBizType: MSXFaBizType.settingJuPayPwd,
                model: value,
                puzzleValidateString: "")
            .then((faResultId) {
          if (faResultId != null) {
            context.push(
                '${MSXPayRouterManifest.MSXPaySettingPayPwdPage}?=&faResultId=$faResultId');
          }
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<String> items = [
      context.l10n().msx_pay_payment_order,
      context.l10n().msx_pay_payment_limit,
      // context.l10n().jupay_transaction_record,
      // context.l10n().jupay_order_record,
      context.l10n().msx_pay_set_or_change_payment_pin,
      context.l10n().msx_pay_help_support,
    ];
    return Scaffold(
      appBar: MSXJCAppBar(
        title: '${context.l10n().msx_pay_setting}',
      ),
      body: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            return InkWell(
              onTap: () => _onItemTap(context, index),
              child: SizedBox(
                  height: 56,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(items[index],
                            style: context.cvColors().textFirst.s16W500),
                        SvgPicture.asset(
                          MsximageAsset.assetSvgMsxJupayHomeRightArrow,
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor,
                            BlendMode.srcIn,
                          ),
                        ),
                      ],
                    ),
                  )),
            );
          },
        ),
      ),
    );
  }
}
