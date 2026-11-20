import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXWalletsRechargeQuestion extends StatelessWidget {
  const MSXWalletsRechargeQuestion({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().recharge_fast_question),
      body: ListTile(
        title: Text(context.l10n().jc_help_center),
        onTap: pushToHelpCenter,
      ),
    );
  }
}
