import 'package:flutter/material.dart';
import 'package:getwidget/getwidget.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_loading_widget.dart';

/// Switch 尺寸档位，对应设计稿 Size=9 / 16 / 24
///
/// 以 24px 为默认测量对象：容器 40×24，圆形滑块 20×20，轨道内边距 2。
enum MSXSwitchSize {
  s9(MSXUIConstants.px_16, MSXUIConstants.px_9, 7.4, 0.8, 5),
  s16(
    MSXUIConstants.px_28,
    MSXUIConstants.px_16,
    MSXUIConstants.px_13,
    MSXUIConstants.px_1_5,
    MSXUIConstants.px_10,
  ),
  s24(
    MSXUIConstants.px_40,
    MSXUIConstants.px_24,
    MSXUIConstants.px_20,
    MSXUIConstants.px_2,
    MSXUIConstants.px_14,
  );

  const MSXSwitchSize(
    this.width,
    this.height,
    this.thumbSize,
    this.padding,
    this.loadingSize,
  );

  /// 轨道宽度
  final double width;

  /// 轨道高度
  final double height;

  /// 圆形滑块直径
  final double thumbSize;

  /// 轨道与滑块之间的内边距
  final double padding;

  /// 圆形滑块内 Loading 直径
  final double loadingSize;
}

/// 由 value / enabled 推导出的轨道、滑块和 Loading 颜色，供组件渲染与单测共用
class MSXSwitchVisual {
  const MSXSwitchVisual({
    required this.trackColor,
    required this.thumbColor,
    required this.loadingColor,
  });

  final Color trackColor;
  final Color thumbColor;
  final Color loadingColor;

  /// Loading 不改变开/关底色；禁用才使用 disable token
  static MSXSwitchVisual resolve({
    required MSXColors colors,
    required bool value,
    required bool enabled,
    Color? activeColor,
    Color? inactiveColor,
    Color? toggleColor,
  }) {
    final Color trackColor;
    final Color thumbColor;
    if (!enabled) {
      trackColor = colors.switchBgDisable;
      thumbColor = toggleColor ?? colors.switchDisable;
    } else if (value) {
      trackColor = activeColor ?? colors.switchBgOn;
      thumbColor = toggleColor ?? colors.switchOn;
    } else {
      trackColor = inactiveColor ?? colors.switchBgOff;
      thumbColor = toggleColor ?? colors.switchOff;
    }

    // 滑块偏亮时用深色圆弧，偏暗时用浅色圆弧，保证 Loading 在两种主题下都可见
    final loadingColor = thumbColor.computeLuminance() > 0.5
        ? MSXJCBaseColor.gray16
        : MSXJCBaseColor.gray1;
    return MSXSwitchVisual(
      trackColor: trackColor,
      thumbColor: thumbColor,
      loadingColor: loadingColor,
    );
  }
}

/// 设计系统 Switch：即时生效的二元开关
///
/// 支持 Active / Inactive × Enabled / Disabled × Loading，以及 9 / 16 / 24 三种尺寸。
/// 圆形滑块可展示 Loading、图标或图片；Loading 期间不响应点击，由业务传入真实 loading 状态。
class MSXJCSwitch extends StatelessWidget {
  const MSXJCSwitch({
    super.key,
    required this.value,
    required this.onToggle,
    this.enabled = true,
    this.loading = false,
    this.size = MSXSwitchSize.s24,
    this.thumbIcon,
    this.thumbImage,
    this.toggleColor,
    this.activeColor,
    this.inactiveColor,
  });

  /// 是否开启
  final bool value;

  /// 切换回调；[enabled]=false 或 [loading]=true 时不触发
  final ValueChanged<bool> onToggle;

  /// 是否可交互
  final bool enabled;

  /// 圆形滑块是否展示 Loading，同步期间应使用该状态而不是叠加载入层
  final bool loading;

  /// 尺寸档位，默认 24px
  final MSXSwitchSize size;

  /// 圆形滑块内的图标，通常为 [Icon] 或 [SvgPicture]
  final Widget? thumbIcon;

  /// 圆形滑块内的图片，按圆形裁剪铺满
  final ImageProvider? thumbImage;

  /// 圆形滑块颜色覆盖
  final Color? toggleColor;

  /// 开启态轨道颜色覆盖
  final Color? activeColor;

  /// 关闭态轨道颜色覆盖
  final Color? inactiveColor;

  bool get _canTap => enabled && !loading;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXSwitchVisual.resolve(
      colors: colors,
      value: value,
      enabled: enabled,
      activeColor: activeColor,
      inactiveColor: inactiveColor,
      toggleColor: toggleColor,
    );

    return Semantics(
      toggled: value,
      enabled: _canTap,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _canTap ? () => onToggle(!value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: size.width,
          height: size.height,
          padding: EdgeInsets.all(size.padding),
          decoration: BoxDecoration(
            color: visual.trackColor,
            borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
          ),
          // 圆形滑块在轨道内左右滑动，开启靠右、关闭靠左
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: _SwitchThumb(
              size: size,
              color: visual.thumbColor,
              loadingColor: visual.loadingColor,
              loading: loading,
              icon: thumbIcon,
              image: thumbImage,
            ),
          ),
        ),
      ),
    );
  }
}

