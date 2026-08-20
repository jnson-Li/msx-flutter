import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSharkFinExpandCellWidget extends StatelessWidget {
  const MSXSharkFinExpandCellWidget({
    super.key,
    this.height,
    this.tagIcon,
    required this.isUp,
    required this.title,
    required this.value,
    required this.onTap,
  });
  final double? height;
  final Widget? tagIcon;
  final bool isUp;
  final String title;
  final String value;
  final GestureTapCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final titleStyle =
        context.h4().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w400);
    // final tagIcon = tagPath ?? "";
    final updownIcon = isUp ? "shark_fin_up" : "shark_fin_down";
    return InkWell(
      onTap: onTap,
      child: Container(
        height: height ?? 56,
        margin: const EdgeInsets.only(top: 1, bottom: 1, left: 16, right: 16),
        padding: const EdgeInsets.only(left: 12, right: 16),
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
            Center(
              // color: Colors.red.shade100,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SvgPicture.asset("assets/finance/$updownIcon.svg"),
                  const SizedBox(width: 6),
                  Text(title, style: titleStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const Spacer(),
                  Text(value, style: titleStyle),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceArrowRight)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
