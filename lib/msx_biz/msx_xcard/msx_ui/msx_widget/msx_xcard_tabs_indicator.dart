import 'package:flutter/material.dart';

class FixedUnderlineTabIndicator extends Decoration {
  final double width;
  final double height;
  final Color color;

  const FixedUnderlineTabIndicator({
    this.width = 16.0,
    this.height = 2.0,
    this.color = Colors.black,
  });

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return _FixedUnderlinePainter(this, onChanged);
  }
}

class _FixedUnderlinePainter extends BoxPainter {
  final FixedUnderlineTabIndicator decoration;

  _FixedUnderlinePainter(this.decoration, VoidCallback? onChanged)
      : super(onChanged);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    assert(configuration.size != null);
    final Rect rect = offset & configuration.size!;
    final Paint paint = Paint()
      ..color = decoration.color
      ..style = PaintingStyle.fill;

    final double x = rect.left + (rect.width - decoration.width) / 2.0;
    // 因为现在 TabBar 在带有 bottom border 的 Container 中，Container 内部可用区域的底部（rect.bottom）正好在边框上方。
    // 因此直接减去 height，就能让指示器严丝合缝地贴在边框上面。
    final double y = rect.bottom - decoration.height;

    canvas.drawRect(
      Rect.fromLTWH(x, y, decoration.width, decoration.height),
      paint,
    );
  }
}
