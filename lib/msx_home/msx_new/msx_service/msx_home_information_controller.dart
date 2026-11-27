import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_announcement_repository.dart';

/// 单个公告分类的内存缓存：切回时先展示，再静默拉第一页更新。
class _MSXAnnouncementCategoryCache {
  _MSXAnnouncementCategoryCache({
    required this.notices,
    required this.page,
    required this.hasMore,
  });

  List<MSXHomeAnnouncement> notices;
  int page;
  bool hasMore;
}

/// 首页资讯状态独立于登录态，避免过期请求覆盖刷新结果。
class MSXHomeInformationController extends ChangeNotifier {
  MSXHomeInformationController(
      {Future<List<MSXNewsPointArticleItem>> Function()? loadNews,
      MSXHomeAnnouncementRepository? announcements,
      this.newsRepository})
      : _announcements = announcements ?? MSXHomeAnnouncementRepository(),
        _loadNews = loadNews ??
            (() => MSXNewsPointRepository().getSelectedArticles(size: 20));
  final Future<List<MSXNewsPointArticleItem>> Function() _loadNews;
  final MSXHomeAnnouncementRepository _announcements;
  final MSXNewsPointRepository? newsRepository;
  int newsRevision = 0;
  MSXHomeAnnouncementRepository get announcementRepository => _announcements;
  List<MSXHomeAnnouncementCategory> categories = [];
  List<MSXHomeAnnouncement> notices = [];
  MSXHomeAnnouncementCategory? category;
  bool noticeLoading = false;
  bool noticeFailed = false;
  int _noticeVersion = 0;
  int _noticePage = 1;
  bool hasMoreNotices = false;
  final Map<int, _MSXAnnouncementCategoryCache> _noticeCache = {};
  int selected = 0;
  bool loading = false;
  bool failed = false;
  bool _disposed = false;
  int _version = 0;
  List<MSXNewsPointArticleItem> articles = [];

  void _applyNoticeCache(_MSXAnnouncementCategoryCache cache) {
    notices = List<MSXHomeAnnouncement>.of(cache.notices);
    _noticePage = cache.page;
    hasMoreNotices = cache.hasMore;
  }

  void _storeNoticeCache(int categoryId) {
    _noticeCache[categoryId] = _MSXAnnouncementCategoryCache(
      notices: List<MSXHomeAnnouncement>.of(notices),
      page: _noticePage,
      hasMore: hasMoreNotices,
    );
  }

  /// 横滑预览用：返回该分类缓存；从未加载过为 null（与已加载的空列表区分）。
  List<MSXHomeAnnouncement>? cachedNoticesOf(int categoryId) {
    final cache = _noticeCache[categoryId];
    if (cache == null) {
      return null;
    }
    return List<MSXHomeAnnouncement>.of(cache.notices);
  }

