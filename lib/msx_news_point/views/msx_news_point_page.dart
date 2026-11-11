import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_list_controller.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_item_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';

/// 麦点资讯列表页面
/// 呈现分类置顶文章流，支持下拉刷新与异常重试
class MSXNewsPointPage extends StatefulWidget {
  const MSXNewsPointPage({Key? key}) : super(key: key);

  @override
  State<MSXNewsPointPage> createState() => _MSXNewsPointPageState();
}

class _MSXNewsPointPageState extends State<MSXNewsPointPage> {
  late final MSXNewsPointListController controller;

  @override
  void initState() {
    super.initState();
    // 页面进入时初始化 Controller，页面销毁时严格释放
    controller = Get.put(MSXNewsPointListController());
  }

  @override
  void dispose() {
    Get.delete<MSXNewsPointListController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: AppBar(
        title: Text(
          context.l10n().news_m_point_title,
          style: TextStyle(
            color: colors.textFirst,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        backgroundColor: colors.bgFirst,
        elevation: 0,
        leading: IconButton(
          icon:
              Icon(Icons.arrow_back_ios_new, color: colors.textFirst, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Obx(() {
        // 1. 加载中状态：展示骨架屏
        if (controller.isLoading.value) {
          return const MSXNewsPointSkeletonWidget(isDetail: false);
        }

        // 2. 异常失败状态：展示重试按钮
        if (controller.isError.value) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.wifi_off_rounded, size: 48, color: colors.textThird),
                const SizedBox(height: 12),
                Text(
                  context.l10n().connection_failed_try_again,
                  style: TextStyle(color: colors.textSecond, fontSize: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.main,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () => controller.loadSections(),
                  child: Text(context.l10n().reload_again,
                      style: const TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        }

        // 3. 空数据状态
        if (controller.sections.isEmpty) {
          return Center(
            child: Text(
              context.l10n().no_data,
              style: TextStyle(color: colors.textThird, fontSize: 14),
            ),
          );
        }

        // 4. 正常数据流：支持下拉刷新
        return RefreshIndicator(
          color: colors.main,
          onRefresh: controller.onRefresh,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: controller.sections.length,
            itemBuilder: (context, sectionIndex) {
              final section = controller.sections[sectionIndex];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 分组分类标题（如 "2026年10月28日"）
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 8),
                    child: Text(
                      section.title,
                      style: TextStyle(
                        color: colors.textFirst,
                        fontSize: 16,
                        height: 22 / 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  // 分组下的文章列表项
                  ...section.articleList.map(
                    (article) => MSXNewsPointItemWidget(
                      item: article,
                      onTap: () => MSXNewsPointRouters.openDetail(
                        context,
                        article.articleId,
                      ),
                    ),
                  ),

                  // 分组间浅色分割线
                  Divider(
                    color: colors.borderSubtle.withValues(alpha: 0.12),
                    height: 24,
                  ),
                ],
              );
            },
          ),
        );
      }),
    );
  }
}
