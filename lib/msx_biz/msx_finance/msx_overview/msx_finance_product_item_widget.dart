import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFinanceProductItemWidget extends StatelessWidget {
  const MSXFinanceProductItemWidget({
    super.key,
    this.height,
    // this.tagPath,
    this.tagIcon,
    required this.title,
    required this.value,
    required this.subTitle,
    required this.onTap,
  });
  final double? height;
  // final String? tagPath;
  final Widget? tagIcon;

  final String title;
  final String value;
  final String subTitle;
  final GestureTapCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final titleStyle =
        context.h4().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w400);
    // final tagIcon = tagPath ?? "";
    return InkWell(
      onTap: onTap,
      child: Container(
        height: height ?? 66,
        margin: const EdgeInsets.only(top: 1, bottom: 1, left: 16, right: 16),
        decoration: BoxDecoration(
          color: context.cvColors().inputBackground,
          borderRadius: BorderRadius.circular(4),
          // border: Border.all(color: context.cvColors().blackWhiteA8, width: 1),
        ),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              // child: SvgPicture.asset("assets/finance/$tagIcon"),
              child: tagIcon ?? Container(),
            ),
            Row(
              children: [
                Container(
                  constraints: const BoxConstraints(maxWidth: 180),
                  padding: const EdgeInsets.only(left: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(title, style: titleStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text(subTitle, style: context.h4().copyWith(color: context.cvColors().textDisable)),
                    ],
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Text(value, style: titleStyle),
                    Padding(
                      padding: const EdgeInsets.only(left: 8, right: 16),
                      child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceArrowRight)),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
