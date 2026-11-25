import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

typedef OnWidgetSizeChange = void Function(Size? size);

class MSXMeasureSizeRenderObject extends RenderProxyBox {
  Size? oldSize;
  final OnWidgetSizeChange onChange;

  MSXMeasureSizeRenderObject(this.onChange);

  @override
  void performLayout() {
    super.performLayout();

    Size? newSize = child?.size;
    if (oldSize == newSize) return;

    oldSize = newSize;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      onChange(newSize);
    },
    );
  }
}

/// 实时监听 child size 变化
class MSXMeasureSize extends SingleChildRenderObjectWidget {
  final OnWidgetSizeChange onChange;

  const MSXMeasureSize({Key? key, required this.onChange, Widget? child})
      : super(key: key, child: child);

  @override
  RenderObject createRenderObject(BuildContext context) {
    return MSXMeasureSizeRenderObject(onChange);
  }
}
