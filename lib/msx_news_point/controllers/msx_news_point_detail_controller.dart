import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';

/// 麦点文章详情业务控制器
/// 负责文章详情加载、入参校验与错误状态管理，详情成功后加载相关文章
class MSXNewsPointDetailController extends GetxController {
  final MSXNewsPointRepository _repository;

  MSXNewsPointDetailController({MSXNewsPointRepository? repository})
      : _repository = repository ?? MSXNewsPointRepository();

  /// 详情加载状态
  final RxBool isLoading = true.obs;

  /// 加载失败状态
  final RxBool isError = false.obs;

  /// 文章详情数据实体
  final Rxn<MSXNewsPointDetailModel> detail = Rxn<MSXNewsPointDetailModel>();

  /// 相关文章；为空时页面不渲染该区块
  final RxList<MSXNewsPointArticleItem> relatedArticles =
      <MSXNewsPointArticleItem>[].obs;

  /// 请求序列号
  int _ticket = 0;

  /// 请求文章详情数据
  Future<void> loadDetail(int articleId) async {
    // 外部传入文章 ID 合法性强校验
    if (articleId <= 0) {
      isError.value = true;
      isLoading.value = false;
      return;
    }

    final currentTicket = ++_ticket;
    isLoading.value = true;
    isError.value = false;

    try {
      final result = await _repository.getArticleDetail(id: articleId);

      if (currentTicket != _ticket) return;

      if (result != null) {
        detail.value = result;
        isError.value = false;
        _loadRelated(articleId, currentTicket);
      } else {
        isError.value = true;
      }
    } catch (_) {
      if (currentTicket != _ticket) return;
      isError.value = true;
    } finally {
      if (currentTicket == _ticket) {
        isLoading.value = false;
      }
    }
  }

  /// 加载相关文章：辅助区块，失败时只隐藏该区块，不影响详情展示
  Future<void> _loadRelated(int articleId, int ticket) async {
    try {
      final list = await _repository.getRelatedArticles(articleId: articleId);
      if (ticket != _ticket) return;
      relatedArticles.assignAll(list);
    } catch (error) {
      if (ticket != _ticket) return;
      debugPrint(
          'MSXNewsPointDetailController loadRelated failed: articleId=$articleId, ${error.runtimeType}');
      relatedArticles.clear();
    }
  }
}
