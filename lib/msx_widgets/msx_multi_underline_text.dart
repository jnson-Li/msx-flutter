




import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXMultiUnderlineText extends StatelessWidget {

  MSXMultiUnderlineText({super.key, required this.text, required this.textStyle});

  final String text;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {

      TextPainter textPainter = TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout(maxWidth: constraints.maxWidth);

      final lines = _getTextLines(textPainter, constraints.maxWidth);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: lines.map((line) {
          return Container(
            decoration: BoxDecoration(
              border: RDottedLineBorder(
                dottedLength: 2,
                dottedSpace: 2,
                bottom: BorderSide(
                  color: context.cvColors().textThird,
                ),
              ),
            ),
            child: Text(
              line,
              style: textStyle,
            ),
          );
        }).toList(),
      );
    });
  }

  List<String> _getTextLines(TextPainter textPainter, double maxWidth) {
    List<String> lines = [];
    List<String> words = text.split(' ');
    String currentLine = '';
    words.forEach((e) {
      String testLine = currentLine.isEmpty ? e : '$currentLine $e';
      TextPainter textPainter = TextPainter(
        text: TextSpan(text: testLine, style: textStyle),
        textDirection: TextDirection.ltr,);
      textPainter.layout();
      if (textPainter.width <= maxWidth) {
        currentLine = testLine;
      } else {
        if (currentLine.isNotEmpty) {
          lines.add(currentLine);
          currentLine = e;
        } else {
          lines.add(e);
        }
      }
    });
    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines;
  }


}