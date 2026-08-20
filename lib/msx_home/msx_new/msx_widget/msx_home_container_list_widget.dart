import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_theme_mode_controller.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_card_widget.dart';

/// 首页列表组件
class MSXHomeContainerListWidget extends StatefulWidget {
  const MSXHomeContainerListWidget({Key? key}) : super(key: key);

  @override
  State<MSXHomeContainerListWidget> createState() => MSX_HomeContainerListWidgetState();
}

class MSX_HomeContainerListWidgetState extends State<MSXHomeContainerListWidget> {

  @override
  Widget build(BuildContext context) {
    try {
      final controller = Get.find<MSXHomeCardController>();
      
      return Obx(() {
        try {
          return MSX_HomeListView(cards: controller.visibleCards.toList());
        } catch (e) {
          logger.e('MSXHomeContainerListWidget Obx 内部错误: $e');
          return const MSX_ErrorWidget();
        }
      });
    } catch (e) {
      logger.e('MSXHomeContainerListWidget 获取控制器失败: $e');
      return const MSX_ErrorWidget();
    }
  }

}

/// 错误占位
class MSX_ErrorWidget extends StatelessWidget {
  const MSX_ErrorWidget();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.3,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n().webview_load_fail,
              style: TextStyle(
                color: Colors.red[600],
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 列表视图
class MSX_HomeListView extends StatefulWidget {
  final List<MSXHomeCardModel> cards;
  const MSX_HomeListView({required this.cards});

  @override
  State<MSX_HomeListView> createState() => MSX_HomeListViewState();
}

class MSX_HomeListViewState extends State<MSX_HomeListView> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
      return Container(
        padding: EdgeInsets.only(bottom: 80), // 为底部导航栏留出空间
        color: context.cvColors().whiteBlack,
        child: ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: widget.cards.length,
          itemBuilder: (context, index) {
            final card = widget.cards[index];
            try {
              return MSXHomeCardWidget(
                key: ValueKey('${card.id}'),
                card: card,
              );
            } catch (e) {
              logger.e('构建单个卡片失败 id=${card.id}: $e');
              return const SizedBox(height: 50);
            }
          },
        ),
      );
  }
} 