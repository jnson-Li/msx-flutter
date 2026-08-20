import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_user_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_user_repository.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

abstract class MSXCopyTradeOrderListener {
  /// 收到现货委托或合约持仓更新更新
  void didReceiveOrderOrPositionChange();
}

abstract class MSXCopyTradeUserRepository {
  MSXCopyTradeOrderListener? delegate;

  MSXCopyTradeUserRepository({this.delegate});

  /// 开始监听
  void startObserve();

  /// 结束监听
  void stopObserve();
}

class MSXCopyTradeSpotUserRepository extends MSXCopyTradeUserRepository
    implements MSXSpotUserListener {
  late MSXSpotUserRepository _spotUserRepository;

  MSXCopyTradeSpotUserRepository({super.delegate}) {
    _spotUserRepository = MSXSpotUserRepository(delegate: this);
  }

  @override
  void startObserve() {
    _spotUserRepository.startUserFollow();
  }

  @override
  void stopObserve() {
    _spotUserRepository.stopUserFollow();
  }

  @override
  void didReceiveBalanceChange(MSXSpotBalance balance) {}

  @override
  void didReceiveOrderChange(MSXSpotOrderInfo order) {}

  @override
  void didReceiveCopyTradeOrderChange(
      MSXCopyTradeStatus direction, MSXSpotCopyTradeOrder order) {
    delegate?.didReceiveOrderOrPositionChange();
  }

  @override
  void didReceiveTradeChange(String symbol, String tradeId, String orderId) {}

  @override
  void didReceiveTriggerChange(String symbol, String triggerId, String state) {
    delegate?.didReceiveOrderOrPositionChange();
  }
}

class MSXCopyTradeFuturesUserRepository extends MSXCopyTradeUserRepository
    implements MSXFuturesUserListener {
  late MSXFuturesUserRepository _futuresUserRepository;

  final _type = MSXKlineMarketType.uType;

  MSXCopyTradeFuturesUserRepository({super.delegate}) {
    _futuresUserRepository = MSXFuturesUserRepository(type: _type, delegate: this);
  }

  @override
  void startObserve() {
    _futuresUserRepository.startUserFollow();
  }

  @override
  void stopObserve() {
    _futuresUserRepository.stopUserFollow();
  }

  @override
  void didReceiveFuturesUserBalanceData(MSXFuturesBalance data) {}

  @override
  void didReceiveFuturesUserEntrustData(MSXFuturesOrder data) {}

  @override
  void didReceiveFuturesUserOrderData(MSXFuturesOrder data) {}

  @override
  void didReceiveFuturesUserPositionData(MSXFuturesPosition data) {
    delegate?.didReceiveOrderOrPositionChange();
  }

  @override
  void didReceiveFuturesUserProfitData(MSXFuturesProfitOrder data) {}

  @override
  void didReceiveFuturesUserTrackEntrustData(MSXFuturesOrderModel data) {}
}
