import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_flash_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_page_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_paging_controller.dart';

/// 麦点快讯时间流控制器：分页加载快讯，并维护每条快讯的展开状态
///
/// 展开状态以快讯 ID 保存在控制器中，列表滚动回收与加载更多后都能保持；
/// 下拉刷新后只保留仍在列表中的 ID，避免集合无限增长。
class MSXNewsPointFlashController
    extends MSXNewsPointPagingController<MSXNewsPointFlash> {
  final MSXNewsPointRepository _repository;

  MSXNewsPointFlashController({MSXNewsPointRepository? repository})
      : _repository = repository ?? MSXNewsPointRepository();

  /// 已展开的快讯 ID
  final RxSet<int> expandedIds = <int>{}.obs;

  @override
  String get logTag => 'MSXNewsPointFlashController';

  @override
  void onInit() {
    super.onInit();
    reload();
  }

  bool isExpanded(int id) => expandedIds.contains(id);

  /// 切换单条快讯的展开状态，不影响其他条目
  void toggle(int id) {
    if (!expandedIds.remove(id)) expandedIds.add(id);
  }

  @override
  void onItemsReplaced(List<MSXNewsPointFlash> items) {
    final ids = items.map((e) => e.id).toSet();
    expandedIds.removeWhere((id) => !ids.contains(id));
  }

  @override
  Future<MSXNewsPointPageResult<MSXNewsPointFlash>> fetchPage(
          int page, int size) =>
      _repository.getMarketFlashPage(page: page, size: size);
}