/// 圆形滑块：纯色底 + 可选 Loading / 图标 / 图片
class _SwitchThumb extends StatelessWidget {
  const _SwitchThumb({
    required this.size,
    required this.color,
    required this.loadingColor,
    required this.loading,
    this.icon,
    this.image,
  });

  final MSXSwitchSize size;
  final Color color;
  final Color loadingColor;
  final bool loading;
  final Widget? icon;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size.thumbSize,
      height: size.thumbSize,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: _content(),
    );
  }

  /// Loading 优先于图标和图片，避免同步期间仍展示旧内容
  Widget? _content() {
    if (loading) {
      return MSXJCLoadingWidget(
        type: MSXJCLoadingType.circleArc,
        size: size.loadingSize,
        color: loadingColor,
      );
    }
    if (icon != null) {
      return Padding(
        padding: EdgeInsets.all(size.thumbSize * 0.15),
        child: FittedBox(fit: BoxFit.contain, child: icon),
      );
    }
    if (image != null) {
      return Image(
        image: image!,
        width: size.thumbSize,
        height: size.thumbSize,
        fit: BoxFit.cover,
      );
    }
    return null;
  }
}

class MSXToggleController extends ChangeNotifier {
  var isOn = false;

  changeValue(bool isOn) {
    this.isOn = isOn;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
    isOn = false;
  }
}

class MSXJCToggle extends StatefulWidget {
  final ValueChanged<bool?> onChanged;
  final bool value;
  final MSXToggleController? controller;
  final bool canTap;
  final Color? enabledTrackColor;
  const MSXJCToggle({
    Key? key,
    this.canTap = true,
    required this.onChanged,
    required this.value,
    this.controller,
    this.enabledTrackColor,
  }) : super(key: key);

  @override
  State<MSXJCToggle> createState() => MSX_JCToggleState();
}

class MSX_JCToggleState extends State<MSXJCToggle> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 0.0),
      child: MSXGFToggle(
        onChanged: widget.onChanged,
        value: widget.value,
        canTap: widget.canTap,
        controller: widget.controller,
        duration: const Duration(milliseconds: 200),
        enabledTrackColor:
            widget.enabledTrackColor ?? context.cvColors().textFirst,
        enabledThumbColor: context.cvColors().textFirstWhiteBlack,
        disabledTrackColor: context.cvColors().buttonDisabledColor,
        disabledThumbColor: context.cvColors().textFirstWhiteBlack,
        type: GFToggleType.ios,
      ),
    );
  }
}

/// A toggle button allows the user to change a setting between two states.
///
/// The state of each button is controlled by isSelected, which is a list of bools that determine
/// if a button is in an unselected or selected state. They are both
/// correlated by their index in the list. The length of isSelected has to
/// match the length of the children list.
///
/// ## Customizing toggle buttons
/// Each toggle's behavior can be configured by the onPressed callback, which
/// can update the isSelected list however it wants to.
class MSXGFToggle extends StatefulWidget {
  /// Creates toggle button to switch between states onChanged.
  const MSXGFToggle(
      {Key? key,
      required this.onChanged,
      required this.value,
      this.enabledText,
      this.disabledText,
      this.enabledTextStyle,
      this.enabledThumbColor,
      this.enabledTrackColor,
      this.disabledTextStyle,
      this.disabledTrackColor,
      this.disabledThumbColor,
      this.type,
      this.boxShape,
      this.borderRadius,
      this.controller,
      required this.canTap,
      this.duration = const Duration(milliseconds: 400)})
      : super(key: key);

  final MSXToggleController? controller;

  //是否可点击
  final bool canTap;

  ///type [String] used to add custom text i.e, ON,ENABLE
  ///please add only 4 character in this string.
  final String? enabledText;

  ///type [String] used to add custom text i.e, ON,DISABLE
  ///please add only 4 character in this string.
  final String? disabledText;

  ///type of [TextStyle] used to define the style properties of the enabled text
  final TextStyle? enabledTextStyle;

  ///type of [TextStyle] used to define the style peoperties of the disabled text
  final TextStyle? disabledTextStyle;

  ///type of [Color] used for the active thumb color
  final Color? enabledThumbColor;

  ///type of [Color] used for the inactive thumb color
  final Color? disabledThumbColor;

  ///type of [Color] used for the active track color
  final Color? enabledTrackColor;

  ///type of [Color] used for the inactive thumb color
  final Color? disabledTrackColor;

  ///type of [BoxShape] used to define shapes i.e, Circle , Rectangle
  final BoxShape? boxShape;

  ///type of [BorderRadius] used to define the radius of the Container
  final BorderRadius? borderRadius;

  ///type of animation [Duration] called when the switch animates during the specific duration
  final Duration duration;

  /// Button type of [GFToggleType] i.e, android, ios, custom, sqaure
  final GFToggleType? type;

  /// This property must not be null. Used to set the current state of toggle
  final bool value;

