import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSecurityAuthenticationItemView extends StatelessWidget {
  final MSXFaItemModel? bean;
  final VoidCallback itemTap;

  const MSXSecurityAuthenticationItemView(
      {super.key, required this.bean, required this.itemTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
        onTap: () {
          //跳转详情页面
          itemTap.call();
        },
        child: Column(
          children: [
            Container(
              height: MSXUIConstants.px_63,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(MSXUIConstants.px_12), // 圆角半径
                border: Border.all(color: context.cvColors().borderSubtle),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 12),
                      SvgPicture.asset(
                        bean?.validateItemType?.asset(context) ?? '',
                        colorFilter:
                            ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
                      ),
                      const SizedBox(width: 12),
                      Text(bean?.validateItemType?.title(context) ?? '',
                          style: context.cvColors().textFirst.s16W500),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SvgPicture.asset(
                        bean?.status == true
                            ? context.asset(MsximageAsset.assetSvgMsxCircleGreenSuccess,)
                            : context.asset(MsximageAsset.assetSvgMsxSecurityVerificationArrowRightNew),
                        width: 20,
                        height: 20,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ));
  }
}
