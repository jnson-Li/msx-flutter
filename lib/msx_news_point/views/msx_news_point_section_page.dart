import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_section_controller.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_day_grouping.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_article_card.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_list_footer.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_refresh.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_state_view.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 麦点 Section 列表页（首页区块 More 进入）
///
/// 一套实现覆盖所有分类：是否按日期分组、meta 类型由分类配置决定；AppBar 与设计稿一致统一显示「麦点」。
/// 列表规则：标题 1 行、摘要 2 行，无卡片底与分割线，条目间留白，日期分组之间额外加大间距。
class MSXNewsPointSectionPage extends StatefulWidget {
  /// 分类 key（接口 `class_key`），非精选模式且为空时页面展示错误态
  final String classKey;
  final MSXNewsPointSectionConfig config;

  /// 是否为精选列表（首页 Featured Insights 的 More 进入），数据来自精选接口
  final bool isFeatured;

  const MSXNewsPointSectionPage({
    super.key,
    required this.classKey,
    this.config = MSXNewsPointSectionConfig.fallback,
    this.isFeatured = false,
  });

  @override
  State<MSXNewsPointSectionPage> createState() =>
      _MSXNewsPointSectionPageState();
}

class _MSXNewsPointSectionPageState extends State<MSXNewsPointSectionPage> {
  late final String controllerTag;
  late final MSXNewsPointSectionController controller;

  @override
  void initState() {
    super.initState();
    controllerTag = 'news_point_section_${identityHashCode(this)}';
    controller = Get.put(
      MSXNewsPointSectionController(
        classKey: widget.classKey,
        config: widget.config,
        isFeatured: widget.isFeatured,
      ),
      tag: controllerTag,
    );
  }

  @override
  void dispose() {
    Get.delete<MSXNewsPointSectionController>(tag: controllerTag);
    super.dispose();
  }

  void _onItemTap(MSXNewsPointArticleItem item) {
    if (item.isFlash) {
      MSXNewsPointRouters.openFlash(context);
    } else if (item.articleId > 0) {
      MSXNewsPointRouters.openDetail(context, item.articleId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().news_m_point_title,
        backgroundColor: colors.bgFirst,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const MSXNewsPointSkeletonWidget(isDetail: false);
        }
        if (controller.isError.value) {
          return Center(
            child: MSXNewsPointStateView.error(context,
                onRetry: () => controller.reload()),
          );
        }
        final items = controller.items.toList();
        if (items.isEmpty) {
          return MSXNewsPointRefresh(
            onRefresh: () => controller.reload(isRefresh: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [MSXNewsPointStateView.empty(context)],
            ),
          );
        }
        return _buildList(items);
      }),
    );
  }

  /// 列表区域：下拉刷新 + 触底加载更多；按配置决定是否插入日期分组标题
  Widget _buildList(List<MSXNewsPointArticleItem> items) {
    final colors = context.cvColors();
    final config = widget.config;
    final rows = config.groupedByDate
        ? msxNewsPointGroupByDay<MSXNewsPointArticleItem>(
            items, (e) => MSXNewsPointTimeHelper.parseTimestamp(e.ctime))
        : [
            for (final item in items)
              MSXNewsPointDayRow<MSXNewsPointArticleItem>.item(item,
                  isLastInGroup: false),
          ];

    return MSXNewsPointRefresh(
      onRefresh: () => controller.reload(isRefresh: true),
      // 触底监听交给刷新组件挂在 SmartRefresher 外层，child 必须直接是列表
      onScrollNotification: (notification) {
        if (msxNewsPointShouldLoadMore(notification)) controller.loadMore();
        return false;
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        // 设计稿：内容距导航栏 24（列表上 16 + 条目上 8），条目间 16
        padding: const EdgeInsets.only(top: 16),
        itemCount: rows.length + 1,
        itemBuilder: (context, index) {
          if (index == rows.length) {
            return Obx(() => MSXNewsPointListFooter(
                  isLoadingMore: controller.isLoadingMore.value,
                  loadMoreFailed: controller.loadMoreFailed.value,
                  onRetry: controller.loadMore,
                ));
          }
          final row = rows[index];
          if (row.isHeader) {
            // 日期分组标题：组间距 24（上一条底部 8 + 标题上 16），标题与首条间距 16（标题下 8 + 条目上 8）
            return Padding(
              padding: EdgeInsets.fromLTRB(16, index == 0 ? 8 : 16, 16, 8),
              child: Text(
                MSXNewsPointTimeHelper.formatGroupHeaderLocalized(
                    context, row.day!,
                    withWeekday: true),
                style: TextStyle(
                  color: colors.textFirst,
                  fontSize: 14,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }
          final item = row.item as MSXNewsPointArticleItem;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: MSXNewsPointArticleCard(
              item: item,
              metaKind: config.listMetaKind,
              onTap: () => _onItemTap(item),
            ),
          );
        },
      ),
    );
  }
}
