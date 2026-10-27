import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_events/msx_limit_time_deposit_event.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_time_countdown_widget.dart';
import 'package:msx/msx_untils/msx_common_url.dart';

class MSXDepositBottomHint extends StatefulWidget {
  const MSXDepositBottomHint(this.limitTimeEndTime, {super.key});

  final int limitTimeEndTime;

  @override
  State<MSXDepositBottomHint> createState() => MSXDepositBottomHintState();
}

class MSXDepositBottomHintState extends State<MSXDepositBottomHint> {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: (){
        String wealCenterUrl =
        MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUrl);
        pushToWebView(url: wealCenterUrl);
      },
      child: Container(
        decoration:BoxDecoration(
          color: context.cvColors().bgFirst,
          boxShadow: [
            BoxShadow(
              blurRadius: 10, //阴影范围
              spreadRadius: 0.1, //阴影浓度
              color: Colors.black.withOpacity(0.2), //阴影颜色
            ),
          ],
        ),
          padding: const EdgeInsets.symmetric(
              horizontal: MSXUIConstants.commonPageMarginPro),
          height: MSXUIConstants.px_40,
          width: double.infinity,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                context.assetNoDark(MsximageAsset.assetPngMsxHomeDepositBottomIcon),
                width: MSXUIConstants.px_20,
                height: MSXUIConstants.px_20,
              ),
              const SizedBox(
                width: MSXUIConstants.px_4,
              ),
              Expanded(
                  child: AutoSizeText(
                context.l10n().home_bottom_time_limit_deposit_reward,
                maxLines: 1,
                minFontSize: 8,
                style: context.cvColors().textFirst.s12W500,
                textAlign: TextAlign.start,
              )),
              MSXSpotTimeCountdownWidget.fromMilliseconds(
                targetTimeMs:   DateTime.fromMillisecondsSinceEpoch(widget.limitTimeEndTime)
                        .millisecondsSinceEpoch,
                onComplete: () {
                  eventBus.fire(MSXLimitTimeDepositEvent(false, 0));
                },
              )
            ],
          )),
    );
  }
}
