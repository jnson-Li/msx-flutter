import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXArrowDialogPainter extends CustomPainter {

  final BuildContext context;

  MSXArrowDialogPainter(this.context);

  @override
  void paint(Canvas canvas, Size size) {
    const double borderRadius = 5; // 圆角半径
    const double triangleWidth = 20; // 三角形宽度
    const double triangleHeight = 10; // 三角形高度

    const double xOffset = 12;
    final Rect rect =
        Rect.fromLTWH(0, 0, size.width, size.height - triangleHeight);

    final RRect roundedRect = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.circular(borderRadius),
      topRight: const Radius.circular(borderRadius),
      bottomLeft: const Radius.circular(borderRadius),
      bottomRight: const Radius.circular(borderRadius),
    );

    final Path path = Path()
      ..addRRect(roundedRect)
      ..moveTo((size.width - triangleWidth - xOffset), 0)
      ..lineTo(size.width - triangleWidth / 2 - xOffset, -triangleHeight)
      ..lineTo((size.width - xOffset), 0)
      ..close();

    final Paint paint = Paint()
      ..color = context.cvColors().bgIconBg
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
