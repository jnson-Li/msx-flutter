import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_appbar.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_fail.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_state.dart';

class MSXInitRequest {
  String? title;
  String url;
  MSXInitRequest(this.url, {this.title});
}

class MSXWebViewPage extends StatefulWidget {
  final MSXInitRequest initRequest;

  const MSXWebViewPage({
    Key? key,
    required this.initRequest,
  }) : super(key: key);

  @override
  MSX_DappPageState createState() => MSX_DappPageState();
}

class MSX_DappPageState
    extends MSXBaseState<MSXWebViewPage, MSXWebViewController> {
  @override
  MSXWebViewController? createController() =>
      MSXWebViewController(title: widget.initRequest.title,sourceUrl: widget.initRequest.url);

  @override
  void onReady() {
    final webViewBridge = MSXWebViewBridge(context: context);
    controller.webViewController
        .addJavaScriptObject(webViewBridge);
    controller.webViewController.addJavaScriptChannel("jc_h5",
        onMessageReceived: (message) {
          webViewBridge.handleOldVersionJs(message.message);
    });
    controller.webViewController
        .setBackgroundColor(context.cvColors().bgFirst);
    controller.loadUrl(widget.initRequest.url);
    super.onReady();
  }

  @override
  void onClose() {
    super.onClose();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXWebViewAppBar(
      onClose: _onClose,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (wantKeepAlive) {
      super.build(context);
    }
    return Scaffold(
      body: Obx(() => SafeArea(
            top: false,
            bottom:
                Platform.isAndroid && hasVirtualNavigationBar(context) ? true : false,
            left: controller.safeArea.value,
            right: controller.safeArea.value,
            child: buildBody(context),
          )),
      appBar: buildAppBar(context),
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: buildBottomNavigationBar(context),
    );
  }

  bool hasVirtualNavigationBar(BuildContext context) {

    final mediaQuery = MediaQuery.of(context);
    // 排除键盘弹起的情况
    if (mediaQuery.viewInsets.bottom > 0) {
      return false;
    }
    return mediaQuery.padding.bottom > 0;
  }

  @override
  Widget buildBody(BuildContext context) {
    var url = widget.initRequest.url;
    return Obx(() {
      bool isOffstage = !controller.isBadWebUrl();
      return PopScope(
          canPop: controller.canBack.value,
          onPopInvokedWithResult: (didPop, result) {
            controller.webViewController.goBack();
            controller.needFullScreen.value = false;
            controller.needHideNav.value =
                controller.forceHideNav ?? false;
            controller.safeArea.value = false;
          },
          child: Stack(
            children: [
              MSXWebView(initUri: url),
              _buildLoadProgressUI(),
              Offstage(offstage: isOffstage, child: MSXWebViewFail())
            ],
          ));
    });
  }

  /// 网页加载进度条
  Widget _buildLoadProgressUI() {
    return Obx(() {
      var progress = controller.loadProgress.value;
      return AnimatedOpacity(
        curve: Curves.easeOut,
        opacity: progress == 100 ? 0 : 1.0,
        duration: progress == 100 ? 400.milliseconds : 0.milliseconds,
        child: Container(
          color: context.cvColors().main,
          height: 2,
          width: MediaQuery.of(context).size.width * (progress / 100.0),
        ),
      );
    });
  }

  _onClose() async {
    context.pop();
  }
}
