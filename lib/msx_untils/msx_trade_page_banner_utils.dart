import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';



typedef TradeBannerFetcher = Future<List<MSXHomeBannerModel>?> Function({
  required int actType,
  required int coordinate,
});

class MSXTradePageBannerUtils {
  MSXTradePageBannerUtils({TradeBannerFetcher? bannerFetcher})
      : _bannerFetcher = bannerFetcher;

  final TradeBannerFetcher? _bannerFetcher;
  final String spotTradeBannerListKey = 'spotTradeBannerListKey';
  final String futureTradeBannerListKey = 'futureTradeBannerListKey';

  List<String> _safeGetReadList(String key) {
    try {
      return List<String>.from(MSXMMKVUtil.getStringList(key) ?? const <String>[]);
    } catch (_) {
      return <String>[];
    }
  }

  void _safeSetReadList(String key, List<String> list) {
    try {
      MSXMMKVUtil.setStringList(key, list);
    } catch (_) {}
  }

  /// 获取热门活动 [pushPage] 页面 [1:现货; 2:合约]，登录与未登录态均展示
  Future<List<MSXHomeBannerModel>?> getBannerList(int page) async {
    String key;
    if (page == 1) {
      key = spotTradeBannerListKey;
    } else {
      key = futureTradeBannerListKey;
    }
    final coordinate = page == 1 ? 4 : 3;
    final List<MSXHomeBannerModel> originList = (_bannerFetcher != null
            ? await _bannerFetcher!(actType: 2, coordinate: coordinate)
            : await MSXHomeRepository()
                .getBannerList(actType: 2, coordinate: coordinate)) ??
        <MSXHomeBannerModel>[];

    final savedReadList = _safeGetReadList(key);

    final availableList = <MSXHomeBannerModel>[];
    for (final activity in originList) {
      final id = activity.bannerId?.trim();
      if (id == null || id.isEmpty || !savedReadList.contains(id)) {
        availableList.add(activity);
      }
    }
    return availableList;
  }

  Future<void> closeAllBanner(
      int page, List<MSXHomeBannerModel> list) async {
    String key;
    if (page == 1) {
      key = spotTradeBannerListKey;
    } else {
      key = futureTradeBannerListKey;
    }

    final savedReadList = _safeGetReadList(key);
    for (final activity in list) {
      final id = activity.bannerId?.trim();
      if (id != null && id.isNotEmpty && !savedReadList.contains(id)) {
        savedReadList.add(id);
      }
    }
    _safeSetReadList(key, savedReadList);
  }

  Future<void> closeBanner(
      int page, MSXHomeBannerModel banner) async {
    String key;
    if (page == 1) {
      key = spotTradeBannerListKey;
    } else {
      key = futureTradeBannerListKey;
    }

    final savedReadList = _safeGetReadList(key);
    final id = banner.bannerId?.trim();
    if (id != null && id.isNotEmpty && !savedReadList.contains(id)) {
      savedReadList.add(id);
    }
    _safeSetReadList(key, savedReadList);
  }
}
