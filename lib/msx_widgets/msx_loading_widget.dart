import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

/// 自定义加载组件
/// 提供多种样式的加载动画
class MSXJCLoadingWidget extends StatelessWidget {
  /// 加载动画类型
  final MSXJCLoadingType type;
  
  /// 加载提示文本
  final String? text;
  
  /// 加载动画颜色
  final Color? color;
  
  /// 加载动画大小
  final double size;
  
  /// 文本样式
  final TextStyle? textStyle;
  
  /// 是否显示遮罩背景
  final bool showMask;
  
  /// 遮罩背景颜色
  final Color? maskColor;

  const MSXJCLoadingWidget({
    Key? key,
    this.type = MSXJCLoadingType.circle,
    this.text,
    this.color,
    this.size = 50.0,
    this.textStyle,
    this.showMask = false,
    this.maskColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 获取主题颜色
    final themeColor = color ?? Theme.of(context).primaryColor;
    
    // 构建加载指示器
    Widget loadingIndicator;
    
    switch (type) {
      case MSXJCLoadingType.circle:
        loadingIndicator = SpinKitCircle(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.wave:
        loadingIndicator = SpinKitWave(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.doubleBounce:
        loadingIndicator = SpinKitDoubleBounce(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.pulse:
        loadingIndicator = SpinKitPulse(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.threeBounce:
        loadingIndicator = SpinKitThreeBounce(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.fadingCircle:
        loadingIndicator = SpinKitFadingCircle(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.chasingDots:
        loadingIndicator = SpinKitChasingDots(
          color: themeColor,
          size: size,
        );
        break;
    }
    
    // 构建加载组件
    Widget loadingWidget = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        loadingIndicator,
        if (text != null && text!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: Text(
              text!,
              style: textStyle ?? TextStyle(
                color: themeColor,
                fontSize: 14.0,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
    
    // 添加容器和背景
    loadingWidget = Container(
      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 32.0),
      decoration: BoxDecoration(
        color: showMask ? Colors.black.withOpacity(0.7) : Colors.transparent,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: loadingWidget,
    );
    
    // 如果有遮罩层，添加居中布局
    if (showMask) {
      return Material(
        type: MaterialType.transparency,
        child: Center(
          child: loadingWidget,
        ),
      );
    }
    
    return loadingWidget;
  }
  
  /// 在Overlay上显示全屏加载
  static OverlayEntry? _overlayEntry;
  
  /// 显示全屏加载
  static void show(
    BuildContext context, {
    MSXJCLoadingType type = MSXJCLoadingType.circle,
    String? text,
    Color? color,
    double size = 50.0,
    TextStyle? textStyle,
    Color? maskColor,
  }) {
    hide();
    
    _overlayEntry = OverlayEntry(
      builder: (context) => MSXJCLoadingWidget(
        type: type,
        text: text,
        color: color,
        size: size,
        textStyle: textStyle,
        showMask: true,
        maskColor: maskColor,
      ),
    );
    
    Overlay.of(context).insert(_overlayEntry!);
  }
  
  /// 隐藏全屏加载
  static void hide() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }
}

/// 加载动画类型
enum MSXJCLoadingType {
  /// 圆形旋转
  circle,
  
  /// 波浪
  wave,
  
  /// 双弹跳
  doubleBounce,
  
  /// 脉冲
  pulse,
  
  /// 三弹跳
  threeBounce,
  
  /// 渐变圆圈
  fadingCircle,
  
  /// 追逐点
  chasingDots,
} 