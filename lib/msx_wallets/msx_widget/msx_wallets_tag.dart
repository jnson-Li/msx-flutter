import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXWalletsTag extends StatelessWidget {
  final Color bgColor;
  final Color textColor;
  final String text;
  const MSXWalletsTag(
      {super.key,
      required this.bgColor,
      required this.textColor,
      required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(3),
      ),
      // 让文本内容自适应宽度
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Center(
          child: Text(
            text,
            style: context.h6().copyWith(color: textColor),
          ),
        ),
      ),
    );
  }
}
