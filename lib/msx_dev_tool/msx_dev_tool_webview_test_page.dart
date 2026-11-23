import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_appbar.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// 独立的调试容器，导航控件的样式在打开时确定，由 App 持有。
class MSXDevToolWebViewTestPage extends StatefulWidget {
  const MSXDevToolWebViewTestPage({
    super.key,
    required this.uri,
    required this.showAppBar,
  });

  final Uri uri;
  final bool showAppBar;

  @override
  State<MSXDevToolWebViewTestPage> createState() =>
      _MSXDevToolWebViewTestPageState();
}

class _MSXDevToolWebViewTestPageState extends State<MSXDevToolWebViewTestPage> {
  static final _celebrityPagePath = RegExp(
    r'^/(?:[^/]+/)?market/(?:chance-list|chance-details/[0-9]+)/?$',
  );

  late final WebViewController _controller;
  late final bool _isDarkOnlyPage = isDarkOnlyWebViewUrl(widget.uri.toString());
  late String _currentPath = widget.uri.path;
  String? _title;
  int _progress = 0;
  int _navigation = 0;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    unawaited(_load());
  }

  // 先安装调试页自己的导航回调，再加载输入的网址。
  Future<void> _load() async {
    setState(() {
      _navigation++;
      _progress = 0;
      _loadFailed = false;
      _currentPath = widget.uri.path;
    });
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      if (!mounted) return;
      await _controller.setNavigationDelegate(NavigationDelegate(
        onPageStarted: (url) {
          if (!mounted) return;
          setState(() {
            _navigation++;
            _progress = 0;
            _loadFailed = false;
            _currentPath = Uri.tryParse(url)?.path ?? '';
          });
        },
        onPageFinished: _onPageFinished,
        onProgress: (progress) {
          if (mounted) setState(() => _progress = progress);
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true) _showLoadFailure();
        },
      ));
      if (!mounted) return;
      await _controller.setUserAgent(MSXAppInfoManager().appInfo?.userAgent);
      if (!mounted) return;
      await _controller.loadRequest(widget.uri);
    } on Exception {
      _showLoadFailure();
    }
  }

  void _close() => Navigator.of(context).pop();

  void _showLoadFailure() {
    if (mounted) setState(() => _loadFailed = true);
  }

  Future<void> _onPageFinished(String url) async {
    if (!mounted) return;
    setState(() => _progress = 100);
    if (!widget.showAppBar || _loadFailed) return;
    final navigation = _navigation;
    try {
      if (await _controller.currentUrl() != url || !mounted) return;
      final title = await _controller.getTitle();
      if (!mounted || _loadFailed || navigation != _navigation) return;
      setState(() => _title = title);
    } on Exception catch (error) {
      debugPrint('Debug WebView title lookup failed: ${error.runtimeType}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Lt.of(context);
    return Scaffold(
      appBar: widget.showAppBar
          ? MSXJCAppBar(
              title: _title ?? widget.uri.host,
              onWillPop: () {
                _close();
                return false;
              },
            )
          : null,
      // 关闭按钮位于网页和加载状态之上，始终为 App 保留一个退出入口。
      body: SafeArea(
        top: !widget.showAppBar,
        child: Stack(
          fit: StackFit.expand,
          children: [
            WebViewWidget(controller: _controller),
            if (_loadFailed)
              ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(l10n.webview_load_fail),
                    TextButton(onPressed: _load, child: Text(l10n.auth_retry)),
                  ],
                ),
              )
            else if (_progress < 100)
              Positioned(
                top: widget.showAppBar ? 0 : 44,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(value: _progress / 100),
              ),
            if (!widget.showAppBar) _buildFixedCloseButton(context),
          ],
        ),
      ),
    );
  }

  // 与通用 WebView 的隐藏导航模式对齐，名人持仓使用网页返回箭头的专用位置。
  Widget _buildFixedCloseButton(BuildContext context) {
    final matchH5Back = _celebrityPagePath.hasMatch(_currentPath);
    final colors = _isDarkOnlyPage ? MSXColors.dark() : context.cvColors();
    return Positioned(
      top: matchH5Back ? 1.5 : 0,
      left: 0,
      child: SafeArea(
        top: false,
        bottom: false,
        right: false,
        minimum: EdgeInsets.only(left: matchH5Back ? 10 : 3),
        child: Material(
          type: _loadFailed ? MaterialType.canvas : MaterialType.transparency,
          color: _loadFailed ? colors.bgFirst : null,
          child: MSXWebViewCloseButton(
            key: const Key('msx-dev-tool-webview-close'),
            useBackIcon: true,
            matchH5BackIcon: matchH5Back,
            color: colors.textFirst,
            onPressed: _close,
          ),
        ),
      ),
    );
  }
}
