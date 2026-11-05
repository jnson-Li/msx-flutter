import 'package:decimal/decimal.dart';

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
  MSXPayAccount? msxPay;

  /// 总览里的 RWA 合约估值。字段缺失时为 null，页面按 0 展示，不并入头部总额。
  MSXFutureSu? futuresRwaU;

  MSXAssets({
    this.futuresU,
    this.finance,
    this.futuresC,
    this.cedefi,
    this.spot,
    this.lever,
    this.msxPay,
    this.futuresRwaU,
  });

  factory MSXAssets.fromJson(Map<String, dynamic> json) {
    return MSXAssets(
      futuresU: MSXFutureSu.fromJson(json['FUTURES_U']),
      finance: MSXFinance.fromJson(json['FINANCE']),
      futuresC: MSXFutureSc.fromJson(json['FUTURES_C']),
      cedefi: MSXCeDefi.fromJson(json['CE_DEFI']),
      spot: MSXSpot.fromJson(json['SPOT']),
      lever: MSXLever.fromJson(json['LEVER']),
      msxPay: json['JU_PAY'] != null ? MSXPayAccount.fromJson(json['JU_PAY']) : null,
      futuresRwaU: parseFuturesRwaU(json['FUTURES_RWA_U']),
    );
  }

  /// 缺字段或金额无法解析时对应值为 null。调用方按 0 展示，不用 -- 代替缺失。
  static MSXFutureSu? parseFuturesRwaU(Object? json) {
    if (json == null) {
      return null;
    }
    if (json is! Map) {
      return null;
    }
    return MSXFutureSu(
      totalUsdtAmount: _overviewAmount(json['totalUsdtAmount']),
      totalBtcAmount: _overviewAmount(json['totalBtcAmount']),
      netBtcAmount: _overviewAmount(json['netBtcAmount']),
    );
  }

  static String? _overviewAmount(Object? value) {
    if (value == null) {
      return null;
    }
    final text = value.toString();
    if (Decimal.tryParse(text) == null) {
      return null;
    }
    return text;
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

class MSXPayAccount {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXPayAccount({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.netBtcAmount,
  });

  factory MSXPayAccount.fromJson(Map<String, dynamic> json) {
    return MSXPayAccount(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      netBtcAmount: json['netBtcAmount'],
    );
  }
}
