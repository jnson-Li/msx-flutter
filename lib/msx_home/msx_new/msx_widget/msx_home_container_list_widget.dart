import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_card_widget.dart';
import 'package:msx/msx_widgets/msx_duo_card_flow.dart';

/// 首页列表组件
class MSXHomeContainerListWidget extends StatefulWidget {
  const MSXHomeContainerListWidget({Key? key, this.bottomPadding = 80, this.externalPromoBackground = false, this.promoTopInset = 0}) : super(key: key);

  final double bottomPadding;
  final double promoTopInset;
  final bool externalPromoBackground;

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
          return MSX_HomeListView(cards: controller.visibleCards.toList(), bottomPadding: widget.bottomPadding, externalPromoBackground: widget.externalPromoBackground, promoTopInset: widget.promoTopInset);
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
  const MSX_HomeListView({required this.cards, this.cardBuilder, this.bottomPadding = 80, this.externalPromoBackground = false, this.promoTopInset = 0});
  final double bottomPadding;
  final bool externalPromoBackground;
  final double promoTopInset;
  final Widget Function(MSXHomeCardModel card)? cardBuilder;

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
      padding: EdgeInsets.only(bottom: widget.bottomPadding), // 为底部导航栏留出空间
      color: widget.externalPromoBackground ? Colors.transparent : context.cvColors().whiteBlack,
      // 所有尺寸使用同一棵卡片树；跨两列的资产/快捷入口保留原顺序和状态。
      child: ListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          MSXDuoCardFlow(
            fullWidth: widget.cards
                .map(
                  (card) => [
                    MSXHomeCardType.search,
                    MSXHomeCardType.balance,
                    MSXHomeCardType.quickActions,
                    MSXHomeCardType.vajra,
                    MSXHomeCardType.unLoginGift,
                    MSXHomeCardType.hotCoins,
                    MSXHomeCardType.news,
                    MSXHomeCardType.marketRanking,
                  ].contains(card.type),
                )
                .toList(),
            children: [
              for (final card in widget.cards)
                KeyedSubtree(
                  key: ValueKey(card.id),
                  child:
                      widget.cardBuilder?.call(card) ??
                      MSXHomeCardWidget(card: card, externalPromoBackground: widget.externalPromoBackground, promoTopInset: widget.promoTopInset),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
