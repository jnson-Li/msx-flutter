import 'package:msx/msx_common/msx_common_export.dart';

mixin MSXStopPLSettingMixin<T extends StatefulWidget> on State<T> {
  late ScrollController scrollController;
  Rx<double> _totalHeight = Rx(0);
  double _pointerDy = 0;
  Rx<double> currentHeight = Rx(0);

  void onInit() {
    scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _totalHeight.value = MediaQuery.of(context).size.height * 0.85;
      currentHeight.value =  _totalHeight.value;
    });
  }

  Widget animatedContainer({Widget? child}) {
    return Obx(() {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 30),
        height: currentHeight.value,
        child: Listener(
          onPointerMove: (event) {
            // 触摸事件过程 手指一直在屏幕上且发生距离滑动
            if (scrollController.offset != 0) {
              // 只有列表滚动到顶部时才触发下拉动画效果
              return;
            }
            double distance = event.position.dy - _pointerDy;
            if (distance.abs() > 0) {
              // 获取手指滑动的距离，计算弹框实时高度，并发送事件
              double _currentHeight = _totalHeight.value - distance;
              if (_currentHeight > _totalHeight.value) {
                return;
              }
              currentHeight.value = _currentHeight;
            }
          },
          onPointerUp: (event) {
            // 触摸事件结束 手指离开屏幕
            // 这里认为滑动超过一半就认为用户要退出了，值可以根据实际体验修改
            if (currentHeight < (_totalHeight * 0.6)) {
              context.popHybrid();
            } else {
              currentHeight.value = _totalHeight.value;
            }
          },
          onPointerDown: (event) {
            // 触摸事件开始 手指开始接触屏幕
            _pointerDy = event.position.dy + scrollController.offset;
          },
          child: child,
        ),
      );
    });
  }
}
