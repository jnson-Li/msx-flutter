import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 涨跌颜色设置
class MSXUpDownColorSettingsPage extends StatelessWidget {
  static const localKey = "flutter_up_down_color_settings";
  const MSXUpDownColorSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final greenUpRedDown = MSXAppTheme.greenUpRedDownOf(context);
    return Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().up_down_setting),
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(
            height: MSXUIConstants.px_20,
          ),
          _buildItem(context, true, greenUpRedDown),
          _buildItem(context, false, !greenUpRedDown),
        ]));
  }

  Widget _buildItem(BuildContext context, bool isGreenUpRedDown, bool checked) {
    final icon = isGreenUpRedDown
        ? MsximageAsset.assetSvgMsxUserRedDownGreenUp
        : MsximageAsset.assetSvgMsxUserRedUpGreenDown;
    final text = isGreenUpRedDown
        ? context.l10n().green_up_red_down
        : context.l10n().red_up_green_down;
    return InkWell(
      onTap: () {
        MSXMMKVUtil.setString(MSXMmkvKeyConstants.MSXUpDownColorSettingsPage, isGreenUpRedDown.toString());
        MSXAppTheme.updateUpDownColors(context, isGreenUpRedDown);
        context.popHybrid();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        height: 56,
        alignment: Alignment.center,
        child: Row(
          children: [
            SvgPicture.asset(icon,width: 20, height: 20),
            const SizedBox(width: 4),
            Text(text, style: context.cvColors().textFirst.s16W400),
            const Spacer(),
            Visibility(
                visible: checked,
                child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2),
                    width: 20,
                    height: 20))
          ],
        ),
      ),
    );
  }
}
