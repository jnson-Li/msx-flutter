
import 'package:flutter/cupertino.dart';

///拿到key对应组件的rect，里面有坐标相关的信息
extension MSXGlobalKeyExtension on GlobalKey {
  Rect? get globalPaintBounds {
    final renderObject = currentContext?.findRenderObject();
    final translation = renderObject?.getTransformTo(null).getTranslation();
    if (translation != null && renderObject?.paintBounds != null) {
      final offset = Offset(
        translation.x, translation.y,
      );
      return renderObject!.paintBounds.shift(offset);
    } else {
      return null;
    }
  }
}