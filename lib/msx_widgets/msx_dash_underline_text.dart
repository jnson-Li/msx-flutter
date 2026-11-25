import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXDashedUnderlineText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Color? dashLineColor;

  const MSXDashedUnderlineText(
      {super.key, required this.text, required this.style, this.dashLineColor});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: MSXDashedUnderlinePainter(text, style, dashLineColor),
      child: Text(
        text,
        style: style.copyWith(color: Colors.transparent),
      ),
    );
  }
}

class MSXDashedUnderlinePainter extends CustomPainter {
  final String text;
  final TextStyle style;
  final Color? dashLineColor;

  MSXDashedUnderlinePainter(this.text, this.style, this.dashLineColor);

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout(minWidth: 0, maxWidth: size.width);
    textPainter.paint(canvas, const Offset(0, 0));

    final textSize = textPainter.size;
    final underlineOffset =
        textPainter.computeDistanceToActualBaseline(TextBaseline.alphabetic) +
            4;

    const dashWidth = 2.0;
    const dashSpace = 2.0;
    double startX = 0;

    final paint = Paint()
      ..color = dashLineColor ?? style.color!
      ..strokeWidth = 1.0;

    while (startX < textSize.width) {
      canvas.drawLine(
        Offset(startX, underlineOffset),
        Offset(
          startX + dashWidth, underlineOffset,
        ),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return false;
  }
}
