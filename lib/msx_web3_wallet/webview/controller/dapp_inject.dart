part of 'dapp_controller.dart';

/// 标签页管理
mixin _DappInject {
  /// 当前处理的链
  Rx<ChainInfo?> injectChainInfo = Rx(null);
  int? injectChainChangeRespId;

  ChainInfo get chainInfo => injectChainInfo.value!;

  InAppWebViewController? get webViewController;

  void changeInjectChain(
    BuildContext context,
    ChainInfo chainInfo, {
    bool needReload = true,
    bool needCache = true,
    int? respId,
  }) {
    injectChainChangeRespId = respId;
    if (needCache) {
      webViewController?.getUrl().then((uri) {
        if (uri != null) {
          MSXWeb3AccountService.ins.storage.encodeInt(getKeyForHost(uri.host), chainInfo.chainId);
        }
      });
    }
    injectChainInfo.value = chainInfo;

    /// 切链重新触发
    injectResetProviderScript(chainInfo);
    if (needReload) {
      // webViewController?.reload();
    }
  }

  ///【新创建】WebView注入链信息
  String getInjectProviderScript() {
    String injectWalletScript = EthereumBridgeJs.getInitProvider();
    return injectWalletScript;
  }

  ///【切链】重新注入新的链信息
  void injectResetProviderScript(ChainInfo chainInfo) async {
    var address = await MSXWeb3AccountService.ins.getAddress();
    webViewController?.let((it) {
      String resetProvider = EthereumBridgeJs.getResetProvider(
        chainInfo: chainInfo,
        respId: injectChainChangeRespId,
        accountAddress: address,
      );
      it.evaluateJavascript(source: resetProvider);
    });
  }

  String getKeyForHost(String host) {
    List<String> list = host.split('.');
    if (list.length <= 2) {
      return 'kUrl_Chain_$host';
    } else {
      return 'kUrl_Chain_${list[list.length - 2]}.${list[list.length - 1]}';
    }
  }

  // 获取该host上次使用的链
  ChainInfo? getChainForHost(String host) {
    int chainId = MSXWeb3AccountService.ins.storage.decodeInt(getKeyForHost(host));
    return MSXChainService.ins.findChainInfoById(chainId: chainId);
  }

  void _initDappBridge(BuildContext context, InAppWebViewController controller) {
    /// 注入钱包的通信方式
    controller.addWebMessageListener(WebMessageListener(
        jsObjectName: '_dapp_',
        onPostMessage: (WebMessage? message, WebUri? sourceOrigin, bool isMainFrame, _) {
          try {
            Map<String, dynamic> data = json.decode(message!.data);
            String handler = data['name'];
            if (handler.startsWith('tron')) {
              TronDappWeb3Bridge.handleMethod(context, controller, data);
            } else if (handler.startsWith('sol')) {
              SolanaDappWeb3Bridge.handleMethod(context, controller, data);
            } else {
              DappWeb3Bridge.handleMethod(context, controller, data);
            }
          } catch (e) {
          }
        }));
  }

  void _initJcBridge(BuildContext context, InAppWebViewController controller) {
    controller.addWebMessageListener(WebMessageListener(
        jsObjectName: '_ju_bridge_',
        onPostMessage: (WebMessage? message, WebUri? sourceOrigin, bool isMainFrame, _) {
          try {
            Map<String, dynamic> data = json.decode(message!.data);
            JcBridge.handleMethod(
              context,
              controller,
              data,
            );
          } catch (e) {
          }
        }));
  }

  Future _initDynamicWalletInfoBridge(BuildContext context, InAppWebViewController controller) async {
    var address = await MSXWeb3AccountService.ins.getAddress();
    var defaultEvmInfo = MSXWeb3AccountService.ins.getCurrentChain();
    controller.addWebMessageListener(WebMessageListener(
        jsObjectName: '_web3_bridge_',
        onPostMessage: (
          WebMessage? message,
          WebUri? sourceOrigin,
          bool isMainFrame,
          PlatformJavaScriptReplyProxy replyProxy,
        ) {
          Map<String, dynamic> map = json.decode(message!.data);
          replyProxy.postMessage(WebMessage(
              data: json.encode({
            'method': map['method'],
            'id': map['id'],
            'object': <String, dynamic>{
              "isDebug": !kReleaseMode,
              "ethereum": {
                "address": address,
                "chainId": defaultEvmInfo.chainId,
                "name": defaultEvmInfo.name,
                "chain": defaultEvmInfo.chain,
                "isMetaMask": true,
              },
            }
          })));
        }));
    SolanaRPCHttpService solanaProvider = MSXOnChainSolana().rpc.rpc as SolanaRPCHttpService;
    controller.addWebMessageListener(WebMessageListener(
      jsObjectName: '_solana_web3_bridge_',
      onPostMessage: (
        WebMessage? message,
        WebUri? sourceOrigin,
        bool isMainFrame,
        PlatformJavaScriptReplyProxy replyProxy,
      ) {
        Map<String, dynamic> map = json.decode(message!.data);
        replyProxy.postMessage(WebMessage(
            data: json.encode({
          'method': map['method'],
          'id': map['id'],
          'object': <String, dynamic>{
            'enableAdapter': true,
            'rpc': solanaProvider.url
          }
        })));
      }));
  }
}
