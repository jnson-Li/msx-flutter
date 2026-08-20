import 'dart:math' as math;

import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_text_widget.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 圆形进度指示器控件，安全等级
class MSXSecurityLevelWidget extends StatefulWidget {
  final int current; // 当前进度 (1-4)

  const MSXSecurityLevelWidget({
    Key? key,
    required this.current,
  }) : super(key: key);

  @override
  State<MSXSecurityLevelWidget> createState() => MSX_SecurityLevelWidgetState();
}

class MSX_SecurityLevelWidgetState extends State<MSXSecurityLevelWidget> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(12)
      ),
      width: double.infinity,
      height: 60,
      alignment: Alignment.center,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(context.l10n().tfa_safe_level,
              style: context.cvColors().textFirst.s15W500),
          const SizedBox(width: 8),
          buildSecurityLevelText(context, fontSize: 15, fontWeight: FontWeight.w500),
          Spacer(),
          circleWidget(),
        ],
      ),
    );
  }

  List<Color> circleColors() {
    final colors = [
      context.cvColors().bgThird,
      context.cvColors().bgThird,
      context.cvColors().bgThird,
      context.cvColors().bgThird,
    ];
    if (widget.current == 1) {
      colors[0] = context.cvColors().red;
    } else if (widget.current == 2) {
      colors[0] = context.cvColors().orange;
      colors[1] = context.cvColors().orange;
    } else if (widget.current == 3) {
      colors[0] = context.cvColors().orange;
      colors[1] = context.cvColors().orange;
      colors[2] = context.cvColors().orange;
    } else if (widget.current == 4) {
      colors[0] = context.cvColors().green;
      colors[1] = context.cvColors().green;
      colors[2] = context.cvColors().green;
      colors[3] = context.cvColors().green;
    }
    return colors;
  }

  Widget circleWidget() {
    final colors = circleColors();
    return SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        children: [
          Positioned(
              right: 0,
              top: 0,
              child: SvgPicture.asset(MsximageAsset.assetSvgMsxSecurityLevel1,
                  colorFilter: ColorFilter.mode(colors[0], BlendMode.srcATop))),
          Positioned(
              right: 0,
              bottom: 0,
              child: SvgPicture.asset(MsximageAsset.assetSvgMsxSecurityLevel2,
                  colorFilter: ColorFilter.mode(colors[1], BlendMode.srcATop))),
          Positioned(
              left: 0,
              bottom: 0,
              child: SvgPicture.asset(MsximageAsset.assetSvgMsxSecurityLevel3,
                  colorFilter: ColorFilter.mode(colors[2], BlendMode.srcATop))),
          Positioned(
              left: 0,
              top: 0,
              child: SvgPicture.asset(MsximageAsset.assetSvgMsxSecurityLevel4,
                  colorFilter: ColorFilter.mode(colors[3], BlendMode.srcATop))),
          Align(
              alignment: Alignment.center,
              child: Text('${widget.current}/4',style: colors[0].s12W500)),
        ],
      ),
    );
  }
}
