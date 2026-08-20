class MSXWalletUserBalanceModel {
  final String? coinName;
  final String? coinLogo;
  final String? coinFullName;
  final String? coinId;
  final int? coinPrecision;
  final String? coinAvailableAmount;
  final String? coinTotal;
  final String? coinConvertAmount;
  final String? coinConvert;

  final String? frozenAmount;
  final String? freeze;

  bool? isOffLine = false; // 是否下架
  String? coinAvailableConvertAmount = '0';

  MSXWalletUserBalanceModel(
      {required this.coinName,
      required this.coinLogo,
      required this.coinFullName,
      required this.coinId,
      required this.coinPrecision,
      required this.coinAvailableAmount,
      required this.coinTotal,
      required this.coinConvertAmount,
      required this.coinConvert,
      required this.frozenAmount,
      required this.freeze,
      });
}
