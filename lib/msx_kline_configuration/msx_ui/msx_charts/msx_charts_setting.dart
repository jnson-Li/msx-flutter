import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_setting_item_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXChartsSetting extends StatefulWidget {
  const MSXChartsSetting({super.key});

  @override
  State<MSXChartsSetting> createState() => MSXChartsSettingState();
}

class MSXChartsSettingState extends State<MSXChartsSetting> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().chart_setting),
      body: SafeArea(
          child: Column(
        children: [
          MSXSettingItemWidget(
            list: [
              MSXItem('land', context.l10n().kline_land_style),
              //K线阳线样式
              // todo 暂时隐藏十字星设置 未实现
              // MSXItem('cross_hair', context.l10n().kline_cross_summary),//K线十字线摘要
              MSXItem('scale', context.l10n().kline_zoom_style)
              //K线缩放样式
            ],
          ),
          InkWell(
            onTap: () {
              context.push(MSXRouterManifest.klineTimeZoneSetting).then((value) {
                setState(() {});
              });
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
              child: Row(children: [
                Expanded(
                    child: Text(context.l10n().user_setting_timezone_title,
                        style: context.cvColors().textFirst.s15W500)),
                Row(
                  children: [
                    Text(
                        MSXTimeZoneSettingController.getTimeZoneString(
                            context, timeZoneSettingController.timezoneInHour),
                        style: context.cvColors().textSecond.s16W400),
                    const SizedBox(
                      width: 8,
                    ),
                    SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxUserRightIcon,
                            noDark: true),
                        width: 14,
                        height: 14,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textSecond,
                            BlendMode.srcATop)),
                  ],
                )
              ]),
            ),
          )
        ],
      )),
    );
  }
}
