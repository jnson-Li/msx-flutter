import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 涨跌颜色设置
class MSXUpDownColorSettingsPage extends StatefulWidget {
  static const localKey = "flutter_up_down_color_settings";
  const MSXUpDownColorSettingsPage({super.key});

  @override
  State<MSXUpDownColorSettingsPage> createState() => MSX_UpDownColorSettingsState();
}

class MSX_UpDownColorSettingsState extends State<MSXUpDownColorSettingsPage> {

  bool _isGreenUpRedDown = true;

  @override
  void initState() {
    super.initState();
    MSXLoading.show();

    final value = MSXMMKVUtil.getString(MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,defaultValue: "")!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _isGreenUpRedDown = value.isEmpty || value.toBool();
        });
      }
    });
    MSXLoading.dismiss();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().up_down_setting),
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(
            height: MSXUIConstants.px_20,
          ),
          _buildItem(true, _isGreenUpRedDown),
          _buildItem(false, !_isGreenUpRedDown),
        ]));
  }

  Widget _buildItem(bool isGreenUpRedDown, bool checked) {
    final icon = isGreenUpRedDown
        ? MsximageAsset.assetSvgMsxUserRedDownGreenUp
        : MsximageAsset.assetSvgMsxUserRedUpGreenDown;
    final text = isGreenUpRedDown
        ? context.l10n().green_up_red_down
        : context.l10n().red_up_green_down;
    return InkWell(
      onTap: () {
        context.cvColors().changeUpDownColors(isGreenUpRedDown);

        MSXMMKVUtil.setString(MSXMmkvKeyConstants.MSXUpDownColorSettingsPage, isGreenUpRedDown.toString());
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
