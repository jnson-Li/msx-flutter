import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXPrimaryButton extends StatelessWidget {
  const MSXPrimaryButton({
    super.key,
    required this.name,
    this.height,
    this.margin,
    this.onTap,
  });

  final String name;
  final double? height;
  final EdgeInsetsGeometry? margin;
  final Function()? onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: margin,
        height: height ?? 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.cvColors().main,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          name,
          style: context.cvColors().black.s16W500,
        ),
      ),
    );
  }
}
