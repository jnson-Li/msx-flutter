import 'package:dsbridge_flutter/dsbridge_flutter.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:get/get.dart';

class MSXWebView extends StatelessWidget {
  final String? initUri;

  MSXWebView({super.key, this.initUri});

  final controller = Get.find<MSXWebViewController>();

  @override
  Widget build(BuildContext context) {
    return DWebViewWidget(
      controller: controller.webViewController,
    );
  }
}