  /// Called when the user toggles the switch on or off.
  final ValueChanged<bool?> onChanged;

  @override
  MSX_GFToggleState createState() => MSX_GFToggleState();
}

class MSX_GFToggleState extends State<MSXGFToggle>
    with TickerProviderStateMixin {
  AnimationController? animationController;
  Animation<double>? animation;
  late AnimationController controller;
  late Animation<Offset> offset;
  late bool isOn;

  @override
  void initState() {
    isOn = widget.value;
    controller = AnimationController(duration: widget.duration, vsync: this);
    offset = (isOn
            ? Tween<Offset>(
                begin: const Offset(0.75, 0),
                end: Offset.zero,
              )
            : Tween<Offset>(
                begin: Offset.zero,
                end: const Offset(0.75, 0),
              ))
        .animate(controller);
    super.initState();
    widget.controller?.addListener(() {
      if (widget.controller!.isOn != isOn) {
        changeStatus(widget.controller!.isOn);
      }
    });
  }

  @override
  void didUpdateWidget(covariant MSXGFToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != isOn) {
      isOn = widget.value;
    }
  }

  @override
  void dispose() {
    animationController?.dispose();
    controller.dispose();
    super.dispose();
  }

  void changeStatus(bool onBool) {
    if (widget.canTap) {
      setState(() {
        isOn = onBool;
      });
      switch (controller.status) {
        case AnimationStatus.dismissed:
          controller.forward();
          break;
        case AnimationStatus.completed:
          controller.reverse();
          break;
        default:
      }
    }
    widget.onChanged(onBool);
  }

  void onStatusChange() {
    if (widget.canTap) {
      setState(() {
        isOn = !isOn;
      });
      switch (controller.status) {
        case AnimationStatus.dismissed:
          controller.forward();
          break;
        case AnimationStatus.completed:
          controller.reverse();
          break;
        default:
      }
    }
    widget.onChanged(isOn);
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: <Widget>[
          SizedBox(
            height: widget.type == GFToggleType.android ? 25 : 30,
            width: widget.type == GFToggleType.android ? 40 : 44,
          ),
          Positioned(
            top: 5,
            child: InkWell(
              borderRadius: widget.type == GFToggleType.square
                  ? const BorderRadius.all(Radius.circular(0))
                  : widget.borderRadius ??
                      const BorderRadius.all(Radius.circular(20)),
              onTap: onStatusChange,
              child: Container(
                width: widget.type == GFToggleType.ios ? 44 : 46,
                height: widget.type == GFToggleType.ios ? 25 : 18,
                decoration: BoxDecoration(
                    color: isOn
                        ? widget.enabledTrackColor ?? Colors.lightGreen
                        : widget.disabledTrackColor ?? Colors.grey,
                    borderRadius: widget.type == GFToggleType.square
                        ? const BorderRadius.all(Radius.circular(0))
                        : widget.borderRadius ??
                            const BorderRadius.all(Radius.circular(20))),
                child: Padding(
                  padding: widget.type == GFToggleType.ios
                      ? const EdgeInsets.only(left: 3.5, right: 3.5, top: 5.4)
                      : const EdgeInsets.only(left: 7, right: 7, top: 3),
                  child: isOn
                      ? Text(
                          (widget.enabledText != null &&
                                      widget.enabledText!.length > 4
                                  ? widget.enabledText?.substring(0, 4)
                                  : widget.enabledText) ??
                              (widget.type == GFToggleType.custom ? 'ON' : ''),
                          style: widget.enabledTextStyle ??
                              (widget.type == GFToggleType.ios
                                  ? const TextStyle(
                                      color: Colors.white, fontSize: 12)
                                  : const TextStyle(
                                      color: Colors.white, fontSize: 8)),
                        )
                      : Text(
                          (widget.disabledText != null &&
                                      widget.disabledText!.length > 4
                                  ? widget.disabledText?.substring(0, 4)
                                  : widget.disabledText) ??
                              (widget.type == GFToggleType.custom ? 'OFF' : ''),
                          textAlign: TextAlign.end,
                          style: widget.disabledTextStyle ??
                              (widget.type == GFToggleType.ios
                                  ? const TextStyle(
                                      color: Colors.white, fontSize: 12)
                                  : const TextStyle(
                                      color: Colors.white, fontSize: 8)),
                        ),
                ),
              ),
            ),
          ),
          Positioned(
            top: widget.type == GFToggleType.ios ? 6.5 : 3,
            left: widget.type == GFToggleType.ios ? 3 : 0,
            child: InkWell(
              onTap: onStatusChange,
              child: SlideTransition(
                position: offset,
                child: Container(
                  padding: const EdgeInsets.only(left: 20),
                  height: 22,
                  width: 22,
                  decoration: BoxDecoration(
                    shape: widget.type == GFToggleType.square
                        ? BoxShape.rectangle
                        : widget.boxShape ?? BoxShape.circle,
                    color: isOn
                        ? widget.enabledThumbColor ?? Colors.white
                        : widget.disabledThumbColor ?? Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 6,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
}
