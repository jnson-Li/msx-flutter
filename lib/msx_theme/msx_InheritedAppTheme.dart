import 'package:flutter/material.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

class MSXInheritedAppThemeWidget extends InheritedWidget {
  MSXAppThemeData theme;

  final Function changeTheme;

  final Widget child;

  MSXInheritedAppThemeWidget({
    Key? key,
    required this.theme,
    required this.child,
    required this.changeTheme,
  }) : super(key: key, child: child);

  void updateTheme(MSXAppThemeData theme) {
    changeTheme(theme);
  }

  @override
  bool updateShouldNotify(MSXInheritedAppThemeWidget oldWidget) {
    return oldWidget.theme != theme;
  }
}

class MSXAppTheme extends StatefulWidget {
  final Widget child;
  MSXAppThemeData theme;

  MSXAppTheme({Key? key, required this.child, required this.theme})
      : super(key: key);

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
}

class MSX_AppThemeWidgetState extends State<MSXAppTheme> {
  void _updateTheme(MSXAppThemeData theme) {
    widget.theme = theme;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MSXInheritedAppThemeWidget(
      changeTheme: _updateTheme,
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
