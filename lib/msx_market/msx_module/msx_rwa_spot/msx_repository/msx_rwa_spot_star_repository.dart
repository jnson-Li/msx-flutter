import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';

/// RWA 现货收藏接口。单条添加、取消与现货相同；列表和整表保存额外带 assetType=1。
abstract class MSXRwaSpotStarClient {
  Future<List<String>> list();

  Future<void> add(String symbol);

  Future<void> remove(String symbol);

  Future<void> replace(List<String> symbols);
}

class MSXRwaSpotStarHttpClient implements MSXRwaSpotStarClient {
  @override
  Future<List<String>> list() async {
    final result = await MSXSpotRepository().getSymbolStar(
      assetType: msxRwaSpotAssetType,
    );
    return [
      for (final item in result ?? const [])
        if ((item.symbol ?? '').isNotEmpty) item.symbol!,
    ];
  }

  @override
  Future<void> add(String symbol) async {
    await MSXSpotRepository().addSymbolStar(symbol: symbol);
  }

  @override
  Future<void> remove(String symbol) async {
    await MSXSpotRepository().deleteSymbolStar(symbol: symbol);
  }

  @override
  Future<void> replace(List<String> symbols) {
    return MSXSpotRepository().editSymbolStar(
      symbols: symbols.join(','),
      assetType: msxRwaSpotAssetType,
    );
  }
}

/// RWA 现货自选。已登录走收藏接口，未登录仍写本地，避免和币币自选混在一起。
class MSXRwaSpotStarRepository {
  MSXRwaSpotStarRepository({
    MSXRwaSpotStarClient? client,
    MSXRwaOptionalRepository? local,
    bool Function()? isLoggedIn,
  })  : _client = client ?? MSXRwaSpotStarHttpClient(),
        _local = local ??
            MSXRwaOptionalRepository(market: MSXRwaOptionalMarket.spot),
        _isLoggedIn = isLoggedIn ?? MSXUserInfoManager().isLogin;

  final MSXRwaSpotStarClient _client;
  final MSXRwaOptionalRepository _local;
  final bool Function() _isLoggedIn;

  static const eventPage = MSXRwaOptionalRepository.spotEvent;

  Future<List<String>> symbols() async {
    final source = _isLoggedIn() ? await _client.list() : _local.symbols();
    return [
      for (final symbol in source)
        if (msxRwaSpotSymbolKey(symbol).isNotEmpty) msxRwaSpotSymbolKey(symbol),
    ];
  }

  /// 加入收藏。登录走单个添加接口，该接口不区分资产类型。
  Future<void> add(String symbol) async {
    final key = msxRwaSpotSymbolKey(symbol);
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
    final key = msxRwaSpotSymbolKey(symbol);
    if (key.isEmpty) {
      return;
    }
    if (!_isLoggedIn()) {
      _local.remove(key);
      return;
    }
    await _client.remove(key);
  }

  /// 置顶后按新顺序整表保存。登录时 edit 必须带 assetType=1，否则只会覆盖币币收藏。
  Future<void> top(String symbol) async {
    final key = msxRwaSpotSymbolKey(symbol);
    if (key.isEmpty) {
      return;
    }
    await replace(topRwaOptionalSymbol(await symbols(), key));
  }

  /// 批量添加、拖拽和编辑页完成都是整表覆盖。
  Future<void> replace(List<String> symbols) async {
    final next = [
      for (final symbol in symbols)
        if (msxRwaSpotSymbolKey(symbol).isNotEmpty) msxRwaSpotSymbolKey(symbol),
    ];
    if (!_isLoggedIn()) {
      _local.replace(next);
      return;
    }
    await _client.replace(next);
  }
}
