import 'package:msx/msx_common/msx_common_export.dart';
//jucoin wallet 高粱
class MSXTextHighLight extends StatelessWidget {
  final String text;
  final List<String> keywords; // 要变色的关键词（["Jucoin", "MSXWallet"]）
  final TextStyle normalStyle;
  final TextStyle highlightStyle;

  const MSXTextHighLight({
    required this.text,
    required this.keywords,
    required this.normalStyle,
    required this.highlightStyle
  });

  @override
  Widget build(BuildContext context) {
    final regex = RegExp(
      keywords.map((word) => RegExp.escape(word)).join('|'),
      caseSensitive: false, // 忽略大小写
    );

    final matches = regex.allMatches(text);
    final spans = <TextSpan>[];
    int lastEnd = 0;


    for (final match in matches) {
      if (match.start > lastEnd) {
        spans.add(
          TextSpan(
            text: text.substring(lastEnd, match.start),
            style: normalStyle,
          ),
        );
      }

      spans.add(
        TextSpan(
          text: text.substring(match.start, match.end),
          style: highlightStyle,
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(lastEnd),
          style: normalStyle,
        ),
      );
    }
    return Center(
      child: RichText(
          textAlign: TextAlign.center,
          text: TextSpan(children: spans)),
    );
  }
}