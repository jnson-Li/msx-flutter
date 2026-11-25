
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCDropdownButton extends StatelessWidget {

  const MSXJCDropdownButton({
    super.key,
    required this.title,
    this.textStyle,
    this.onTap,
  });

  //
  final GestureTapCallback? onTap;
  //
  final String title;
  //
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: textStyle ?? context.font12().copyWith(
              color: context.cvColors().textSecond,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            ),
          ),
          const SizedBox(width: 3,),
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxIconsIconArrowDown, noDark: true),
            colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn),
            width: 12,
            height: 12,
          ),
        ],
      ),
    );
  }
}