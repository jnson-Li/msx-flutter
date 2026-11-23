import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';

import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';

abstract class MSXNetAssetListener {
  /// 收到净值更新
  void didReceiveNetAssetData(MSXEtfNetAsset data);
}

class MSXEtfNetAssetRepository with SpotPublicListener {
  MSXEtfNetAssetRepository({this.delegate});

  MSXNetAssetListener? delegate;

  /// 上次订阅的市场
  String? _lastSymbol;

  /// 开始订阅
  void startNetAssetFollow({required String symbol}) {
    if (_lastSymbol != null) {
      _removeFollow(symbol: _lastSymbol!);
    }

    _fetchNetAssetThenSubscribe(symbol: symbol);
  }

  /// 停止订阅
  void stopNetAssetFollow() {
    if (_lastSymbol != null) {
      _removeFollow(symbol: _lastSymbol!);
    }
  }

  /// 请求行情
  void _fetchNetAssetThenSubscribe({required String symbol}) {
    _getNetAsset(symbol: symbol).then((value) {
      _addFollow(symbol: symbol);
    }).onError((error, stackTrace) {});
  }

  Future<MSXEtfNetAsset?> _getNetAsset({required String symbol}) async {
    final symbolId =
        MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: symbol)?.id;
    if (symbolId != null) {
      final value = await MSXHomeRepository().etfNetWorth(symbolId: symbolId);
      if (value != null) {
        delegate?.didReceiveNetAssetData(value);
        return value;
      } else {
        return null;
      }
    } else {
      return null;
    }
  }

  /// 开始订阅
  void _addFollow({required String symbol}) {
    _lastSymbol = symbol;

    _addNetAssetFollow(symbol: symbol);
  }

  void _addNetAssetFollow({required String symbol}) {
    SpotPublicWsManager()
        .addChannel(SpotPublicTopic(SpotPublicEvent.netAsset, args: [symbol]));
    SpotPublicWsManager().addListener(this);
  }

  /// 取消订阅
  void _removeFollow({required String symbol}) {
    _lastSymbol = null;

    _removeNetAssetFollow(symbol: symbol);
  }

  void _removeNetAssetFollow({required String symbol}) {
    SpotPublicWsManager().removeChannel(
        SpotPublicTopic(SpotPublicEvent.netAsset, args: [symbol]));
    SpotPublicWsManager().removeListener(this);
  }

  @override
  void didReceiveNetAssetData(
      SpotPublicWsManager manager, MSXEtfNetAsset data, String symbol) {
    delegate?.didReceiveNetAssetData(data);
  }
}
