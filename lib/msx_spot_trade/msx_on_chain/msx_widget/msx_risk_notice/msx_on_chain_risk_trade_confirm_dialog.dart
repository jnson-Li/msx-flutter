import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

class MSXOnChainRiskTradeConfirmDialog extends StatelessWidget {
  const MSXOnChainRiskTradeConfirmDialog({
    super.key,
    required this.riskType,
    required this.riskDetail,
    required this.title,
    required this.checkBoxTitle,
  });

  final MSXOnChainRiskType riskType;
  final MSXOnChainRiskDetail riskDetail;
  final String title;
  final String checkBoxTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.cvColors().textFirst.s18W600,
        ),
        const SizedBox(height: 8),
        Text(
          riskType.longDesc(context, riskDetail: riskDetail),
          textAlign: TextAlign.center,
          style: context.cvColors().textFirst.s14W400,
        ),
        const SizedBox(height: 24),
        Obx(() {
          return MSXCheckboxView(
            value: MSXOnChainRiskNoticeManager.checkBoxValue.value,
            paddingTop: 0,
            title: checkBoxTitle,
            titleFlexible: true,
            textStyle: MSXOnChainRiskNoticeManager.checkBoxValue.value
                ? context.cvColors().textFirst.s12W400
                : context.cvColors().textSecond.s12W400,
            onChanged: (result) {
              MSXOnChainRiskNoticeManager.checkBoxValue.value = result ?? false;
            },
          );
        },
        ),
      ],
    );
  }
}
