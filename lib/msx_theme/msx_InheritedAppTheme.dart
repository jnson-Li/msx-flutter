import 'package:flutter/material.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

class MSXInheritedAppThemeWidget extends InheritedWidget {
  final MSXAppThemeData theme;
  final bool greenUpRedDown;

  final Function changeTheme;
  final ValueChanged<bool> changeUpDownColors;

  final Widget child;

  const MSXInheritedAppThemeWidget({
    Key? key,
    required this.theme,
    required this.greenUpRedDown,
    required this.child,
    required this.changeTheme,
    required this.changeUpDownColors,
  }) : super(key: key, child: child);

  void updateTheme(MSXAppThemeData theme) {
    changeTheme(theme);
  }

  @override
  bool updateShouldNotify(MSXInheritedAppThemeWidget oldWidget) {
    // 明暗色板是共享对象，按偏好值变化通知已挂载的组件。
    return oldWidget.theme != theme || oldWidget.greenUpRedDown != greenUpRedDown;
  }
}

class MSXAppTheme extends StatefulWidget {
  final Widget child;
  MSXAppThemeData theme;
  final bool initialGreenUpRedDown;

  MSXAppTheme({
    super.key,
    required this.child,
    required this.theme,
    this.initialGreenUpRedDown = true,
  });

  @override
  State<MSXAppTheme> createState() => MSX_AppThemeWidgetState();

  static MSXAppThemeData of(BuildContext context) {
    final MSXInheritedAppThemeWidget? inheritedAppThemeWidget =
        context.dependOnInheritedWidgetOfExactType<MSXInheritedAppThemeWidget>();
    return inheritedAppThemeWidget?.theme ?? MSXAppThemeData.light();
  }

  static MSXInheritedAppThemeWidget? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MSXInheritedAppThemeWidget>();
  }

  static bool greenUpRedDownOf(BuildContext context) =>
      maybeOf(context)?.greenUpRedDown ?? true;

  static void updateUpDownColors(BuildContext context, bool greenUpRedDown) {
    context
        .getInheritedWidgetOfExactType<MSXInheritedAppThemeWidget>()
        ?.changeUpDownColors(greenUpRedDown);
  }
}

class MSX_AppThemeWidgetState extends State<MSXAppTheme> {
  late bool _greenUpRedDown;

  @override
  void initState() {
    super.initState();
    _applyUpDownColors(widget.initialGreenUpRedDown);
  }

  void _applyUpDownColors(bool greenUpRedDown) {
    _greenUpRedDown = greenUpRedDown;
    MSXColors.light().changeUpDownColors(greenUpRedDown);
    MSXColors.dark().changeUpDownColors(greenUpRedDown);
  }

  void _updateUpDownColors(bool greenUpRedDown) {
    if (_greenUpRedDown == greenUpRedDown) return;
    setState(() => _applyUpDownColors(greenUpRedDown));
  }

  void _updateTheme(MSXAppThemeData theme) {
    widget.theme = theme;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MSXInheritedAppThemeWidget(
      changeTheme: _updateTheme,
      changeUpDownColors: _updateUpDownColors,
      greenUpRedDown: _greenUpRedDown,
      theme: widget.theme,
      child: widget.child,
    );
  }
}

extension MSXAppThemeExt on BuildContext {
  MSXColors appColors() {
    return MSXAppTheme.of(this).colors;
  }
}
