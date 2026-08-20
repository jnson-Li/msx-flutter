import 'package:flutter/gestures.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_untils/msx_mmkv_util.dart';

const String kWidgetTipsKey = 'kWidgetTipsKey';

class MSXTipsWidget extends StatelessWidget {
  const MSXTipsWidget({super.key, this.onClose});

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.cvColors().mainA10,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(MsximageAsset.assetSvgMsxQuotaWidgetTipIco,
              height: 18, width: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${context.l10n().widget_guide_tip}  ',
                    style: context.h4().copyWith(
                        color: context.cvColors().textFirst),
                  ),
                  TextSpan(
                    text: context.l10n().widget_view_course,
                    style: context.h4().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: context.cvColors().main),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        // 查看教程
                        context.push(MSXRouterManifest.widgetCourse);
                      },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () {
              onClose?.call();

              MSXMMKVUtil.setBool(kWidgetTipsKey, false);
            },
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxHomeClose, noDark: true),
                width: 10,
                height: 10,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcATop),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
