import 'dart:io';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_widget/msx_payout_methods_page.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
class MSXPayoutMethodsMainPage extends StatefulWidget {
  const MSXPayoutMethodsMainPage({
    super.key,
  });

  @override
  State<MSXPayoutMethodsMainPage> createState() => MSXPayoutMethodsMainPageState();
}

class MSXPayoutMethodsMainPageState extends State<MSXPayoutMethodsMainPage> {
  final GlobalKey<MSXPayoutMethodsPageState> _childKey =
      GlobalKey<MSXPayoutMethodsPageState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().payment_method),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 5),
          child: Column(children: [
            MSXPayoutMethodsPage(
              key: _childKey,
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: MSXCommonButton(
                  context.l10n().otc_add_pay_method,
                  onTap: () {
                    MSXP2pRouters()
                        .startPersonalEditAddPayoutMethods(context)
                        .then((value) {
                      if (value != null && value == true) {
                        /// 更新支付列表
                        _childKey.currentState?.getUserPayList();
                      }
                    });
                  }
                ),
              ),
            ),
          ]),
        ));
  }
}
