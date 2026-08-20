part of 'dapp_controller.dart';

class DappModel {
  String url;
  String? icon;
  String? name;
  String? type;
  String? defaultChain;
  List<String>? supportedCain;
  bool isActivity; //  是否是活动

  DappModel({
    required this.url,
    this.isActivity = false,
    this.name,
    this.icon,
    this.type,
    this.defaultChain,
    this.supportedCain,
  });
}

extension StrNullExt on String? {
  bool get isEmptyOrNull => this == null || this!.isEmpty;

  bool get isNotEmpty => this != null && this!.isNotEmpty;
}

mixin _DappNavigate {
  DappController get _dapp => (this as DappController);

  bool searchIsUrl(String text) {
    if (text.isNotEmpty) {
      Uri? uri = Uri.tryParse(text);
      String tmpUrl = text;
      //没有协议需要处理
      if (uri != null && !uri.hasScheme) {
        //若没有点或者有连续多个点 则说明肯定不是可用url
        if (!tmpUrl.contains('.') || tmpUrl.contains('..')) {
          return false;
        } else {
          //找最后一个点
          int index = tmpUrl.lastIndexOf('.');
          //找点后边的内容
          String a = tmpUrl.substring(index + 1);

          //点后边为空，或者不是纯字母，则不合规。走搜索
          if (a.isEmpty || !RegExp('[a-zA-Z]+').hasMatch(a)) {
            return false;
          } else {
            return true;
          }
        }
      } else {
        return true;
      }
    }

    return false;
  }

  FutureOr<void> openUrl(BuildContext context, String url,
      {String? chain, bool useActivityStyleP = false, bool pushReplacement = false}) {
    if (!searchIsUrl(url)) {
      return null;
    }
    var uri = Uri.parse(url);
    if (!uri.hasScheme) {
      uri = Uri.parse('https://$url');
    }
    return openDapp(context,
        dAppModel: DappModel(url: uri.toString(), type: 'H5', isActivity: useActivityStyleP),
        chainInfo: chain == null ? null : MSXChainService.ins.findChainInfo(chain: chain),
        pushReplacement: pushReplacement);
  }

  /// 打开发现页的运营配置item
  Future<void> openDapp(
    BuildContext context, {
    required DappModel dAppModel,
    ChainInfo? chainInfo, String? connectType,//打开dapp的方式
    bool pushReplacement = false,
  }) {
    bool isCorrect = _checkDappDataIsCorrect(context, dAppModel);
    if (!isCorrect) return Future(() => null);
    var uri = Uri.parse(dAppModel.url.trim());
    var injectChainInfo = chainInfo ?? _getInjectChainInfo(context, uri, dAppModel);
    //初始化链数据
    _dapp.changeInjectChain(context, injectChainInfo, needCache: false, needReload: false);
    if (_dapp.webViewController == null) {
      if (pushReplacement) {
        /// webview没有打开，并且从搜索过来的， 使用pushReplacementNamed方式打开，效果更好
        if (context.canPop()) {
          context.pop();
        }
        return context.push(MSXWeb3WalletsRouters.web3WalletWebView,
            extra: {MSXWeb3WalletsRouters.D_APP_INFO: dAppModel,
              MSXWeb3WalletsRouters.DAPP_CONNECT_TYPE:connectType});
      } else {
        return context.push(MSXWeb3WalletsRouters.web3WalletWebView,
            extra: {MSXWeb3WalletsRouters.D_APP_INFO: dAppModel,
              MSXWeb3WalletsRouters.DAPP_CONNECT_TYPE:connectType});
      }
    } else {
      if (pushReplacement) {
        if (context.canPop()) {
          context.pop();
        }
      }
      _dapp.dAppData.value = dAppModel;
      _dapp.loadUrl(WebUri(dAppModel.url));
    }
    return Future(() => null);
  }

  ChainInfo _getInjectChainInfo(BuildContext context, Uri uri, DappModel dappData) {
    // 首先看 url 上有没有配置 chain
    String? chain = uri.queryParameters['chain'];
    var urlConfigChain = MSXChainService.ins.findChainInfo(chain: chain);
    if (urlConfigChain != null) {
      return urlConfigChain;
    }
    // 上次使用的链
    ChainInfo? lastChain = _dapp.getChainForHost(uri.host);
    if (lastChain != null) {
      return lastChain;
    }
    // default chain
    lastChain = MSXChainService.ins.findChainInfo(chain: dappData.defaultChain);
    if (lastChain != null) {
      return lastChain;
    }
    bool supportEth = dappData.supportedCain?.contains(gEthChainInfo.chain) ?? false;
    // 若支持范围包括eth，则用eth
    if (supportEth) {
      lastChain = gEthChainInfo;
    } else {
      // 支持范围不包括eth，则取第一个支持的链
      dappData.supportedCain?.forEach((element) {
        if (lastChain == null) {
          var _chainInfo = MSXChainService.ins.findChainInfo(chain: element);
          lastChain = _chainInfo;
        }
      });

      lastChain = MSXChainService.ins.findChainInfo(
        chain: dappData.supportedCain?.first ?? gEthChainInfo.chain,
      );
    }
    return lastChain ?? gEthChainInfo;
  }

  /// 检查[DAppData]的数据配置是否正确
  bool _checkDappDataIsCorrect(BuildContext context, DappModel dAppData) {
    // url空
    if (dAppData.url.isEmptyOrNull) {
      return false;
    }
    return true;
  }

  /// 是否自我处理请求的url
  Future<NavigationActionPolicy?> shouldOverrideUrlLoading(
      InAppWebViewController controller, NavigationAction navigationAction) async {
    var uri = navigationAction.request.url!;
    if (['http', 'https', 'file', 'about'].contains(uri.scheme)) {
      return NavigationActionPolicy.ALLOW;
    }
    return NavigationActionPolicy.CANCEL;
  }
}
