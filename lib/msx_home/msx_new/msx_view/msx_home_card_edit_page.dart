import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_edit_controller.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_card_edit_item.dart';

/// 首页卡片编辑页面
class MSXHomeCardEditPage extends StatelessWidget {
  const MSXHomeCardEditPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXHomeCardEditController>(
      init: MSXHomeCardEditController(),
      builder: (controller) {
        return Scaffold(
          appBar: MSXJCAppBar(
            title: context.l10n().home_settings,
            onWillPop: () {
              // 在页面弹出前保存
              controller.saveOnExit().catchError((e) {
                logger.e('MSXHomeCardEditPage: 返回前保存失败: $e');
              });
              return true; // 允许返回
            },
          ),
          body: Column(
            children: [
              const SizedBox(height: 16),
              // 介绍卡片
              Container(
                height: 96,
                margin: const EdgeInsets.only(left: 16, top: 16, bottom: 16, right: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: context.cvColors().bgSecond,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 左侧文本内容 - 只有文本有顶部和底部间距
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16, top: 16, bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n().home_setting_title,
                              style: context.cvColors().textFirst.s16W600,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              context.l10n().home_setting_des,
                              style: context.cvColors().textSecond.s12W400,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8, right: 16),
                      child:
                          // 右侧装饰性图形 - 完全占满卡片高度，无任何间距
                          Image(
                        image: AssetImage(
                          context.asset(MsximageAsset.assetPngMsxHomeEditLogo),
                        ),
                        height: 96,
                        width: 80,
                      ),
                    )
                  ],
                ),
              ),

              // 卡片列表
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final sortedCards = controller.cards;

                  return ReorderableListView.builder(
                    itemCount: sortedCards.length,
                    onReorder: (oldIndex, newIndex) {
                      // 获取拖拽的卡片
                      final draggedCard = sortedCards[oldIndex];

                      // 如果拖拽的是隐藏卡片，不允许拖拽
                      if (!draggedCard.isVisible) {
                        return;
                      }
                      
                      // 调用控制器的方法来处理卡片移动
                      controller.moveCard(oldIndex, newIndex);
                    },
                    // 隐藏的卡片不可拖动
                    buildDefaultDragHandles: false,
                    // 禁用滚动，避免手势冲突
                    physics: const NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      final card = sortedCards[index];
                      final isHidden = !card.isVisible;

                      final cardWidget = MSXHomeCardEditItem(
                        key: ValueKey(card.id),
                        card: card,
                        isEditMode: true,
                        isHidden: isHidden,
                        onToggleVisibility: () {
                          controller.toggleCardVisibility(card.id);
                        },
                      );

                      // 只有可见的卡片才能被拖动
                      if (!isHidden) {
                        return ReorderableDragStartListener(
                          key: ValueKey('drag_${card.id}'),
                          index: index,
                          child: cardWidget,
                        );
                      } else {
                        return cardWidget;
                      }
                    },
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}
