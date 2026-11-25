class MSXWalletParams {
  bool? showLeverDialog;

  MSXWalletParams._createSingleton();

  static final MSXWalletParams _singleton = MSXWalletParams._createSingleton();

  factory MSXWalletParams() => _singleton;

  void setShowLeverDialog({bool? isShow}) {
    showLeverDialog = isShow;
  }

  void clear() {
    showLeverDialog = null;
  }
}
