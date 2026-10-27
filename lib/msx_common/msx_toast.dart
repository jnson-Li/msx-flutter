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
    // Positioned 左右各 24px，容器水平 padding 各 16px；错误图标还要占用
    // 32px，文本宽度必须扣除这些固定空间，避免长 URL 撑破 Toast 横向布局。
    final containerWidth = MediaQuery.of(context).size.width - 48;
    final contentWidth = containerWidth - 32;
    final maxWidth = type == XCMToastType.message ? contentWidth : contentWidth - 32;

    final children = <Widget>[];

    if (title != null && title!.isNotEmpty) {
      children.add(
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Text(
            title!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
              fontFamily: "HarmonyOS",
              fontWeight: FontWeight.w500,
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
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
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
          ],
          // 文案使用图标和间距之外的剩余宽度，长文本和大字体自动换行。
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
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
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(8),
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
