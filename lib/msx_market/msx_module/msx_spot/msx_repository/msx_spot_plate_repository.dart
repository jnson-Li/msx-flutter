import 'dart:async';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

class MSXSpotPlateRepository {
  static List<CexSpotPlate>? _cache;
  static Future<List<CexSpotPlate>>? _inflight;
  static String? _cacheLang;

  String _resolveMarketLanguage() {
    return MSXAppInfoManager().appInfo?.lang ?? 'en';
  }

  Future<List<CexSpotPlate>> getSpotPlateList(
      {bool forceRefresh = false}) async {
    final String lang = _resolveMarketLanguage();

    // 语言变化则使缓存失效，切换语言时重新获取
    if (_cacheLang != lang) {
      _cache = null;
      _inflight = null;
      _cacheLang = lang;
    }

    if (forceRefresh) {
      _cache = null;
    }
    if (_cache != null) {
      return _cache!;
    }
    if (_inflight != null) {
      return await _inflight!;
    }

    _inflight = (() async {
      try {
        final List<CexSpotPlate>? values = await MSXQuotaRepo().obtainPlateListV2();
        _cache = values ?? const <CexSpotPlate>[];
        return _cache!;
      } catch (_) {
        return _cache ?? const <CexSpotPlate>[];
      } finally {
        _inflight = null;
      }
    })();

    return await _inflight!;
  }

  void invalidate() {
    _cache = null;
  }
}
