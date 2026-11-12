import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_flash_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_flash_controller.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_day_grouping.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_flash_item.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_list_footer.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_refresh.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_state_view.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 麦点市场快讯时间流（首页 Market News 区块 More 或快讯条目进入）
///
/// 内容按日期分组、组内倒序；每条快讯原地展开 / 收起，第一阶段不提供快讯独立详情页。
class MSXNewsPointFlashPage extends StatefulWidget {
  const MSXNewsPointFlashPage({super.key});

  @override
  State<MSXNewsPointFlashPage> createState() => _MSXNewsPointFlashPageState();
}

class _MSXNewsPointFlashPageState extends State<MSXNewsPointFlashPage> {
  late final String controllerTag;
  late final MSXNewsPointFlashController controller;

  @override
  void initState() {
    super.initState();
    controllerTag = 'news_point_flash_${identityHashCode(this)}';
    controller = Get.put(MSXNewsPointFlashController(), tag: controllerTag);
  }

  @override
  void dispose() {
    Get.delete<MSXNewsPointFlashController>(tag: controllerTag);
    super.dispose();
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
              children: [
                MSXNewsPointStateView.empty(context,
                    message: context.l10n().news_point_no_flash),
              ],
            ),
          );
        }
        return _buildTimeline(items);
      }),
    );
  }

  /// 时间轴列表：日期标题与快讯条目拼成扁平行，展开状态只监听控制器中的 ID 集合
  Widget _buildTimeline(List<MSXNewsPointFlash> items) {
    final colors = context.cvColors();
    final rows = msxNewsPointGroupByDay<MSXNewsPointFlash>(
        items, (e) => MSXNewsPointTimeHelper.parseTimestamp(e.ctime));

    return MSXNewsPointRefresh(
      onRefresh: () => controller.reload(isRefresh: true),
      // 触底监听交给刷新组件挂在 SmartRefresher 外层，child 必须直接是列表
      onScrollNotification: (notification) {
        if (msxNewsPointShouldLoadMore(notification)) controller.loadMore();
        return false;
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8),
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
            // 日期标题：与时间轴间距 20；分组之间的 40 由上一分组末条的底部留白提供
            return Padding(
              padding: EdgeInsets.fromLTRB(16, index == 0 ? 8 : 0, 16, 20),
              child: Text(
                MSXNewsPointTimeHelper.formatGroupHeaderLocalized(
                    context, row.day!),
                style: TextStyle(
                  color: colors.textFirst,
                  fontSize: 14,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }
          final flash = row.item as MSXNewsPointFlash;
          return Obx(() => MSXNewsPointFlashItem(
                key: ValueKey('news_point_flash_${flash.id}'),
                flash: flash,
                isLastInGroup: row.isLastInGroup,
                expanded: controller.isExpanded(flash.id),
                onToggle: () => controller.toggle(flash.id),
              ));
        },
      ),
    );
  }
}
