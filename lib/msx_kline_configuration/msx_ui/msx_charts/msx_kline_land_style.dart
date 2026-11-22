import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXKlineLandStyle extends ConsumerStatefulWidget {
  const MSXKlineLandStyle({super.key});

  @override
  ConsumerState<MSXKlineLandStyle> createState() => MSXKlineLandStyleState();
}

class MSXKlineLandStyleState extends ConsumerState<MSXKlineLandStyle> {
  @override
  Widget build(BuildContext context) {
    var landStyle = ref.watch(klineParamsProvider)?.klineLand;
    var image = MsximageAsset.assetSvgMsxKKlineLandSolidImg;
    switch (landStyle) {
      case 0:
        image = MsximageAsset.assetSvgMsxKKlineLandSolidImg;
        break;
      case 1:
        image = MsximageAsset.assetSvgMsxKKlineLandUpHollow;
        break;
      case 2:
        image = MsximageAsset.assetSvgMsxKKlineLandDownHollow;
        break;
    }

    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().kline_land_style), //K线阳线样式
      body: SafeArea(
          child: Column(
        children: [
          //实心
          landItem(context.l10n().solid, landStyle == 0, () {
            if (landStyle != 0) {
              ref.read(klineParamsProvider.notifier).updateKlineLandStyle(0);
            }
          }),
          //涨空心
          landItem(context.l10n().up_hollow, landStyle == 1, () {
            if (landStyle != 1) {
              ref.read(klineParamsProvider.notifier).updateKlineLandStyle(1);
            }
          }),
          //跌空心
          landItem(context.l10n().down_hollow, landStyle == 2, () {
            if (landStyle != 2) {
              ref.read(klineParamsProvider.notifier).updateKlineLandStyle(2);
            }
          }),
          Container(
            margin: const EdgeInsets.only(top: 9),
            width: double.infinity,
            height: 6,
            color: context.cvColors().inputBackground,
          ),
          Container(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              child: Text(
                context.l10n().effect_preview, //效果预览
                style: context.h4(),
              )),
          SvgPicture.asset(context.asset(image,noDark: true))
        ],
      )),
    );
  }

  Widget landItem(String title, bool itemChecked, VoidCallback onChangedItem) {
    return InkWell(
      onTap: () {
        onChangedItem();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Expanded(
                child: Text(title,
                    style: context.h3().copyWith(fontWeight: FontWeight.w500))),
            SvgPicture.asset(
                context.asset(
                    itemChecked
                        ? MsximageAsset.assetSvgMsxKCheckedIcon
                        : MsximageAsset.assetSvgMsxKUncheckedIcon,
                    noDark: true),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcATop)),
          ],
        ),
      ),
    );
  }
}
