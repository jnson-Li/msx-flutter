class ChartTranslations {
  final String date;
  final String open;
  final String high;
  final String low;
  final String close;
  final String changeAmount;
  final String change;
  final String amount;

  /// 成交额。
  final String turnover;
  final String buy;
  final String sell;

  const ChartTranslations(
      {this.date = 'Date',
      this.open = 'Open',
      this.high = 'High',
      this.low = 'Low',
      this.close = 'Close',
      this.changeAmount = 'Change',
      this.change = 'Change%',
      this.amount = 'Amount',
      this.turnover = 'Turnover',
      this.buy = '买',
      this.sell = '卖'});

  String byIndex(int index) {
    switch (index) {
      case 0:
        return date;
      case 1:
        return open;
      case 2:
        return high;
      case 3:
        return low;
      case 4:
        return close;
      case 5:
        return changeAmount;
      case 6:
        return change;
      case 7:
        return amount;
      case 8:
        return turnover;
      default:
        return "";
    }
  }
}
