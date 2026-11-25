

import 'package:flutter/material.dart';


class MSXTabSizeIndicator extends Decoration {

  final double wantWidth;//传入的指示器宽度，默认20


  /// The [borderSide] and [insets] arguments must not be null.
  const MSXTabSizeIndicator({
    this.borderSide = const BorderSide(width: 4.0, color: Color(0xFF2B61FF)),
    this.insets = EdgeInsets.zero,
    this.wantWidth = 22
  }) : assert(borderSide != null),
        assert(insets != null),
        assert(wantWidth != null);

  final BorderSide borderSide;//指示器高度以及颜色 ，默认高度2，颜色蓝

  /// Locates the selected tab's underline relative to the tab's boundary.
  ///
  /// The [TabBar.indicatorSize] property can be used to define the
  /// tab indicator's bounds in terms of its (centered) tab widget with
  /// [TabIndicatorSize.label], or the entire tab with [TabIndicatorSize.tab].
  final EdgeInsetsGeometry? insets;

  @override
  Decoration? lerpFrom(Decoration? a, double t) {
    if (a is UnderlineTabIndicator) {
      return UnderlineTabIndicator(
        borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
        insets: EdgeInsetsGeometry.lerp(a.insets, insets, t)!,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  Decoration? lerpTo(Decoration? b, double t) {
    if (b is MSXTabSizeIndicator) {
      return MSXTabSizeIndicator(
        borderSide: BorderSide.lerp(borderSide, b.borderSide, t),
        insets: EdgeInsetsGeometry.lerp(insets!, b.insets!, t),
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  MSX_MyUnderlinePainter createBoxPainter([ VoidCallback? onChanged ]) {
    return MSX_MyUnderlinePainter(this,wantWidth, onChanged!);
  }
}


class MSX_MyUnderlinePainter extends BoxPainter {
  final double wantWidth;
  MSX_MyUnderlinePainter(this.decoration, this.wantWidth,VoidCallback onChanged)
      : assert(decoration != null),
        super(onChanged);

  final MSXTabSizeIndicator decoration;

  BorderSide get borderSide => decoration.borderSide;
  EdgeInsetsGeometry? get insets => decoration.insets;

  Rect _indicatorRectFor(Rect rect, TextDirection textDirection) {
    assert(rect != null);
    assert(textDirection != null);
    final Rect indicator = insets!.resolve(textDirection).deflateRect(rect);

    //希望的宽度
    // double wantWidth = 20;
    //取中间坐标
    double cw = (indicator.left + indicator.right) / 2;
    return Rect.fromLTWH(cw - wantWidth / 2,
        indicator.bottom - borderSide.width, wantWidth, borderSide.width,
    );
  }

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    assert(configuration != null);
    assert(configuration.size != null);
    final Rect rect = offset & configuration.size!;
    final TextDirection textDirection = configuration.textDirection!;
    final Rect indicator = _indicatorRectFor(rect, textDirection).deflate(borderSide.width / 2.0);
    final Paint paint = borderSide.toPaint()..strokeCap = StrokeCap.square;
    canvas.drawLine(indicator.bottomLeft, indicator.bottomRight, paint);
  }
}