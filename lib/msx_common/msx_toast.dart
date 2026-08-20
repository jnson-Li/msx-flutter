import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/generated/jc_assets.dart';
import '../main.dart';

enum XCMToastType {
  message(0),
  success(1),
  error(2),
  warning(3);

  const XCMToastType(this.value);

  final int value;

  String? getIconPath() {
    switch (this) {
      case XCMToastType.message:
        return null;
      case XCMToastType.success:
        return MsximageAsset.assetSvgMsxIconsToastSuccess;
      case XCMToastType.error:
        return MsximageAsset.assetSvgMsxIconsToastError;
      case XCMToastType.warning:
        return MsximageAsset.assetSvgMsxIconsToastWarning;
    }
  }
}

class XCMToast {
  static OverlayEntry? _currentEntry;

  static void _show(
      BuildContext context, {
        required XCMToastType type,
        String? title,
        String? subtitle,
      }) {
    _currentEntry?.remove();
    _currentEntry = null;

    final overlay = Overlay.of(context);

    _currentEntry = OverlayEntry(
      builder: (_) {
        return _XCMToastView(
          type: type,
          title: title,
          subtitle: subtitle,
        );
      },
    );

    overlay.insert(_currentEntry!);

    Future.delayed(const Duration(seconds: 2), () {
      _currentEntry?.remove();
      _currentEntry = null;
    });
  }

  static void message(String? text, {String? subtitle}) {
    final context = Global.navigatorKey.currentState?.context;
    if (context == null) return;

    _show(
      context,
      type: XCMToastType.message,
      title: text,
      subtitle: subtitle,
    );
  }

  static void success(String? text, {String? subtitle}) {
    final context = Global.navigatorKey.currentState?.context;
    if (context == null) return;

    _show(
      context,
      type: XCMToastType.success,
      title: text,
      subtitle: subtitle,
    );
  }

  static void error(String? text, {String? subtitle}) {
    final context = Global.navigatorKey.currentState?.context;
    if (context == null) return;

    _show(
      context,
      type: XCMToastType.error,
      title: text,
      subtitle: subtitle,
    );
  }

  static void warning(String? text, {String? subtitle}) {
    final context = Global.navigatorKey.currentState?.context;
    if (context == null) return;

    _show(
      context,
      type: XCMToastType.warning,
      title: text,
      subtitle: subtitle,
    );
  }
}

class _XCMToastView extends StatelessWidget {
  final XCMToastType type;
  final String? title;
  final String? subtitle;

  const _XCMToastView({
    required this.type,
    this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.of(context).size.width - 80;

    final children = <Widget>[];

    if (title != null && title!.isNotEmpty) {
      children.add(
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Text(
            title!,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
              fontFamily: "HarmonyOS",
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    if (subtitle != null && subtitle!.isNotEmpty) {
      children.add(const SizedBox(height: 4));
      children.add(
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF999999),
              fontFamily: "HarmonyOS",
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      );
    }

    Widget content;

    final icon = type.getIconPath();

    if (type == XCMToastType.message) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      );
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            SvgPicture.asset(
              icon,
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 8),
          ],
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ],
      );
    }

    return SafeArea(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            Positioned(
              top: 50,
              left: 24,
              right: 24,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: content,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
