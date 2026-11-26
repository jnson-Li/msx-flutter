import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:keyboard_actions/external/platform_check/platform_check.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_device_info_util.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';

class MSXCommonKeyBoardActionWidget extends StatefulWidget {
  final FocusNode focusNode;
  final Widget widget;
  final TapOutsideBehavior behavior;
  final String? centerButtonTitle;
  final String? leftButtonTitle;
  final Function()? finishClickCallback;

  const MSXCommonKeyBoardActionWidget(
    this.focusNode,
    this.widget, {
    super.key,
    this.behavior = TapOutsideBehavior.none,
    this.centerButtonTitle,
    this.leftButtonTitle,
    this.finishClickCallback,
  });

  @override
  State<MSXCommonKeyBoardActionWidget> createState() =>
      _MSXCommonKeyBoardActionWidgetState();
}

class _MSXCommonKeyBoardActionWidgetState
    extends State<MSXCommonKeyBoardActionWidget> {
  final _overlay = OverlayPortalController();

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_updateOverlay);
    _updateOverlay();
  }

  @override
  void didUpdateWidget(covariant MSXCommonKeyBoardActionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      oldWidget.focusNode.removeListener(_updateOverlay);
      widget.focusNode.addListener(_updateOverlay);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _updateOverlay();
      });
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_updateOverlay);
    super.dispose();
  }

  void _updateOverlay() {
    final shouldShow = widget.focusNode.hasFocus;
    if (shouldShow && !_overlay.isShowing) {
      _overlay.show();
    } else if (!shouldShow && _overlay.isShowing) {
      _overlay.hide();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return widget.widget;
    }

    return OverlayPortal(
      controller: _overlay,
      // 工具栏跟随键盘占用的窗口，页面或分栏里的 Overlay 可能比窗口窄。
      overlayLocation: OverlayChildLocation.rootOverlay,
      overlayChildBuilder: (context) => MediaQuery.fromView(
        // Scaffold 可能已消费输入框周围的 inset，工具栏使用当前窗口的原始值。
        view: View.of(context),
        child: Builder(builder: _buildOverlay),
      ),
      child: widget.widget,
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    if (keyboardInset <= 0 || !widget.focusNode.hasFocus) {
      return const SizedBox.shrink();
    }

    final roundedKeyboard = PlatformCheck.isIOS26OrAbove;
    final deviceInfo = MSXDeviceInfoUtil().deviceInfo;
    final isDuo =
        deviceInfo is IosDeviceInfo && deviceInfo.utsname.machine == 'iPhone19,4';
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.behavior != TapOutsideBehavior.none)
          Listener(
            behavior: widget.behavior == TapOutsideBehavior.translucentDismiss
                ? HitTestBehavior.translucent
                : HitTestBehavior.opaque,
            onPointerDown: (_) => widget.focusNode.unfocus(),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: keyboardInset + (roundedKeyboard ? 8 : 0),
          child: Material(
            color: context.cvColors().bgThird,
            elevation: 20,
            borderRadius: roundedKeyboard ? BorderRadius.circular(20) : null,
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              // Duo 的侧边区域在顶部，保留工具栏右缘间距；其他机型横屏仍避让侧边。
              right: !isDuo &&
                  MediaQuery.orientationOf(context) == Orientation.landscape,
              bottom: false,
              child: SizedBox(height: 45, child: _buildToolbar(context)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToolbar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: MSXUIConstants.px_0_5),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(
                left: MSXUIConstants.commonPageMargin,
              ),
              child: Text(
                widget.leftButtonTitle ?? '',
                style: context.font12(),
              ),
            ),
          ),
          Expanded(
            child: Text(
              widget.centerButtonTitle ?? '',
              textAlign: TextAlign.center,
              style: context.font12(),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () {
                  widget.finishClickCallback?.call();
                  widget.focusNode.unfocus();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MSXUIConstants.commonPageMargin,
                    vertical: MSXUIConstants.px_8,
                  ),
                  child: Text(
                    context.l10n().finish,
                    style: context.cvColors().textFirst.s14W400,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
