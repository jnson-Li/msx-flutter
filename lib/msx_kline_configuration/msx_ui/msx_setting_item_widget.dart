import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_kline_cross_scale_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSettingItemWidget extends StatelessWidget {
  final List<MSXItem>? list;

  const MSXSettingItemWidget({super.key, this.list});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: list?.length,
        itemBuilder: (context, index) {
          return InkWell(
            onTap: () {
              routerSettingItem(context, list?[index].key);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
              child: Row(children: [
                Expanded(
                    child: Text(list?[index].title ?? "",
                        style: context.cvColors().textFirst.s15W500)),
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxUserRightIcon,
                      noDark: true),
                  width: 14,
                  height: 14,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textSecond, BlendMode.srcATop),
                ),
              ]),
            ),
          );
        },
    );
  }

  //具体跳转到每个设置项
  void routerSettingItem(BuildContext context, String? key) {
    switch (key) {
      case 'land':
        context.push(MSXRouterManifest.klineLandPath);
        break;
      case 'cross_hair':
      case 'scale':
        showCrossScaleDialog(context, key);
        break;
      case 'ma':
      case 'ema':
        context.push(MSXRouterManifest.maEmaPage(title: key?.toUpperCase() ?? ''));
        break;
      case 'boll':
        context.push(MSXRouterManifest.klineBollPath);
        break;
      case 'sar':
        context.push(MSXRouterManifest.klineSarPath);
        break;
      case 'macd':
        context.push(MSXRouterManifest.klineMacdPath);
        break;
      case 'kdj':
        context.push(MSXRouterManifest.klineKdjPath);
        break;
      case 'rsi':
        context.push(MSXRouterManifest.klineRsiPath);
        break;
      case 'wr':
        context.push(MSXRouterManifest.klineWrPath);
        break;
      case 'obv':
        context.push(MSXRouterManifest.klineObvPath);
        break;
      case 'stochRsi':
        context.push(MSXRouterManifest.klineStochRSIPath);
        break;
    }
  }
}

class MSXItem {
  String? key;
  String? title;

  MSXItem(this.key, this.title);
}
