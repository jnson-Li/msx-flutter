class MSXWalletParams {
  bool? showLeverDialog;

  MSXWalletParams._internal();

  static final MSXWalletParams _singleton = MSXWalletParams._internal();

  factory MSXWalletParams() => _singleton;

  void setShowLeverDialog({bool? isShow}) {
    showLeverDialog = isShow;
  }

  void clear() {
    showLeverDialog = null;
  }
}
