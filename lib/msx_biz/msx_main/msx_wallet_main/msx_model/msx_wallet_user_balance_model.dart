import 'package:decimal/decimal.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

class MSXWalletUserBalanceModel {
  final String? coinName;
  final String? coinDisplayName;
  String get displayTitle => coinDisplayName?.trim().isNotEmpty == true
      ? coinDisplayName!.trim() : coinName?.trim().toUpperCase() ?? '--';

  /// 仅有效成本价启用持仓信息，零成本也需要展示；盈亏缺失保持空值。
  final String? costPrice;
  final String? profit;
  bool get hasCostPrice => Decimal.tryParse(costPrice ?? '') != null;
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

  /// 成本修改后仅合并服务端持仓字段，其余余额、排序依据和元数据保留。
  MSXWalletUserBalanceModel withHolding(MSXWalletUserBalanceModel fresh) {
    return MSXWalletUserBalanceModel(
      costPrice: fresh.costPrice, profit: fresh.profit,
      coinName: coinName, coinDisplayName: coinDisplayName,
      coinLogo: coinLogo, coinFullName: coinFullName,
      coinId: coinId, coinPrecision: coinPrecision,
      coinAvailableAmount: coinAvailableAmount, coinTotal: coinTotal,
      coinConvertAmount: coinConvertAmount, coinConvert: coinConvert,
      frozenAmount: frozenAmount, freeze: freeze,
    )..isOffLine = isOffLine
     ..coinAvailableConvertAmount = coinAvailableConvertAmount;
  }

  /// RWA 配置补齐展示信息，余额、折合、成本和盈亏保持当前资产快照。
  MSXWalletUserBalanceModel withCurrencyConfig(MSXCurrencyConfig config) {
    final name = config.displayName?.trim();
    final logo = config.logo?.trim();
    return MSXWalletUserBalanceModel(
      coinName: coinName,
      coinDisplayName: name == null || name.isEmpty ? coinDisplayName : name,
      coinLogo: logo == null || logo.isEmpty ? coinLogo : logo,
      coinFullName: config.fullName ?? coinFullName,
      coinId: config.id?.toString() ?? coinId,
      coinPrecision: config.maxPrecision ?? coinPrecision,
      costPrice: costPrice, profit: profit,
      coinAvailableAmount: coinAvailableAmount, coinTotal: coinTotal,
      coinConvertAmount: coinConvertAmount, coinConvert: coinConvert,
      frozenAmount: frozenAmount, freeze: freeze,
    )..isOffLine = config.isListing == null ? isOffLine : config.isListing == 0
     ..coinAvailableConvertAmount = coinAvailableConvertAmount;
  }

  MSXWalletUserBalanceModel(
      {this.coinDisplayName,
      this.costPrice,
      this.profit,
      required this.coinName,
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
