class MSXWalletOverViewModel {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? totalBtcNetAmount;
  MSXAssets? assets;

  MSXWalletOverViewModel({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.totalBtcNetAmount,
    this.assets,
  });

  factory MSXWalletOverViewModel.fromJson(Map<String, dynamic> json) {
    return MSXWalletOverViewModel(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      totalBtcNetAmount: json['totalBtcNetAmount'],
      assets: MSXAssets.fromJson(json['assets']),
    );
  }
}

class MSXAssets {
  MSXFutureSu? futuresU;
  MSXFinance? finance;
  MSXFutureSc? futuresC;
  MSXCeDefi? cedefi;
  MSXSpot? spot;
  MSXLever? lever;
  MSXJUPAY? jupay;

  MSXAssets({
    this.futuresU,
    this.finance,
    this.futuresC,
    this.cedefi,
    this.spot,
    this.lever,
    this.jupay,
  });

  factory MSXAssets.fromJson(Map<String, dynamic> json) {
    return MSXAssets(
      futuresU: MSXFutureSu.fromJson(json['FUTURES_U']),
      finance: MSXFinance.fromJson(json['FINANCE']),
      futuresC: MSXFutureSc.fromJson(json['FUTURES_C']),
      cedefi: MSXCeDefi.fromJson(json['CE_DEFI']),
      spot: MSXSpot.fromJson(json['SPOT']),
      lever: MSXLever.fromJson(json['LEVER']),
      jupay: json['JU_PAY'] != null ? MSXJUPAY.fromJson(json['JU_PAY']) : null,
    );
  }
}

class MSXCeDefi {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXCeDefi({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.netBtcAmount,
  });

  factory MSXCeDefi.fromJson(Map<String, dynamic> json) {
    return MSXCeDefi(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      netBtcAmount: json['netBtcAmount'],
    );
  }
}

class MSXFutureSu {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXFutureSu({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.netBtcAmount,
  });

  factory MSXFutureSu.fromJson(Map<String, dynamic> json) {
    return MSXFutureSu(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      netBtcAmount: json['netBtcAmount'],
    );
  }
}

class MSXFinance {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXFinance({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.netBtcAmount,
  });

  factory MSXFinance.fromJson(Map<String, dynamic> json) {
    return MSXFinance(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      netBtcAmount: json['netBtcAmount'],
    );
  }
}

class MSXFutureSc {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXFutureSc({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.netBtcAmount,
  });

  factory MSXFutureSc.fromJson(Map<String, dynamic> json) {
    return MSXFutureSc(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      netBtcAmount: json['netBtcAmount'],
    );
  }
}

class MSXSpot {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXSpot({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.netBtcAmount,
  });

  factory MSXSpot.fromJson(Map<String, dynamic> json) {
    return MSXSpot(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      netBtcAmount: json['netBtcAmount'],
    );
  }
}

class MSXLever {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXLever({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.netBtcAmount,
  });

  factory MSXLever.fromJson(Map<String, dynamic> json) {
    return MSXLever(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      netBtcAmount: json['netBtcAmount'],
    );
  }
}

class MSXJUPAY {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXJUPAY({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.netBtcAmount,
  });

  factory MSXJUPAY.fromJson(Map<String, dynamic> json) {
    return MSXJUPAY(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      netBtcAmount: json['netBtcAmount'],
    );
  }
}
