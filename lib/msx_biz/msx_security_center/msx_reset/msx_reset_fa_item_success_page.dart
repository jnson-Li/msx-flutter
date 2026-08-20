import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_reset_title_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXResetFaItemSuccessPage extends StatefulWidget {
  const MSXResetFaItemSuccessPage({super.key, required this.faBizType});

  final MSXFaBizType faBizType;

  @override
  State<MSXResetFaItemSuccessPage> createState() => MSX_ResetFaItemSuccessPageState();
}

class MSX_ResetFaItemSuccessPageState extends State<MSXResetFaItemSuccessPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MSXResetTitleWidget(),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              height: 1,
              decoration: BoxDecoration(
                color: context.cvColors().bgStrokeTertiaryLine,
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxFinanceEnjoyValid,
                        noDark: true),
                    width: 40,
                    height: 40,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    context.l10n().tfa_kyc_result_ok,
                    style: context.h3(),
                  ),
                  const SizedBox(height: 40),
                  MSXRoundedButton(
                    context.l10n().back,
                    onPressed: _onBack,
                    height: 44,
                    textColor: context.cvColors().textIconStaticButtonText,
                    backgroundColor: context.cvColors().main,
                  ),
                ],
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 10),
          ],
        ),
      ),
    );
  }

  /// 返回
  void _onBack() {
    context.popUntil(MSXSecurityCenterRouters.resetFaItemMain);
    context.popHybrid();
  }
}
