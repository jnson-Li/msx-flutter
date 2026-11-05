import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_ad_banner_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_fear_greed_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_un_login_top_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_market_ranking_list_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_head_widget.dart';

import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_home/msx_deposit/msx_widget/msx_deposit_assets_limit.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_explore_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_hot_coins_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_safety_tip_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_search_view.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_view/msx_home_card_edit_page.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_deferred_build.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_explore_card.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_community_card.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_spotlight_card.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_upcoming_card.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_savings_card.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_vertical_fade.dart';

/// 首页卡片组件
class MSXHomeCardWidget extends StatelessWidget {
  final MSXHomeCardModel card;

  const MSXHomeCardWidget({
    Key? key,
    required this.card,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    try {
      Widget cardWidget;

      switch (card.type) {
        case MSXHomeCardType.search:
          cardWidget = _buildSearchCard(context);
          break;
        case MSXHomeCardType.balance:
          cardWidget = _buildBalanceCard(context);
          break;
        case MSXHomeCardType.quickActions:
          cardWidget = _buildQuickActionsCard(context);
          break;
        case MSXHomeCardType.hotCoins:
          cardWidget = _buildHotCoinsCard(context);
          break;
        case MSXHomeCardType.exploreJuNoLogin:
          cardWidget = _buildExploreMSXNoLoginCard(context);
          break;
        case MSXHomeCardType.exploreJu:
          cardWidget = _buildExploreMSXLoginCard(context);
          break;
        case MSXHomeCardType.fearGreedIndex:
          cardWidget = _buildFearGreedCard(context);
          break;
        case MSXHomeCardType.marketRanking:
          cardWidget = _buildMarketRankingCard(context);
          break;
        case MSXHomeCardType.community:
          cardWidget = _buildCommunityCard(context);
          break;
        case MSXHomeCardType.safetyTip:
          cardWidget = _buildSafetyTipCard(context);
          break;
        case MSXHomeCardType.spotlightCoin:
          cardWidget = _buildSpotlightCoinCard(context);
          break;
        case MSXHomeCardType.upcoming:
          cardWidget = _buildUpcomingCard(context);
          break;
        case MSXHomeCardType.news:
          cardWidget = _buildNewsCard(context);
          break;
        case MSXHomeCardType.vajra:
          cardWidget = _buildVajraCard(context);
          break;
        case MSXHomeCardType.unLoginGift:
          cardWidget = _builUnLoginGiftView(context);
          break;
        case MSXHomeCardType.savings:
          cardWidget = _buildSavingsCard(context);
          break;
      }
      // 使用 RepaintBoundary 优化绘制，并对重量级卡片延迟1帧构建
      final isHeavy = card.type == MSXHomeCardType.community;
      final content = isHeavy ? MSXDeferredBuild(delay: const Duration(milliseconds: 16), child: cardWidget) : cardWidget;
      return RepaintBoundary(child: content);
    } catch (e) {
      logger.e('MSXHomeCardWidget 构建失败，卡片类型: ${card.type}, 错误: $e');
      return const SizedBox(height: 50); // 返回固定高度的占位符而不是空的 Container()
    }
  }

  /// 搜索卡片
  Widget _buildSearchCard(BuildContext context) {
    // 搜索框点击埋点
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            // 根据 themeMode 设置背景色：白天 #FFFFFF，黑夜 #151517
            color: MSXAppInfoManager().appInfo?.themeMode == 'dark'
                ? const Color(0xFF070708) // 黑夜模式 - 深灰色
                : const Color(0xFFFFFFFF), // 白天模式 - 白色
          ),
          child: MSXHomeSearchView(
            onTap: () {
              MSXHomeEventsTracker.trackSearchBoxClick(
                subTab: MSXHomeEventProperties.subTabExchange,
              );
              context.push(MSXWalletMainRouters.homeSearchPage(fromPageName: 'home_search'));
            },
          ),
        ),
        MSXAppInfoManager().appInfo?.themeMode == 'dark' ? const SizedBox(height: 16) : const MSXHomeVerticalFade(),
      ],
    );
  }

  /// 余额卡片
  Widget _buildBalanceCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      child: const MSXHomeHeadWidget(),
    );
  }

  /// 快捷操作卡片
  Widget _buildQuickActionsCard(BuildContext context) {
    return const SizedBox.shrink(); // 使用 SizedBox.shrink() 而不是空的 Container()
  }

  /// 热门币种卡片
  Widget _buildHotCoinsCard(BuildContext context) {
    return Container(
      child: const MSXHomeHotCoinsView(),
    );
  }

  Widget _buildExploreMSXNoLoginCard(BuildContext context) {
    return Container(
      child: const MSXHomeExploreView(),
    );
  }

  /// 探索JU卡片
  Widget _buildExploreMSXLoginCard(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      MSXCommonDividerLine(
        color: context.cvColors().borderSubtle,
      ),
      Container(
          margin: const EdgeInsets.only(left: 16, top: 24, bottom: 12, right: 16),
          child: MSXExploreJuCard(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const MSXHomeCardEditPage(),
                ),
              );
            },
          ))
    ]);
  }

  /// 恐慌情绪指数卡片
  Widget _buildFearGreedCard(BuildContext context) {
    return const MSXHomeFearGreedView();
  }

  /// 排行榜卡片
  Widget _buildMarketRankingCard(BuildContext context) {
    return MSXHomeMarketRankingListView();
  }

  /// 社区&公告卡片
  Widget _buildCommunityCard(BuildContext context) {
    return const MSXHomeCommunityCard();
  }

  /// 安全提示卡片
  Widget _buildSafetyTipCard(BuildContext context) {
    return Container(
      child: const MSXHomeSafetyTipView(),
    );
  }

  /// Spotlight Coin卡片
  Widget _buildSpotlightCoinCard(BuildContext context) {
    return Container(
      child: const MSXHomeSpotlightCard(),
    );
  }

  /// Upcoming卡片
  Widget _buildUpcomingCard(BuildContext context) {
    return Container(
      child: const MSXHomeUpcomingCard(),
    );
  }

  /// MSXAd banner 卡片
  Widget _buildNewsCard(BuildContext context) {
    return const MSXHomeAdBannerView();
  }

  ///金岗位
  Widget _buildVajraCard(BuildContext context) {
    return const MSXHomeVajraView();
  }

  ///提示充值
  Widget _builDepositHint(BuildContext context) {
    return const MSXAssetsLimit();
  }

  ///未登录显示Gife
  Widget _builUnLoginGiftView(context) {
    return const MSXHomeUnLoginTopView();
  }

  /// Savings (理财) 卡片
  Widget _buildSavingsCard(BuildContext context) {
    return Container(
      child: const MSXHomeSavingsCard(),
    );
  }
}
