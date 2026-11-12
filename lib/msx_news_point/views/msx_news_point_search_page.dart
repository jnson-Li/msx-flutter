import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_search_controller.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_article_card.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_history_chips.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_list_footer.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_state_view.dart';
import 'package:msx/msx_widgets/msx_dialog.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_search.dart';

/// 麦点搜索页
///
/// 未提交关键词时展示「最近搜索」与「MYSTONKS 热搜」；回车提交后展示分页搜索结果，
/// 清空输入框回到搜索首页。点击历史填入并搜索，点击热搜与结果进入文章详情。
class MSXNewsPointSearchPage extends StatefulWidget {
  /// 清空最近搜索按钮，供单测定位
  static const clearHistoryKey = Key('news_point_search_clear_history');

  /// 搜索控制器，缺省自行创建；单测注入以替换数据源
  final MSXNewsPointSearchController? controller;

  const MSXNewsPointSearchPage({super.key, this.controller});

  @override
  State<MSXNewsPointSearchPage> createState() => _MSXNewsPointSearchPageState();
}

class _MSXNewsPointSearchPageState extends State<MSXNewsPointSearchPage> {
  late final String controllerTag;
  late final MSXNewsPointSearchController controller;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    controllerTag = 'news_point_search_${identityHashCode(this)}';
    controller = Get.put(
      widget.controller ?? MSXNewsPointSearchController(),
      tag: controllerTag,
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    Get.delete<MSXNewsPointSearchController>(tag: controllerTag);
    super.dispose();
  }

  /// 提交搜索：收起键盘并加载结果
  void _submit(String keyword) {
    if (keyword.trim().isEmpty) return;
    _focusNode.unfocus();
    controller.submit(keyword);
  }

  /// 点击历史关键词：填入输入框并搜索
  void _searchHistory(String keyword) {
    _textController
      ..text = keyword
      ..selection = TextSelection.collapsed(offset: keyword.length);
    _submit(keyword);
  }

  /// 输入框被清空时回到搜索首页
  void _onChanged(String value) {
    if (value.trim().isEmpty && controller.isSearching) {
      controller.clearKeyword();
    }
  }

  void _openArticle(MSXNewsPointArticleItem item) {
    if (item.articleId <= 0) return;
    MSXNewsPointRouters.openDetail(context, item.articleId);
  }

  /// 清空历史前二次确认
  void _confirmClearHistory() {
    showMSXDialog(
      context,
      type: MSXDialogType.noTitle,
      description: context.l10n().news_point_clear_history_title,
      showClose: true,
      onConfirm: controller.clearHistory,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(
        title: l10n.news_m_point_title,
        backgroundColor: colors.bgFirst,
      ),
      body: Column(
        children: [
          // 搜索栏：输入框 + 取消（返回上一页）
          Padding(
            // 搜索框紧贴导航栏，与下方分区标题行之间无额外间距（标题行自带上下 10）
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MSXSearch(
              size: MSXSearchSize.medium,
              controller: _textController,
              focusNode: _focusNode,
              autofocus: true,
              hint: l10n.news_point_search_hint,
              cancelText: l10n.cancel,
              showCancel: true,
              onChanged: _onChanged,
              onSubmitted: _submit,
              onClear: controller.clearKeyword,
              onCancel: () => Navigator.of(context).maybePop(),
            ),
          ),
          Expanded(
            child: Obx(
                () => controller.isSearching ? _buildResults() : _buildHome()),
          ),
        ],
      ),
    );
  }

  /// 搜索首页：最近搜索（有历史时）+ 热搜
  Widget _buildHome() {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final history = controller.history.toList();
    final hot = controller.hotArticles.toList();

    // 搜索首页布局（设计稿）：分区标题行上下 10；最近搜索与热搜两个分区之间 16
    return ListView(
      padding:
          EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (history.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.news_point_recent_searches,
                    style: TextStyle(
                      color: colors.textFirst,
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // 清空历史：设计稿 delete-1 图标 18px，复用项目内同款 delete.svg
                IconButton(
                  key: MSXNewsPointSearchPage.clearHistoryKey,
                  onPressed: _confirmClearHistory,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 24, height: 24),
                  icon: SvgPicture.asset(
                    ImagesIconAsset.assetSvgDelete,
                    width: 18,
                    height: 18,
                    colorFilter:
                        ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MSXNewsPointHistoryChips(
              keywords: history,
              onTap: _searchHistory,
            ),
          ),
        ],
        if (hot.isNotEmpty) ...[
          Padding(
            padding:
                EdgeInsets.fromLTRB(16, history.isNotEmpty ? 26 : 10, 16, 10),
            child: Text(
              l10n.news_point_trending,
              style: TextStyle(
                color: colors.textFirst,
                fontSize: 14,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (var i = 0; i < hot.length; i++) _hotRow(i, hot[i]),
        ],
      ],
    );
  }

  /// 热搜行：行高 60，序号（前三名使用强调色）+ 单行标题
  Widget _hotRow(int index, MSXNewsPointArticleItem item) {
    final colors = context.cvColors();
    return InkWell(
      onTap: () => _openArticle(item),
      child: SizedBox(
        height: 60,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              // 序号列：设计稿序号宽 15 + 与标题间距 8
              SizedBox(
                width: 23,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: index < 3 ? colors.textError : colors.textThird,
                    fontSize: 14,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  item.title.startsWith('🔥') ? item.title : '🔥${item.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.textFirst,
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 搜索结果：加载中 / 失败 / 无结果 / 分页列表
  Widget _buildResults() {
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
      return Center(
        child: MSXNewsPointStateView.empty(context,
            message: context.l10n().news_point_no_search_result),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (msxNewsPointShouldLoadMore(notification)) controller.loadMore();
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8),
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index == items.length) {
            return Obx(() => MSXNewsPointListFooter(
                  isLoadingMore: controller.isLoadingMore.value,
                  loadMoreFailed: controller.loadMoreFailed.value,
                  onRetry: controller.loadMore,
                ));
          }
          final item = items[index];
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: MSXNewsPointArticleCard(
              item: item,
              metaKind: MSXNewsPointMetaKind.source,
              onTap: () => _openArticle(item),
            ),
          );
        },
      ),
    );
  }
}
