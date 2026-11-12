import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_page_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_paging_controller.dart';

/// 麦点 Section 列表页控制器：按分类分页加载文章
class MSXNewsPointSectionController
    extends MSXNewsPointPagingController<MSXNewsPointArticleItem> {
  final MSXNewsPointRepository _repository;

  /// 分类 key（接口 `class_key`）
  final String classKey;

  /// 列表展示配置；由首页 More 传入，深链进入时使用默认配置
  final MSXNewsPointSectionConfig config;

  /// 是否为精选列表（首页 Featured Insights 的 More）：数据来自精选接口，
  /// 该接口无分页参数，首屏一次拉取后不再加载更多
  final bool isFeatured;

  MSXNewsPointSectionController({
    required this.classKey,
    this.config = MSXNewsPointSectionConfig.fallback,
    this.isFeatured = false,
    MSXNewsPointRepository? repository,
  }) : _repository = repository ?? MSXNewsPointRepository();

  /// 精选列表不依赖分类 key，其余分类 key 为空时不发请求，直接进入错误态
  bool get isValid => isFeatured || classKey.trim().isNotEmpty;

  @override
  String get logTag =>
      'MSXNewsPointSectionController(classKey=$classKey, featured=$isFeatured)';

  @override
  void onInit() {
    super.onInit();
    reload();
  }

  @override
  Future<void> reload({bool isRefresh = false}) async {
    if (!isValid) {
      isLoading.value = false;
      isError.value = true;
      return;
    }
    await super.reload(isRefresh: isRefresh);
  }

  @override
  Future<MSXNewsPointPageResult<MSXNewsPointArticleItem>> fetchPage(
      int page, int size) async {
    if (isFeatured) {
      if (page > 1) {
        return MSXNewsPointPageResult(
            list: const [], page: page, hasMore: false);
      }
      final items = await _repository.getSelectedArticles(size: size);
      return MSXNewsPointPageResult(list: items, page: page, hasMore: false);
    }
    return _repository.getClassifyArticles(
        classKey: classKey, page: page, size: size);
  }
}
