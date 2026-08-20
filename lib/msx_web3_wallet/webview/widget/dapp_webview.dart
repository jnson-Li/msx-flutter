import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

class DappWebView extends StatelessWidget with _RequestUrl, _PermissionRequest, _GeolocationPermissions {
  /// settings
  final InAppWebViewSettings settings = InAppWebViewSettings(
    isInspectable: kDebugMode,
    mediaPlaybackRequiresUserGesture: false,
    allowsInlineMediaPlayback: true,
    iframeAllow: "camera; microphone",
    iframeAllowFullscreen: true,
    useHybridComposition: true,
    allowFileAccessFromFileURLs: true,
    allowUniversalAccessFromFileURLs: true,
  );

  final WebUri? initUri;

  DappWebView({super.key, this.initUri});

  final dapp = Get.find<DappController>();

  @override
  Widget build(BuildContext context) {
    
    return FutureBuilder<List<String>>(
        // future: rootBundle.loadString(MsximageAsset.assetJsMsxWeb3JcDappMin),
        future: _loadDappJsSdk(),
        builder: (ctx, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          String injectWalletScript = dapp.getInjectProviderScript();
          return InAppWebView(
            initialUserScripts: UnmodifiableListView<UserScript>([
              ...snapshot.data!.map(((code) => UserScript(source: code, injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START))),
              // UserScript(source: snapshot.data!, injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START),
              UserScript(source: injectWalletScript, injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START),
            ]),
            initialSettings: settings,
            onWebViewCreated: (controller) {
              _onWebViewCreated(controller, context);
            },
            onLoadStart: _onLoadStart,
            onLoadStop: _onLoadStop,
            onReceivedError: _onReceivedError,
            onProgressChanged: _onProgressChanged,
            shouldOverrideUrlLoading: dapp.shouldOverrideUrlLoading,
            onPageCommitVisible: _onPageCommitVisible,
            onConsoleMessage: _onConsoleMessage,
            onGeolocationPermissionsShowPrompt: onGeolocationPermissionsShowPrompt,
            onGeolocationPermissionsHidePrompt: onGeolocationPermissionsHidePrompt,
            onPermissionRequest: onPermissionRequest,
          );
        });
  }

  Future<List<String>> _loadDappJsSdk() async {
    List<String> files = [MsximageAsset.assetJsMsxWeb3JcDappMin,MsximageAsset.assetJsMsxWeb3JcDappTronweb];
    final results = await Future.wait(
      files.map((path) => rootBundle.loadString(path)),
    );
    return results;
  }

  _onWebViewCreated(InAppWebViewController controller, BuildContext context) {
    dapp.initWebView(context, controller, initUri);
  }

  _onConsoleMessage(InAppWebViewController controller, ConsoleMessage message) {

  }
}

/// webview 请求状态回调
mixin _RequestUrl {
  DappController get dapp => (this as DappWebView).dapp;

  _onPageCommitVisible(InAppWebViewController controller, WebUri? uri) {
    dapp.currentVisibleUri.value = uri;
  }

  _onLoadStart(InAppWebViewController controller, WebUri? uri) {
    dapp.currentProcessUri.value = uri;
    dapp.preProcessUri.value = null;
    dapp.currentProcessUriRespError.value = null;
  }

  _onLoadStop(InAppWebViewController controller, WebUri? uri) {
  }

  _onReceivedError(InAppWebViewController controller, WebResourceRequest request, WebResourceError error) {
    if (request.isForMainFrame == true) {
      dapp.currentProcessUriRespError.value = error;
      if (dapp.isBadWebUrl()) {
        dapp.overrideErrorUI();
      }
    }
  }

  _onProgressChanged(controller, progress) {
    dapp.loadProgress.value = progress;
  }
}

/// 定位相关
mixin _GeolocationPermissions {
  Future<GeolocationPermissionShowPromptResponse?> onGeolocationPermissionsShowPrompt(
      InAppWebViewController controller, String origin) async {
    await Permission.location.request();
    return GeolocationPermissionShowPromptResponse(allow: true, origin: origin);
  }

  void onGeolocationPermissionsHidePrompt(InAppWebViewController controller) {}
}

mixin _PermissionRequest {
  Future<PermissionResponse?> onPermissionRequest(InAppWebViewController controller, PermissionRequest request) async {
    return PermissionResponse(resources: request.resources, action: PermissionResponseAction.GRANT);
  }
}
