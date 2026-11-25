import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXMaxWidthContainer extends StatelessWidget {
  const MSXMaxWidthContainer({
    super.key,
    required this.text,
    required this.maxWidth,
    this.style,
    this.maxLines,
  });

  final String text;
  final double maxWidth;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth,
      ),
      child: AutoSizeText(
        text,
        style: style ??
            context.font20().copyWith(
                  height: 1,
                ),
        maxLines: maxLines ?? 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
