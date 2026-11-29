import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_repository.dart';

/// RWA 合约收藏接口。单条添加、取消与合约相同；列表和整表保存额外带 assetType=rwa。
abstract class MSXRwaFuturesStarClient {
  Future<List<String>> list();

  Future<void> add(String symbol);

  Future<void> remove(String symbol);

  Future<void> replace(List<String> symbols);
}

class MSXRwaFuturesStarHttpClient implements MSXRwaFuturesStarClient {
  static const _listPath = '/ex/future-u/user/user/collection/list';
  static const _addPath = '/ex/future-u/user/user/collection/add';
  static const _cancelPath = '/ex/future-u/user/user/collection/cancel';
  static const _updatePath = '/ex/future-u/user/user/collection/update';

  @override
  Future<List<String>> list() async {
    final result = await MSXRequest().get(
      path: _listPath,
      queryParameters: const {'assetType': msxRwaFuturesAssetType},
      apiErrorHandler: (error) => true,
    );
    if (result is! List) {
      return [];
    }
    return [
      for (final item in result)
        if (item.toString().isNotEmpty) item.toString(),
    ];
  }

  @override
  Future<void> add(String symbol) async {
    await MSXRequest().post(path: _addPath, data: {'symbol': symbol, 'assetType': msxRwaFuturesAssetType});
  }

  @override
  Future<void> remove(String symbol) async {
    await MSXRequest().post(path: _cancelPath, data: {'symbol': symbol, 'assetType': msxRwaFuturesAssetType});
  }

  /// 整表覆盖只作用于 RWA。不带 assetType 时服务端只会改普通合约收藏。
  @override
  Future<void> replace(List<String> symbols) async {
    await MSXRequest().post(
      path: _updatePath,
      data: {
        'symbols': symbols,
        'assetType': msxRwaFuturesAssetType,
      },
    );
  }
}

/// RWA 合约自选。已登录走收藏接口，未登录仍写本地，避免和普通合约自选混在一起。
class MSXRwaFuturesStarRepository {
  MSXRwaFuturesStarRepository({
    MSXRwaFuturesStarClient? client,
    MSXRwaOptionalRepository? local,
    bool Function()? isLoggedIn,
  })  : _client = client ?? MSXRwaFuturesStarHttpClient(),
        _local = local ??
            MSXRwaOptionalRepository(market: MSXRwaOptionalMarket.futures),
        _isLoggedIn = isLoggedIn ?? MSXUserInfoManager().isLogin;

  final MSXRwaFuturesStarClient _client;
  final MSXRwaOptionalRepository _local;
  final bool Function() _isLoggedIn;

  static const eventPage = MSXRwaOptionalRepository.futuresEvent;

  Future<List<String>> symbols() async {
    final source = _isLoggedIn() ? await _client.list() : _local.symbols();
    return [
      for (final symbol in source)
        if (msxRwaFuturesSymbolKey(symbol).isNotEmpty)
          msxRwaFuturesSymbolKey(symbol),
    ];
  }

  /// 加入收藏。登录走单个添加接口，该接口不区分资产类型。
  Future<void> add(String symbol) async {
    final key = msxRwaFuturesSymbolKey(symbol);
    if (key.isEmpty) {
      return;
    }
    if (!_isLoggedIn()) {
      _local.add(key);
      return;
    }
    await _client.add(key);
  }

  /// 取消收藏。登录走单个取消接口，该接口不区分资产类型。
  Future<void> remove(String symbol) async {
    final key = msxRwaFuturesSymbolKey(symbol);
    if (key.isEmpty) {
      return;
    }
    if (!_isLoggedIn()) {
      _local.remove(key);
      return;
    }
    await _client.remove(key);
  }

  /// 置顶后按新顺序整表保存。登录时 update 必须带 assetType=rwa，否则只会覆盖普通合约收藏。
  Future<void> top(String symbol) async {
    final key = msxRwaFuturesSymbolKey(symbol);
    if (key.isEmpty) {
      return;
    }
    await replace(topRwaOptionalSymbol(await symbols(), key));
  }

  /// 批量添加、拖拽和编辑页完成都是整表覆盖。
  Future<void> replace(List<String> symbols) async {
    final next = [
      for (final symbol in symbols)
        if (msxRwaFuturesSymbolKey(symbol).isNotEmpty)
          msxRwaFuturesSymbolKey(symbol),
    ];
    if (!_isLoggedIn()) {
      _local.replace(next);
      return;
    }
    await _client.replace(next);
  }
}
