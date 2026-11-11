import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_detail_controller.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_url_interceptor.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_html_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';
import 'package:msx/msx_routers_host.dart';

/// 麦点文章详情页面
/// 包含大标题、发布时间、摘要卡片与方案 A 富文本渲染，支持超链接深度拦截
class MSXNewsPointDetailPage extends StatefulWidget {
  final int articleId;

  const MSXNewsPointDetailPage({
    Key? key,
    required this.articleId,
  }) : super(key: key);

  @override
  State<MSXNewsPointDetailPage> createState() => _MSXNewsPointDetailPageState();
}

class _MSXNewsPointDetailPageState extends State<MSXNewsPointDetailPage> {
  late final String controllerTag;
  late final MSXNewsPointDetailController controller;

  @override
  void initState() {
    super.initState();
    // 使用文章 ID 区分 Controller 实例 tag，防止连续进入多篇详情时数据相互覆盖
    controllerTag = 'news_point_detail_${widget.articleId}';
    controller = Get.put(
      MSXNewsPointDetailController(),
      tag: controllerTag,
    );
    controller.loadDetail(widget.articleId);
  }

  @override
  void dispose() {
    Get.delete<MSXNewsPointDetailController>(tag: controllerTag);
    super.dispose();
  }

  /// 处理正文内的富文本超链接点击
  Future<bool> _handleLinkTap(
      BuildContext context, String url, String title) async {
    final linkResult = MSXNewsPointUrlInterceptor.resolve(url);

    switch (linkResult.type) {
      case MSXNewsPointLinkType.spot:
        if (linkResult.symbol != null && linkResult.symbol!.isNotEmpty) {
          context.push(
            MSXRouterManifest.kLineMainPageV2(
              type: MSXKlineMarketType.stock,
              symbol: linkResult.symbol!,
            ),
          );
          return true;
        }
        break;

      case MSXNewsPointLinkType.contract:
        if (linkResult.symbol != null && linkResult.symbol!.isNotEmpty) {
          context.push(
            MSXRouterManifest.kLineMainPageV2(
              type: MSXKlineMarketType.rwaFutures,
              symbol: linkResult.symbol!,
            ),
          );
          return true;
        }
        break;

      case MSXNewsPointLinkType.web:
        if (linkResult.rawUrl != null && linkResult.rawUrl!.isNotEmpty) {
          pushToWebView(url: linkResult.rawUrl, title: title);
          return true;
        }
        break;

      case MSXNewsPointLinkType.invalid:
        break;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: AppBar(
        title: Text(
          '文章详情',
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
        // 1. 骨架屏加载态
        if (controller.isLoading.value) {
          return const MSXNewsPointSkeletonWidget(isDetail: true);
        }

        // 2. 异常失败状态
        final detail = controller.detail.value;
        if (controller.isError.value || detail == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline_rounded,
                    size: 48, color: colors.textThird),
                const SizedBox(height: 12),
                Text(
                  '获取文章详情失败',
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
                  onPressed: () => controller.loadDetail(widget.articleId),
                  child:
                      const Text('重试', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        }

        // 3. 正文滚动区域：包含标题、时间、摘要与 HTML 内容
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 文章大标题
              Text(
                detail.title,
                style: TextStyle(
                  color: colors.textFirst,
                  fontSize: 20,
                  height: 28 / 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),

              // 发布时间
              Text(
                MSXNewsPointTimeHelper.formatArticleTime(detail.ctime),
                style: TextStyle(
                  color: colors.textThird,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),

              // 摘要卡片（若无摘要内容则隐藏）
              if (detail.abstractText.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: colors.borderSubtle.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '摘要：${detail.abstractText}',
                    style: TextStyle(
                      color: colors.textFirst,
                      fontSize: 14,
                      height: 20 / 14,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // 富文本正文区域
              MSXNewsPointHtmlWidget(
                html: detail.contentHtml,
                onTapUrl: (url) => _handleLinkTap(context, url, detail.title),
              ),
              const SizedBox(height: 40),
            ],
          ),
        );
      }),
    );
  }
}
