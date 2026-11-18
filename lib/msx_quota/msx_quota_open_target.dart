/// 行情页两个市场。0 是美股，1 是加密货币，和打开行情时的默认顺序一致。
enum MSXQuotaRootMarket { usStock, crypto }

/// 外部事件要打开的行情位置。股票和链上不再进入行情页，解析结果为 null。
class MSXQuotaOpenTarget {
  const MSXQuotaOpenTarget._({
    required this.market,
    this.usSection = 0,
    this.hotRank,
    this.cryptoTab,
    this.favoriteId,
  });

  const MSXQuotaOpenTarget.usStock({
    int usSection = 0,
    int? hotRank,
    String? favoriteId,
  }) : this._(
          market: MSXQuotaRootMarket.usStock,
          usSection: usSection,
          hotRank: hotRank,
          favoriteId: favoriteId,
        );

  const MSXQuotaOpenTarget.crypto({
    int cryptoTab = 0,
    String? favoriteId,
  }) : this._(
          market: MSXQuotaRootMarket.crypto,
          cryptoTab: cryptoTab,
          favoriteId: favoriteId,
        );

  final MSXQuotaRootMarket market;

  /// 美股：0 总览，1 财报日历，2 分红日历。
  final int usSection;

  /// 总览热门榜单：0 自选，1 RWA 现货，2 RWA 合约。
  final int? hotRank;

  /// 加密货币：0 自选，1 币币现货，2 币币合约。
  final int? cryptoTab;

  /// 自选气泡。加密货币用 spot / futures，美股用 rwaSpot / rwaFutures。
  final String? favoriteId;

  int get rootIndex => market == MSXQuotaRootMarket.usStock ? 0 : 1;
}

/// 把原来的行情跳转事件映射到新的两级市场。
///
/// 未带二级参数的自选仍落到币币现货自选，和改版前自选的第一项一致。
MSXQuotaOpenTarget? resolveMSXQuotaOpenTarget({
  required String? firstTab,
  required String? secondTab,
}) {
  switch (firstTab) {
    case 'quota':
      switch (secondTab) {
        case null:
        case 'spot':
          return const MSXQuotaOpenTarget.crypto(
            cryptoTab: 0,
            favoriteId: 'spot',
          );
        case 'futures':
          return const MSXQuotaOpenTarget.crypto(
            cryptoTab: 0,
            favoriteId: 'futures',
          );
        case 'rwaSpot':
          return const MSXQuotaOpenTarget.usStock(
            hotRank: 0,
            favoriteId: 'rwaSpot',
          );
        case 'rwaFutures':
          return const MSXQuotaOpenTarget.usStock(
            hotRank: 0,
            favoriteId: 'rwaFutures',
          );
        default:
          return null;
      }
    case 'usStock':
      // 只打开美股总览，不指定热门榜单，保持总览当前停留的榜单。
      return const MSXQuotaOpenTarget.usStock();
    case 'spot':
      return const MSXQuotaOpenTarget.crypto(cryptoTab: 1);
    case 'futures':
      return const MSXQuotaOpenTarget.crypto(cryptoTab: 2);
    case 'rwaSpot':
      return const MSXQuotaOpenTarget.usStock(hotRank: 1);
    case 'rwaFutures':
      return const MSXQuotaOpenTarget.usStock(hotRank: 2);
    default:
      return null;
  }
}
