import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

extension MSXRTLWidget on Widget {
  Widget toRtl(BuildContext context) {
    bool isRtl = Directionality.of(context) == TextDirection.rtl;
    if (isRtl) {
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()..scale(-1.0, 1.0), // 垂直翻转
        child: this,
      );
    } else {
      return this;
    }
  }
}

