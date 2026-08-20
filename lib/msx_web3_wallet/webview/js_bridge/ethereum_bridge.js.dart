import 'dart:io';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:path/path.dart';

class EthereumBridgeJs {
  // ******************* 返回结果
  /// 取消
  static void sendCancel(InAppWebViewController? controller, int id) {
    controller?.evaluateJavascript(source: EthereumBridgeJs.getCancelResult(id));
  }

  /// error
  static void sendError(InAppWebViewController? controller, int id, String message) {
    controller?.evaluateJavascript(source: EthereumBridgeJs.getErrorResult(id, message));
  }

  /// 发送结果
  static void sendResult(InAppWebViewController? controller, int id, String message) {
    controller?.evaluateJavascript(source: EthereumBridgeJs.getStringResult(id, message));
  }

  /// 发送结果
  static void sendResult2(InAppWebViewController? controller, int id, List<String> messagesList) {
    var message = messagesList.join(",");
    controller?.evaluateJavascript(source: EthereumBridgeJs.getStringResult(id, message));
  }

  static void sendSolResult(InAppWebViewController? controller, String handler, String value) {
    controller?.evaluateJavascript(source:
    '''
       jcWallet.solana.emit("$handler", "$value");
    ''');
  }

  static void sendSolResult2(InAppWebViewController? controller, String handler, List<String> messagesList) {
    controller?.evaluateJavascript(source:
    '''
       jcWallet.solana.emit("$handler", ["${messagesList.join('","')}"]);
    ''');
  }

  static String getStringResult(int id, String string) {
    var newString = string.replaceAll('"', '\\"');
    return 'jcWallet.ethereum.sendResponse($id, "$newString")';
  }

  static String getObjectResult(int id, String string) {
    return 'jcWallet.ethereum.sendResponse($id, $string)';
  }

  //数组的每个元素都会被引号包含
  static String getStringsResult(int id, List<String> strings) {
    return 'jcWallet.ethereum.sendResponse($id, ["${strings.join('","')}"])';
  }

  static String getErrorResult(int id, String error) {
    var newError = error.replaceAll('"', '\\"');
    return 'jcWallet.ethereum.sendError($id, "$newError")';
  }

  static String getCancelResult(int id) {
    return 'jcWallet.ethereum.sendCancel($id, "cancel")';
  }

  static String getChainChangedResult(String hexChainId) {
    return 'jcWallet.ethereum.emitChainChanged("$hexChainId")';
  }

  static String getNullResult(int id) {
    return 'jcWallet.ethereum.sendResponse($id, "")';
  }

  static String getInitProvider() {
    String registerProviderJs = """
        $jsRefreshNavState
        $jsEIP1193ProviderFunc
        $jsEIP6963ProviderFunc
        registerEIP1193Provider();
        """;
    return registerProviderJs;
  }

  static String getResetProvider({required String accountAddress, required ChainInfo chainInfo, int? respId}) {
    if (chainInfo.isEvm) {
      String resetEVMProviderJs = """
            var config = {
                address: ${accountAddress.jsStr},
                chainId: ${chainInfo.chainId},
                name: ${chainInfo.name.jsStr},
                chain: ${chainInfo.chain.jsStr},
                isMetaMask: true,
            };
            if(jcWallet.ethereum) {
                jcWallet.ethereum.setConfig(config);
            }
            console.log("jc wallet ResetProvider " + JSON.stringify(config))
            ${getChainChangedResult(intToHex(chainInfo.chainId))}
            ${respId == null ? '' : getStringResult(respId, intToHex(chainInfo.chainId))}
        """;
      return resetEVMProviderJs;
    }
    return "";
  }

  static String get jsEIP1193ProviderFunc => """

      function registerEIP1193Provider() {
        function announceProvider() {
          if(typeof _web3_bridge_ === 'undefined') {
            setTimeout(announceProvider, 10);
            return
          }
          _web3_bridge_.onmessage = function(event) {
            var msgData = JSON.parse(event.data)
            console.log("jc wallet msgData"+ event.data );
            if(msgData.method=='getProviderConfig') {
              console.log("jc wallet jcWallet:"+ jcWallet );
              jcWallet.ethereum = new jcWallet.Provider(msgData.object);
              // global ethereum instance
              window.ethereum = jcWallet.ethereum;
              window.jcEthereum = jcWallet.ethereum;
              window.dispatchEvent(new Event('jc#initialized'))
              window.dispatchEvent(new Event('ethereum#initialized'))
              console.log("jc wallet InitProvider")
            
              registerEIP6963();
            }
          }
          _web3_bridge_.postMessage(JSON.stringify({"method" : "getProviderConfig" , "id" : 1000}))
      }
      announceProvider();

      function announceSolanaProvider() {
        if(typeof _solana_web3_bridge_ === 'undefined') {
          setTimeout(announceSolanaProvider, 10);
          return
        }
        _solana_web3_bridge_.onmessage = function(event) {
          var msgData = JSON.parse(event.data)
          console.log("jc wallet msgData"+ event.data );
          if(msgData.method=='getProviderConfig') {
            console.log("jc wallet jcWallet:"+ jcWallet );
            jcWallet.solana = new jcWallet.SolanaProvider(msgData.object);
            window.solana = jcWallet.solana;

            const tronweb = new window.TronWeb.TronWeb({fullHost: "https://api.trongrid.io"});
            const tronProvider = new jcWallet.TronProvider(null, tronweb);
            // tronProvider.setNode(tronweb)
            // 挂载到 window
            window.tronLink = tronProvider;       // 部分 DApp 识别 tronLink
            window.tronWeb = tronProvider.tronWeb; // 大多数 DApp 直接用 tronWeb
            window.tron = tronProvider;
            jcWallet.tronWeb = tronProvider;

            // window.dispatchEvent(new Event('jc#initialized'))
            // window.dispatchEvent(new Event('ethereum#initialized'))
            console.log("jc wallet InitProvider")
          
            // registerEIP6963();
          }
        }
        _solana_web3_bridge_.postMessage(JSON.stringify({"method" : "getProviderConfig" , "id" : 1000}))
      }
      
      announceSolanaProvider();
    }
    """;

