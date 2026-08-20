class MSXChannelConfigModel {
  String? appName;
  MSXAppConfig? appConfig;

  MSXChannelConfigModel({
    this.appName,
    this.appConfig,
  });

  MSXChannelConfigModel.fromJson(Map<String, dynamic> json) {
    appName = json['app_name'] ?? '';
    appConfig = MSXAppConfig.fromJson(json['app_config'] ?? {});
  }
}

class MSXAppConfig {
  bool? hideFutures;
  bool? hideGoogleTutorial;
  bool? hideBFutures;
  bool? hideMargin;
  bool? hideQuickBuyCoin;
  bool? hideOnChain;
  bool? hideTransfer;
  bool? hideCoupon;
  bool? hideStock;//股票
  bool? hideWealthManagement;//理财
  bool? hideFunds;//资金
  bool? hideWeb3Wallet; //web3钱包
  bool? hideFollowOrder; //跟单
  bool? hideC2C; //隐藏C2C
  bool? hindLegalTender;//隐藏法币
  MSXAppConfig({
    this.hideFutures,
    this.hideGoogleTutorial,
    this.hideBFutures,
    this.hideMargin,
    this.hideQuickBuyCoin,
    this.hideOnChain,
    this.hideTransfer,
    this.hideCoupon,
    this.hideStock,
    this.hideWealthManagement,
    this.hideFunds,
    this.hideWeb3Wallet,
    this.hideFollowOrder,
    this.hideC2C,
    this.hindLegalTender,
  });

  MSXAppConfig.fromJson(Map<String, dynamic> json) {
    hideFutures = json['hideFutures'] ?? true;
    hideGoogleTutorial = json['hideGoogleTutorial'] ?? true;
    hideBFutures = json['hideBFutures'] ?? true;
    hideMargin = json['hideMargin'] ?? true;
    hideQuickBuyCoin = json['hideQuickBuyCoin'] ?? true;
    hideOnChain = json['hideOnChain'] ?? true;
    hideTransfer = json['hideTransfer'] ?? true;
    hideCoupon = json['hideCoupon'] ?? true;
    hideStock = json['hideStock'] ?? true;
    hideWealthManagement = json['hideWealthManagement'] ?? true;
    hideFunds = json['hideFunds'] ?? true;
    hideWeb3Wallet = json['hideWeb3Wallet'] ?? true;
    hideFollowOrder = json['hideFollowOrder'] ?? true;
    hideC2C = json['hideC2C'] ?? true;
    hindLegalTender = json['hindLegalTender'] ?? true;
  }

  /// 是否展示账户划转（hideTransfer 为 false 时显示）
  bool get showTransfer => hideTransfer == false;

  /// 是否展示资金账户（hideFunds 为 false 时显示）
  bool get showFunds => hideFunds == false;

  /// 是否展示合约（hideFutures 为 false 时显示）
  bool get showFutures => hideFutures == false;
}
