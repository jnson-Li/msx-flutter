import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/main.dart';

///调整jc 原项目中的下划线游标样式
class MSXWeb3JCCustomIndicator extends Decoration {
  final double indWidth;
  final double indHeight;
  final double radius;

  MSXWeb3JCCustomIndicator(
      {this.indWidth = 16.0, this.indHeight = 3.0, this.radius = 2});

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return MSX_CustomBoxPainter(this, onChanged, indWidth, indHeight, radius);
  }
}

class MSX_CustomBoxPainter extends BoxPainter {
  final MSXWeb3JCCustomIndicator decoration;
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
      offset.dx + (size.width - indWidth) / 2,
      offset.dy + size.height - indHeight,
    );
    final Rect rect = newOffset & Size(indWidth, indHeight);
    final Paint paint = Paint();
    BuildContext? context = Global.navigatorKey.currentState?.context;
    paint.color = context?.cvColors().textFirst ?? const Color(0xFF02B7CF);
    paint.style = PaintingStyle.fill;
    final effectiveRadius = Radius.circular(radius.clamp(0, indHeight / 2));
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, effectiveRadius),
      paint,
    );
  }
}
