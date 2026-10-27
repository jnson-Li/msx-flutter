

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/main.dart';

class MSXSpotCustomIndicator extends Decoration {
  final double indWidth;
  final double indHeight;
  final double radius;

  const MSXSpotCustomIndicator(
      {this.indWidth = 16.0, this.indHeight = 3.0, this.radius = 2});

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return MSX_CustomBoxPainter(this, onChanged, indWidth, indHeight, radius);
  }
}

class MSX_CustomBoxPainter extends BoxPainter {
  final MSXSpotCustomIndicator decoration;
  final double indWidth;
  final double indHeight;
  final double radius;

  MSX_CustomBoxPainter(this.decoration, VoidCallback? onChanged, this.indWidth,
      this.indHeight, this.radius)
      : super(onChanged);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    final newOffset = Offset(
        offset.dx + (size.width - indWidth) / 2, size.height - indHeight);
    final Rect rect = newOffset & Size(indWidth, indHeight);
    final Paint paint = Paint();
    BuildContext? context = Global.navigatorKey.currentState?.context;
    paint.color = context?.cvColors().textFirst ?? const Color(0xFF02B7CF);
    paint.style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)), // 圆角半径
      paint,
    );
  }
}
