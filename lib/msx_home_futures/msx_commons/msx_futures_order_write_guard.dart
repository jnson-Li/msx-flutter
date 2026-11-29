import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

bool isActiveFuturesLimitOrder(MSXFuturesOrderModel order) {
  final state = order.state.toUpperCase();
  if (state != 'NEW' && state != 'PARTIALLY_FILLED') return false;
  final size = Decimal.tryParse(order.origQty);
  final filled = Decimal.tryParse(order.executedQty);
  return size != null &&
      size > Decimal.zero &&
      (filled == null || filled < size);
}

/// 保存打开弹窗时的账户和委托身份，确认后从交易服务重新读取。
class FuturesOrderWriteTarget {
  FuturesOrderWriteTarget({
    required this.market,
    required MSXFuturesOrderModel order,
  })  : id = order.id,
        symbol = order.symbol.trim().toLowerCase(),
        _requestSymbol = order.symbol.trim(),
        _quantity = Decimal.tryParse(order.origQty),
        _assetType = order.assetType,
        _account = MSXFuturesAccountRepository.currentAccount();

  final MSXKlineMarketType market;
  final int id;
  final String symbol;
  final String _requestSymbol;
  final String? _account;
  final Decimal? _quantity;
  final int? _assetType;

  bool get isCurrentAccount =>
      _account != null &&
      _account == MSXFuturesAccountRepository.currentAccount();

  bool matches(MSXFuturesOrderModel order) =>
      id > 0 &&
      order.id == id &&
      order.symbol.trim().toLowerCase() == symbol &&
      Decimal.tryParse(order.origQty) == _quantity;

  Future<MSXFuturesOrderModel?> validate({
    required MSXFuturesRepository Function(MSXKlineMarketType) repositoryFor,
    required bool Function() isCurrent,
  }) async {
    if (!isCurrentAccount ||
        !isCurrent() ||
        id <= 0 ||
        symbol.isEmpty ||
        (market.accountAssetType != null &&
            _assetType != null &&
            _assetType != market.accountAssetType)) {
      return null;
    }
    // 原始币对跨品种唯一。回包可省略品种，显式品种仍须与目标市场一致。
    bool stillCurrent() => isCurrentAccount && isCurrent();
    try {
      final order = await repositoryFor(market).findUnfinishedOrder(
          symbol: _requestSymbol, orderId: id, isCurrent: stillCurrent);
      if (!stillCurrent() || order == null || !matches(order) ||
          !isActiveFuturesLimitOrder(order) ||
          (market.accountAssetType != null &&
              order.assetType != null &&
              order.assetType != market.accountAssetType)) {
        return null;
      }
      return order;
    } catch (error) {
      logger.w('合约委托提交前校验失败：${market.name} ${error.runtimeType}');
      return null;
    }
  }
}
