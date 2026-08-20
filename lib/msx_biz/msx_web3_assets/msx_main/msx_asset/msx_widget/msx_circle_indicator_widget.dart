import 'package:msx/msx_common/msx_common_export.dart';

class MSXCircleIndicatorWidget extends StatelessWidget {
  const MSXCircleIndicatorWidget({super.key, this.indicatorColor, required this.text,this.txtStyle});
  final Color? indicatorColor;
  final String text;
  final TextStyle? txtStyle;

  @override
  Widget build(BuildContext context) {
    final effectiveTextStyle = txtStyle ?? context.font14();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 小圆点
        Container(
          margin: const EdgeInsets.only(top: 8, right: 8),
          width: 4,
          height: 4,
          decoration: BoxDecoration(
            color: indicatorColor ?? context.cvColors().textFirst,
            shape: BoxShape.circle,
          ),
        ),

        Expanded(
          child: Text(
            text,
            style: effectiveTextStyle,
          ),
        ),
      ],
    );
  }
}
