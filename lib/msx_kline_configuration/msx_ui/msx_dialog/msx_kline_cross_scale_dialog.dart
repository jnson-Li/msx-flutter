import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/generated/jc_assets.dart';

void showCrossScaleDialog(BuildContext context, String? key) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(15))),
      builder: (context) {
        return key == 'cross_hair'
            ? const MSXCrossSummaryDialog()
            : const MSXScaleStyleDialog();
      });
}

///k线缩放样式的组件
class MSXScaleStyleDialog extends ConsumerStatefulWidget {
  const MSXScaleStyleDialog({super.key});

  @override
  ConsumerState<MSXScaleStyleDialog> createState() => MSX_ScaleStyleDialogState();
}

class MSX_ScaleStyleDialogState extends ConsumerState<MSXScaleStyleDialog> {
  @override
  Widget build(BuildContext context) {
    var scaleStyle = ref.watch(klineParamsProvider)?.scaleStyle;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 17),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(context.l10n().kline_zoom_style,
                  style: context
                      .h3()
                      .copyWith(fontWeight: FontWeight.w500)), //K线缩放样式
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                      child: imgItemChoose(
                          context: context,
                          svgPath: MsximageAsset.assetSvgMsxKScaleHistogramImg,
                          isSelect: scaleStyle == 0,
                          title: context.l10n().histogram, //柱状图
                          callback: () {
                            ref
                                .read(klineParamsProvider.notifier)
                                .updateScaleStyle(0);
                          })),
                  const SizedBox(width: 25),
                  Expanded(
                      child: imgItemChoose(
                          context: context,
                          svgPath: MsximageAsset.assetSvgMsxKScaleLineChartImg,
                          isSelect: scaleStyle == 1,
                          title: context.l10n().line_chart, //折线图
                          callback: () {
                            ref
                                .read(klineParamsProvider.notifier)
                                .updateScaleStyle(1);
                          })),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

///k线十字摘要的组件
class MSXCrossSummaryDialog extends ConsumerStatefulWidget {
  const MSXCrossSummaryDialog({super.key});

  @override
  ConsumerState<MSXCrossSummaryDialog> createState() => MSX_CrossSummaryDialogState();
}

class MSX_CrossSummaryDialogState extends ConsumerState<MSXCrossSummaryDialog> {
  @override
  Widget build(BuildContext context) {
    var floatingType = ref.watch(klineParamsProvider)?.crossFloatingLayer;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 17),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(context.l10n().kline_cross_summary,
                  style: context
                      .h3()
                      .copyWith(fontWeight: FontWeight.w500)), //K线十字摘要
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                      child: imgItemChoose(
                          context: context,
                          svgPath: MsximageAsset.assetSvgMsxKTopFloatingImg,
                          isSelect: floatingType == 0,
                          title: context.l10n().top_floating_layer, //顶部浮层
                          callback: () {
                            ref
                                .read(klineParamsProvider.notifier)
                                .updateCrossFloatingLayer(0);
                          }),
                  ),
                  const SizedBox(width: 25),
                  Expanded(
                      child: imgItemChoose(
                          context: context,
                          svgPath: MsximageAsset.assetSvgMsxKSuspensionFloatingImg,
                          isSelect: floatingType == 1,
                          title: context.l10n().floating, //悬浮窗口
                          callback: () {
                            ref
                                .read(klineParamsProvider.notifier)
                                .updateCrossFloatingLayer(1);
                          })),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

Widget imgItemChoose(
    {required BuildContext context,
    required String svgPath,
    required bool isSelect,
    required String title,
    required VoidCallback callback}) {
  return Column(
    children: [
      InkWell(
        onTap: () {
          if (!isSelect) {
            callback();
          }
        },
        child: Container(
          decoration: BoxDecoration(
              color: context.cvColors().inputBackground,
              borderRadius: const BorderRadius.all(Radius.circular(12)),
              border:
                  isSelect ? Border.all(color: context.cvColors().main) : null),
          padding: const EdgeInsets.all(16),
          child: SvgPicture.asset(context.asset(svgPath)),
        ),
      ),
      const SizedBox(height: 11),
      Text(title,
          textAlign: TextAlign.center,
          style: context.h3().copyWith(
              color: isSelect
                  ? context.cvColors().textFirst
                  : context.cvColors().textDisable))
    ],
  );
}