  /// 加载或切换公告分类。
  ///
  /// 已缓存的分类先回填列表（无全屏 loading），再静默请求第一页；无缓存时仍展示 loading。
  Future<void> loadAnnouncements({
    MSXHomeAnnouncementCategory? target,
    int? preferredCategoryId,
  }) async {
    final version = ++_noticeVersion;
    noticeFailed = false;
    var usedCache = false;

    if (target != null) {
      category = target;
      final cached = _noticeCache[target.id];
      if (cached != null) {
        _applyNoticeCache(cached);
        noticeLoading = false;
        usedCache = true;
      } else {
        notices = [];
        _noticePage = 1;
        hasMoreNotices = false;
        noticeLoading = true;
      }
      notifyListeners();
    } else if (notices.isEmpty) {
      noticeLoading = true;
      notifyListeners();
    } else {
      // 下拉刷新等：保留当前列表，静默更新，避免白屏转圈。
      noticeLoading = false;
      usedCache = true;
      notifyListeners();
    }

    try {
      final loaded =
          categories.isEmpty ? await _announcements.categories() : categories;
      if (_disposed || version != _noticeVersion) return;
      categories = loaded;
      MSXHomeAnnouncementCategory? preferred;
      for (final item in loaded) {
        if (item.id == preferredCategoryId) {
          preferred = item;
          break;
        }
      }
      final current = target ??
          preferred ??
          category ??
          (loaded.isEmpty ? null : loaded.first);
      category = current;

      // 语言切换等路径在分类列表返回后才确定 current，此时再尝试回填缓存。
      if (!usedCache && current != null) {
        final cached = _noticeCache[current.id];
        if (cached != null) {
          _applyNoticeCache(cached);
          noticeLoading = false;
          usedCache = true;
          notifyListeners();
        }
      }

      final rows = current == null
          ? <MSXHomeAnnouncement>[]
          : await _announcements.articles(current.id);
      if (_disposed || version != _noticeVersion) return;
      notices = rows;
      _noticePage = 1;
      hasMoreNotices = rows.length == 10;
      if (current != null) {
        _storeNoticeCache(current.id);
      }
    } catch (error) {
      if (_disposed || version != _noticeVersion) return;
      // 静默刷新失败时保留缓存内容，仅冷启动/无缓存失败才标错误态。
      if (notices.isEmpty) {
        noticeFailed = true;
      }
      logger.e('Home announcement request failed: ${error.runtimeType}');
    } finally {
      if (!_disposed && version == _noticeVersion) {
        noticeLoading = false;
        notifyListeners();
      }
    }
  }

  /// 分类、公告和麦点均为服务端多语言数据，切换后丢弃旧语言结果。
  void reloadForLanguage() {
    final previousCategoryId = category?.id;
    _noticeVersion++;
    _version++;
    categories = [];
    category = null;
    notices = [];
    articles = [];
    _noticePage = 1;
    hasMoreNotices = false;
    _noticeCache.clear();
    noticeLoading = false;
    noticeFailed = false;
    loading = false;
    failed = false;
    newsRevision++;
    notifyListeners();
    unawaited(loadAnnouncements(preferredCategoryId: previousCategoryId));
  }

  Future<void> loadMoreAnnouncements() async {
    final current = category;
    if (current == null || noticeLoading || !hasMoreNotices) return;
    final version = ++_noticeVersion;
    noticeLoading = true;
    noticeFailed = false;
    notifyListeners();
    try {
      final rows =
          await _announcements.articles(current.id, page: _noticePage + 1);
      if (_disposed || version != _noticeVersion) return;
      notices = [...notices, ...rows];
      _noticePage++;
      hasMoreNotices = rows.length == 10;
      _storeNoticeCache(current.id);
    } catch (error) {
      if (_disposed || version != _noticeVersion) return;
      noticeFailed = true;
      logger.e('Home announcement next page failed: ${error.runtimeType}');
    } finally {
      if (!_disposed && version == _noticeVersion) {
        noticeLoading = false;
        notifyListeners();
      }
    }
  }

  void select(int index) {
    if (selected == index) return;
    selected = index;
    notifyListeners();
  }

  MSXHomeAnnouncementCategory? adjacentCategory(int direction) {
    final index = categories.indexWhere((item) => item.id == category?.id);
    final next = index + direction;
    if (index < 0 || next < 0 || next >= categories.length) return null;
    return categories[next];
  }

  void reloadNewsView() {
    newsRevision++;
    notifyListeners();
  }

  Future<void> refresh() async {
    final version = ++_version;
    loading = true;
    failed = false;
    notifyListeners();
    try {
      final result = await _loadNews();
      if (_disposed || version != _version) return;
      articles = result;
    } catch (error) {
      if (_disposed || version != _version) return;
      failed = true;
      logger.e('Home news request failed: ${error.runtimeType}');
    } finally {
      if (!_disposed && version == _version) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _version++;
    _noticeVersion++;
    super.dispose();
  }
}
