import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota_futures/msx_data/msx_futures_quota_prefs.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

typedef MSXFavoriteReader = Future<List<String>> Function(
    MSXKlineMarketType market);
typedef MSXFavoriteWriter = Future<void> Function(
    MSXKlineMarketType market, List<String> symbols);
typedef MSXFavoriteMutation = Future<void> Function(
    MSXKlineMarketType market, String symbol, bool add);

/// 收藏来源由登录态和市场决定，配置只用于当前市场合法性及名称补全。
class MSXFuturesFavoritesRepository {
  MSXFuturesFavoritesRepository({
    MSXFuturesMarketDataRepository? config,
    String? Function()? account,
    MSXFavoriteReader? remoteRead,
    MSXFavoriteWriter? remoteWrite,
    MSXFavoriteMutation? remoteMutation,
    List<MSXOptionalFuturesSymbol> Function(MSXKlineMarketType)? localRead,
    void Function(MSXKlineMarketType, List<MSXOptionalFuturesSymbol>)?
        localWrite,
  })  : _config = config ?? MSXFuturesMarketDataRepository.instance,
        _account = account ?? _currentAccount,
        _remoteRead = remoteRead ?? _readRemote,
        _remoteWrite = remoteWrite ?? _writeRemote,
        _remoteMutation = remoteMutation ?? _mutateRemote,
        _localRead = localRead ??
            ((market) =>
                MSXFuturesQuotaPrefs.getSymbolOptional(marketType: market)),
        _localWrite = localWrite ??
            ((market, list) => MSXFuturesQuotaPrefs.updateFuturesOptionalLists(
                list,
                marketType: market));

  final MSXFuturesMarketDataRepository _config;
  final String? Function() _account;
  final MSXFavoriteReader _remoteRead;
  final MSXFavoriteWriter _remoteWrite;
  final MSXFavoriteMutation _remoteMutation;
  final List<MSXOptionalFuturesSymbol> Function(MSXKlineMarketType) _localRead;
  final void Function(MSXKlineMarketType, List<MSXOptionalFuturesSymbol>)
      _localWrite;

  static String? _currentAccount() {
    final user = MSXUserInfoManager();
    // 登录会话只用于内存比较，不写入日志或收藏缓存。
    return user.isLogin() ? user.getUserInfo()?.token : null;
  }

  /// 与行情、K 线的 RWA 收藏接口一致，不添加 RWA 路径段。
  static String collectionPath(MSXKlineMarketType market, String action) =>
      '/ex/${market.futuresTypeApi()}/user/user/collection/$action';

  static Map<String, String>? _assetTypeQuery(MSXKlineMarketType market) {
    final assetType = msxFuturesAssetTypeForMarketKey(market.futuresMarketKey());
    return assetType == null ? null : {'assetType': assetType};
  }

  static Future<List<String>> _readRemote(MSXKlineMarketType market) async {
    final result = await MSXRequest().get(
        path: collectionPath(market, 'list'),
        // 币合约传 0、RWA 传 1，避免收藏列表混入另一类品种。
        queryParameters: _assetTypeQuery(market),
        apiErrorHandler: (_) => true);
    return result is List ? result.map((e) => e.toString()).toList() : [];
  }

  static Future<void> _writeRemote(
      MSXKlineMarketType market, List<String> symbols) async {
    await MSXRequest().post(path: collectionPath(market, 'update'), data: {
      'symbols': symbols,
      ...?_assetTypeQuery(market),
    });
  }

  /// 暴露默认远端收藏请求，供测试核对 add/cancel 请求体中的 assetType。
  @visibleForTesting
  static Future<void> debugMutateRemote(
          MSXKlineMarketType market, String symbol, bool add) =>
      _mutateRemote(market, symbol, add);

  static Future<void> _mutateRemote(
      MSXKlineMarketType market, String symbol, bool add) async {
    await MSXRequest().post(
        path: collectionPath(market, add ? 'add' : 'cancel'),
        // add/cancel 同样带 assetType：币合约 0、RWA 1。
        data: {'symbol': symbol, ...?_assetTypeQuery(market)});
  }

  /// 配置不依赖用户身份；身份变化后的私有结果不得交给页面或写入匿名收藏。
  Future<List<MSXOptionalFuturesSymbol>> load(MSXKlineMarketType market) async {
    final account = _account();
    final configs = await _config.load(market);
    if (_account() != account) return [];
    final symbols = account == null
        ? _localRead(market).map((e) => e.symbol ?? '').toList()
        : await _remoteRead(market);
    if (_account() != account) return [];
    final bySymbol = {for (final config in configs) config.symbol: config};
    return symbols
        .toSet()
        .where((s) => bySymbol[s]?.isDisplay == true)
        .map((s) {
      final config = bySymbol[s]!;
      return MSXOptionalFuturesSymbol(
          symbol: s,
          contractType: config.contractType,
          cnName: config.cnName,
          enName: config.enName);
    }).toList();
  }

  Future<void> set(MSXKlineMarketType market, String symbol,
      {required bool add}) async {
    final account = _account();
    final configs = await _config.load(market);
    if (_account() != account) return;
    final config = configs.where((e) => e.symbol == symbol).firstOrNull;
    if (add && config?.isDisplay != true) {
      throw ArgumentError('Symbol unavailable in selected market');
    }
    if (account != null) {
      await _remoteMutation(market, symbol, add);
      return;
    }
    final list = [..._localRead(market)]
      ..removeWhere((e) => e.symbol == symbol);
    if (add) {
      list.insert(
          0,
          MSXOptionalFuturesSymbol(
              symbol: symbol,
              contractType: config?.contractType,
              cnName: config?.cnName,
              enName: config?.enName));
    }
    _localWrite(market, list);
  }

  /// 批量添加和排序只提交当前市场有效币对，保持传入顺序并去重。
  Future<void> update(MSXKlineMarketType market, List<String> symbols) async {
    final account = _account();
    final configs = await _config.load(market);
    if (_account() != account) return;
    final bySymbol = {for (final config in configs) config.symbol: config};
    final valid =
        symbols.toSet().where((s) => bySymbol[s]?.isDisplay == true).toList();
    if (account != null) {
      await _remoteWrite(market, valid);
    } else {
      _localWrite(
          market,
          valid
              .map((s) => MSXOptionalFuturesSymbol(
                  symbol: s,
                  contractType: bySymbol[s]?.contractType,
                  cnName: bySymbol[s]?.cnName,
                  enName: bySymbol[s]?.enName))
              .toList());
    }
  }
}
