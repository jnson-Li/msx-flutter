import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCheckboxWithText extends StatefulWidget {
  const MSXCheckboxWithText(
      {super.key,
      this.isChecked = false,
      required this.onChange,
      this.cbAfter});

  final bool isChecked;

  final Widget? cbAfter;

  final ValueChanged<bool> onChange;

  @override
  State<StatefulWidget> createState() {
    return MSXCheckboxWithTextState();
  }
}

class MSXCheckboxWithTextState extends State<MSXCheckboxWithText> {
  @override
  Widget build(BuildContext context) {
    return InkWell(
        onTap: () {
          widget.onChange.call(!widget.isChecked);
        },
        child: _buildBody(context));
  }

  Widget _buildBody(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset(
            widget.isChecked
                ? MsximageAsset.assetSvgMsxIconsCommonCircleSelected
                : MsximageAsset.assetSvgMsxIconsCommonCircleUnselected,
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(
              widget.isChecked
                  ? context.cvColors().textFirst
                  : context.cvColors().borderStrong,
              BlendMode.srcATop,
            ),
        ),
        const SizedBox(
          width: MSXUIConstants.px_10
        ),
        widget.cbAfter ?? Container()
      ],
    );
  }
}
