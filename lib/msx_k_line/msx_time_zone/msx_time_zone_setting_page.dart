import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXTimeZoneSettingPage extends StatefulWidget {

  const MSXTimeZoneSettingPage({super.key});


  @override
  State<MSXTimeZoneSettingPage> createState() => MSX_TimeZoneSettingPageState();

}

class MSX_TimeZoneSettingPageState extends State<MSXTimeZoneSettingPage> {

  MSXTimeZoneSettingController controller = timeZoneSettingController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().user_setting_timezone_title),
      body: _getBody(),
    );
  }

  Widget _getBody() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: GetBuilder<MSXTimeZoneSettingController>(builder: (logic) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                height: 10,
              ),
              Text(
                context.l10n().user_setting_timezone_title,
                style: context
                    .cvColors()
                    .textFirst
                    .s32W400,
              ),
              const SizedBox(
                height: 8,
              ),
              Text(
                context.l10n().user_setting_timezone_tips,
                style: context
                    .cvColors()
                    .textThird
                    .s12W400,
              ),
              const SizedBox(
                height: 28,
              ),
              _buildContent(8, context.l10n().user_setting_timezone_utc8_tips,
                  controller.timezoneInHour == 8),
              const SizedBox(
                height: 24,
              ),
              _buildContent(0, context.l10n().user_setting_timezone_utc0_tips,
                  controller.timezoneInHour == 0),
              const SizedBox(
                height: 24,
              ),
              _buildContent(
                  24, context.l10n().user_setting_timezone_utc24_tips,
                  controller.timezoneInHour == 24),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildContent(int zone, String content, bool isSelected) {
    return InkWell(
      onTap: () async {
        controller.saveTimezone(zone * 3600);
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MSXTimeZoneSettingController.getTimeZoneString(context, zone),
                  style: context
                      .cvColors()
                      .textFirst
                      .s16W400,
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  content,
                  style: context
                      .cvColors()
                      .textThird
                      .s12W400,
                  maxLines: 10,
                ),
              ],
            ),
          ),
          Visibility(
              visible: isSelected,
              maintainSize: true,
              maintainAnimation: true,
              maintainSemantics: true,
              maintainState: true,
              child: Center(
                child: Container(
                  margin: const EdgeInsets.only(left: 12),
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    context.asset(
                        MsximageAsset.assetSvgMsxIconsItemSelectIcon, noDark: true),
                    width: 24,
                    height: 24,
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
