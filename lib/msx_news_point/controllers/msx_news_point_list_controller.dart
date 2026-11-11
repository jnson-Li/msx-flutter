import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';

/// 麦点列表页业务控制器
/// 管理分类列表加载状态、下拉刷新与并发网络请求 ticket 防旧覆盖
class MSXNewsPointListController extends GetxController {
  final MSXNewsPointRepository _repository;

  MSXNewsPointListController({MSXNewsPointRepository? repository})
      : _repository = repository ?? MSXNewsPointRepository();

  /// 页面加载状态
  final RxBool isLoading = true.obs;

  /// 网络或业务异常状态
  final RxBool isError = false.obs;

  /// 分类文章分组列表
  final RxList<MSXNewsPointSection> sections = <MSXNewsPointSection>[].obs;

  /// 请求序列号（防止并发重复刷新时旧结果覆盖新结果）
  int _ticket = 0;

  @override
  void onInit() {
    super.onInit();
    loadSections();
  }

  /// 加载麦点分类文章列表
  Future<void> loadSections({bool isRefresh = false}) async {
    final currentTicket = ++_ticket;

    if (!isRefresh) {
      isLoading.value = true;
    }
    isError.value = false;

    try {
      final result = await _repository.getClassifyPosition();

      // 如果当前请求已不是最新发起的请求，则丢弃旧结果
      if (currentTicket != _ticket) return;

      sections.assignAll(result);
      isError.value = false;
    } catch (_) {
      if (currentTicket != _ticket) return;
      isError.value = true;
    } finally {
      if (currentTicket == _ticket) {
        isLoading.value = false;
      }
    }
  }

  /// 下拉刷新回调
  Future<void> onRefresh() async {
    await loadSections(isRefresh: true);
  }
}
