/// 股票数据类型。1 表示 RWA，5 表示数字货币；只在接口边界转换为数字。
enum MSXStockType {
  rwa(1),
  crypto(5);

  const MSXStockType(this.apiValue);

  final int apiValue;

  static MSXStockType? fromApiValue(dynamic value) {
    final numericValue = int.tryParse(value?.toString() ?? '');
    for (final type in values) {
      if (type.apiValue == numericValue) return type;
    }
    return null;
  }
}

/// 股票合约下单接口的 coType，与其它接口同名参数分开建模。
enum MSXStockContractCoType {
  rwa(1),
  hongKong(2),
  crypto(3);

  const MSXStockContractCoType(this.apiValue);

  final int apiValue;
}

/// 股票合约下单参数集中在此序列化，业务调用方不直接写接口数字。
Map<String, int> buildRwaContractTypeParams({MSXStockType? stockType}) => {
      'coType': MSXStockContractCoType.rwa.apiValue,
      if (stockType != null) 'stockType': stockType.apiValue,
    };
