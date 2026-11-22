import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

class MSXJCFuturesEmptyGuide extends StatelessWidget {
  const MSXJCFuturesEmptyGuide({
    super.key,
    required this.padding,
    this.text,
  });

  final EdgeInsets padding;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: MSXEmptyDataWidget(
        top: 0,
        prompt: text ?? context.l10n().no_data,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      ),
    );
  }
}
