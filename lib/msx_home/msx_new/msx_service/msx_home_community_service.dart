import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_community_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_community_cache.dart';

class MSXHomeCommunityService {
  MSXHomeCommunityService({MSXHomeRepository? repository, MSXHomeCommunityCache? cache})
      : _repo = repository ?? MSXHomeRepository(),
        _cache = cache ?? MSXHomeCommunityCache();
  final MSXHomeRepository _repo;
  final MSXHomeCommunityCache _cache;

  // 仅返回缓存（可能为 null）
  List<MSXCommunityModel>? getCachedDiscover() => _cache.getDiscover();
  List<MSXHomeArticleModel>? getCachedAnnouncements() => _cache.getAnnouncements();

  /// Discover：缓存优先
  Future<List<MSXCommunityModel>> fetchDiscover({int limit = 10, bool forceRefresh = false}) async {
    try {
      if (!forceRefresh) {
        final cached = _cache.getDiscover();
        if (cached != null && cached.isNotEmpty) {
          return cached.take(limit).toList();
        }
      }
      final list = await _repo.getCommunityList() ?? <MSXCommunityModel>[];
      await _cache.saveDiscover(list);
      return list.take(limit).toList();
    } catch (e) {
      logger.e('MSXHomeCommunityService.fetchDiscover error: $e');
      return _cache.getDiscover() ?? <MSXCommunityModel>[];
    }
  }

  /// 强制从网络刷新 Discover
  Future<List<MSXCommunityModel>> refreshDiscover({int limit = 10}) async {
    try {
      final list = await _repo.getCommunityList() ?? <MSXCommunityModel>[];
      await _cache.saveDiscover(list);
      return list.take(limit).toList();
    } catch (e) {
      logger.e('MSXHomeCommunityService.refreshDiscover error: $e');
      return _cache.getDiscover() ?? <MSXCommunityModel>[];
    }
  }

  /// Announcements：缓存优先
  Future<List<MSXHomeArticleModel>> fetchAnnouncements({int limit = 20, bool forceRefresh = false}) async {
    try {
      if (!forceRefresh) {
        final cached = _cache.getAnnouncements();
        if (cached != null && cached.isNotEmpty) {
          return cached.take(limit).toList();
        }
      }
      final list = await _repo.getZendeskArticles() ?? <MSXHomeArticleModel>[];
      await _cache.saveAnnouncements(list);
      return list.take(limit).toList();
    } catch (e) {
      logger.e('MSXHomeCommunityService.fetchAnnouncements error: $e');
      if (forceRefresh) {
        rethrow;
      }
      return _cache.getAnnouncements() ?? <MSXHomeArticleModel>[];
    }
  }

  /// 强制从网络刷新 Announcements
  Future<List<MSXHomeArticleModel>> refreshAnnouncements({int limit = 20}) async {
    try {
      final list = await _repo.getZendeskArticles() ?? <MSXHomeArticleModel>[];
      await _cache.saveAnnouncements(list);
      return list.take(limit).toList();
    } catch (e) {
      logger.e('MSXHomeCommunityService.refreshAnnouncements error: $e');
      rethrow;
    }
  }
}