  // https://eips.ethereum.org/EIPS/eip-6963
  static String get jsEIP6963ProviderFunc => """
        function registerEIP6963() {
            function announceProvider() {
              const info = {
                uuid: "a43cdf94-7a5d-475c-a3d5-2c3b36c20939",
                name: "Ju.com",
                icon: "data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMTAyNCIgaGVpZ2h0PSIxMDI0IiB2aWV3Qm94PSIwIDAgMTAyNCAxMDI0IiBmaWxsPSJub25lIiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciPgo8cmVjdCB3aWR0aD0iMTAyNCIgaGVpZ2h0PSIxMDI0IiBmaWxsPSIjMTUxNTE3Ii8+CjxwYXRoIGQ9Ik03ODEuMzcxIDM5NS45ODVINTk4Ljg0MUM1ODIuODQxIDM5NS45ODUgNTY5Ljg4MiAzODMuMDI2IDU2OS44ODIgMzY3LjAyNVYxODQuNDA3QzU2OS44ODIgMTcyLjk5MSA1NjAuNjI1IDE2My43NzggNTQ5LjI1MyAxNjMuNzc4SDM1OC4zMDRDMzQ2Ljg4NyAxNjMuNzc4IDMzNy42NzUgMTczLjAzNSAzMzcuNjc1IDE4NC40MDdWMzc1LjM1NkMzMzcuNjc1IDM4Ni43NzIgMzQ2LjkzMiAzOTUuOTg1IDM1OC4zMDQgMzk1Ljk4NUg1NDAuOTIyQzU1Ni45MjIgMzk1Ljk4NSA1NjkuODgyIDQwOC45NDQgNTY5Ljg4MiA0MjQuOTQ1VjUxMi4wODhDNTY5Ljg4MiA1NzYuMTc4IDUxNy45NTcgNjI4LjEwMyA0NTMuODY2IDYyOC4xMDNIMjQyLjI4OUMyMzAuODcyIDYyOC4xMDMgMjIxLjY2IDYzNy4zNiAyMjEuNjYgNjQ4LjczMlY4MzkuNTkzQzIyMS42NiA4NTEuMDA5IDIzMC45MTYgODYwLjIyMSAyNDIuMjg5IDg2MC4yMjFINDUzLjg2NkM2NDYuMTM4IDg2MC4yMjEgODAyIDcwNC4zNTkgODAyIDUxMi4wODhWNDE2LjYxNEM4MDIgNDA1LjE5NyA3OTIuNzQzIDM5NS45ODUgNzgxLjM3MSAzOTUuOTg1WiIgZmlsbD0iI0Y3RjdGQSIvPgo8L3N2Zz4K",
                rdns: "www.ju.com"
              };
        
              window.dispatchEvent(
                new CustomEvent("eip6963:announceProvider", {
                  detail: Object.freeze({ info, provider: window.ethereum }),
                })
              );
            }
        
            window.addEventListener(
              "eip6963:requestProvider",
              (event) => {
                announceProvider();
              }
            );
        
            announceProvider();
        }
    """;

  // 拦截history.pushState和history.replaceState方法
  // 因为这两个方法会在不刷新界面的情况下改变url
  // 导致无法刷新canGoForward和canGoBack的状态
  static String get jsRefreshNavState => Platform.isIOS
      ? """
        function _track (fn, handler) { 
          return function interceptor() { 
            handler.apply(this, arguments) 
            return fn.apply(this, arguments) 
          } 
        } 
        history.pushState = _track(history.pushState, function (state, title, url) { 
            _ju_bridge_.postMessage({"name": "kc_refreshState" , "id" : 999});
        }) 
        history.replaceState = _track(history.replaceState, function (state, title, url) { 
            _ju_bridge_.postMessage({"name": "kc_refreshState" , "id" : 999});
        }) 
        """
      : "";
}

extension StringForJs on String {
  /// 添加引号
  String get jsStr => "'$this'";
}

String intToHex(int i) {
  return "0x${i.toRadixString(16)}";
}
