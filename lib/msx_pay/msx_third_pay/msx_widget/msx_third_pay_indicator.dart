import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXThirdPayIndicator extends Decoration {
  final double indWidth;
  final double indHeight;
  final double radius;
  final Color indColor;

  const MSXThirdPayIndicator(
      {required this.indWidth,
      required this.indHeight,
      required this.radius,
      required this.indColor});

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return MSX_CustomBoxPainter(
        this, onChanged, indWidth, indHeight, radius, indColor);
  }
}

class MSX_CustomBoxPainter extends BoxPainter {
  final MSXThirdPayIndicator decoration;
  final double indWidth;
  final double indHeight;
  final double radius;
  final Color indColor;

  MSX_CustomBoxPainter(this.decoration, VoidCallback? onChanged, this.indWidth,
      this.indHeight, this.radius, this.indColor)
      : super(onChanged);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    final newOffset = Offset(
        offset.dx + (size.width - indWidth) / 2, size.height - indHeight);
    final Rect rect = newOffset & Size(indWidth, indHeight);
    final Paint paint = Paint();
    paint.color = indColor;
    paint.style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)), // 圆角半径
      paint,
    );
  }
}
