import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_page_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_paging_controller.dart';
import 'package:msx/msx_news_point/services/msx_news_point_search_history_store.dart';

/// 麦点搜索控制器
///
/// - 未提交关键词时展示最近搜索与热搜；提交后分页展示搜索结果；
/// - 提交时记录历史（去重置顶、上限 50 条），空关键词不请求；
/// - 连续提交时旧关键词的结果由分页基类的 ticket 丢弃，不会覆盖新结果；
/// - 热搜失败只隐藏热搜区块。
class MSXNewsPointSearchController
    extends MSXNewsPointPagingController<MSXNewsPointArticleItem> {
  final MSXNewsPointRepository _repository;
  final MSXNewsPointSearchHistoryStore _historyStore;

  MSXNewsPointSearchController({
    MSXNewsPointRepository? repository,
    MSXNewsPointSearchHistoryStore? historyStore,
  })  : _repository = repository ?? MSXNewsPointRepository(),
        _historyStore = historyStore ?? MSXNewsPointSearchHistoryStore();

  /// 当前已提交的关键词；为空表示展示搜索首页（历史 + 热搜）
  final RxString keyword = ''.obs;

  /// 最近搜索
  final RxList<String> history = <String>[].obs;

  /// 热门搜索文章
  final RxList<MSXNewsPointArticleItem> hotArticles =
      <MSXNewsPointArticleItem>[].obs;

  bool get isSearching => keyword.value.isNotEmpty;

  @override
  String get logTag => 'MSXNewsPointSearchController';

  @override
  void onInit() {
    super.onInit();
    // 未搜索时不展示结果区的加载态
    isLoading.value = false;
    history.assignAll(_historyStore.read());
    loadHot();
  }

  /// 加载热搜；失败时保留已有数据
  Future<void> loadHot() async {
    try {
      hotArticles.assignAll(await _repository.getHotSearch());
    } catch (error) {
      debugPrint('$logTag loadHot failed: ${error.runtimeType}');
    }
  }

  /// 提交搜索：记录历史并加载第一页结果
  Future<void> submit(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;
    history.assignAll(_historyStore.add(trimmed));
    keyword.value = trimmed;
    items.clear();
    await reload();
  }

  /// 清空关键词，回到搜索首页（历史 + 热搜）
  void clearKeyword() {
    invalidatePending();
    keyword.value = '';
    items.clear();
    hasMore.value = false;
    isError.value = false;
    isLoading.value = false;
  }

  /// 清空搜索历史
  void clearHistory() {
    _historyStore.clear();
    history.clear();
  }

  @override
  Future<MSXNewsPointPageResult<MSXNewsPointArticleItem>> fetchPage(
          int page, int size) =>
      _repository.searchArticles(
          keyword: keyword.value, page: page, size: size);
}
