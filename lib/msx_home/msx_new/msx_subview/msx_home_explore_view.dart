import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

class MSXHomeExploreViewGridItem {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  MSXHomeExploreViewGridItem({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

class MSXHomeExploreView extends StatefulWidget {
  const MSXHomeExploreView({super.key});

  @override
  State<MSXHomeExploreView> createState() => MSXHomeExploreViewState();
}

class MSXHomeExploreViewState extends State<MSXHomeExploreView> {
  final icons = [
    MsximageAsset.assetSvgMsxHomeExploreSpot,
    MsximageAsset.assetSvgMsxHomeExploreTrade,
    MsximageAsset.assetSvgMsxHomeExploreWeb3,
    MsximageAsset.assetSvgMsxHomeExploreStocks
  ];

  @override
  void initState() {
    super.initState();
    // 探索模块曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackExploreModuleExposure();
    });
  }

  /// 探索模块曝光埋点
  void _trackExploreModuleExposure() {
    MSXHomeEventsTracker.trackExploreModuleShow();
  }

  /// 探索卡片点击埋点
  void _trackExploreCardClick(String objId, int order) {
    // 根据 order 确定 objText：1-Spot、2-Futures、3-Web3、4-Stocks
    String objText;
    switch (order) {
      case 1:
        objText = 'Spot';
        break;
      case 2:
        objText = 'Futures';
        break;
      case 3:
        objText = 'Web3';
        break;
      case 4:
        objText = 'Stocks';
        break;
      default:
        objText = 'Unknown';
    }
    
    MSXHomeEventsTracker.trackExploreModuleClick(
      objText: objText,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: EdgeInsetsGeometry.symmetric(horizontal: 16, vertical: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            context.l10n().home_explore_with_ju,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                color: context.cvColors().textFirst,
                fontSize: 18,
                height: 26 / 18),
          ),
          const SizedBox(
            height: 16,
          ),
          GridView.count(
            crossAxisCount: 2, // 一行2个
            childAspectRatio: 1.8636, // 宽高比为1：1（正方形）
            shrinkWrap: true, // 让 GridView 尺寸包裹内容
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            physics: NeverScrollableScrollPhysics(), // 禁止滚动，嵌套可用
            children: List.generate(4, (index) {
              final item = _getGridItemByIndex(context, index);
              final objId = _getObjIdByIndex(index);
              return _buildGridItem(
                  item.title, item.subtitle, icons[index], item.onTap, 
                  objId: objId, order: index + 1);
            }),
          ),
        ]));
  }

  MSXHomeExploreViewGridItem _getGridItemByIndex(
      BuildContext context, int index) {
    switch (index) {
      case 0:
        return MSXHomeExploreViewGridItem(
            title: context.l10n().home_instantly_buy_sell,
            subtitle: context.l10n().home_spot,
            onTap: () => pushToSpotTrade(symbol: 'btc_usdt', side: 'BUY'));
      case 1:
        return MSXHomeExploreViewGridItem(
          title: context.l10n().home_trade_with_leverage,
          subtitle: context.l10n().home_futures,
          onTap: () => pushToFuturesUsdMTrade(symbol: 'btc_usdt', side: 'BUY'),
        );
      case 2:
        return MSXHomeExploreViewGridItem(
          title: context.l10n().home_your_defi_portal,
          subtitle: context.l10n().home_web_3,
          onTap: () {
            eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: false));
            context.go(MSXWeb3WalletsRouters.web3WalletContainer);
          },
        );
      case 3:
        return MSXHomeExploreViewGridItem(
            title: context.l10n().home_access_traditional_markets,
            subtitle: context.l10n().home_stocks,
            onTap: () => pushToSpotTrade(symbol: 'tslax_usdt', side: 'BUY'));
      default:
        throw ArgumentError('Invalid index: $index');
    }
  }

  /// 根据索引获取对应的 objId
  String _getObjIdByIndex(int index) {
    switch (index) {
      case 0:
        return MSXHomeExploreModuleNames.spot; // Spot
      case 1:
        return MSXHomeExploreModuleNames.futures; // Futures
      case 2:
        return MSXHomeExploreModuleNames.web3; // Web3
      case 3:
        return MSXHomeExploreModuleNames.stocks; // Stocks
      default:
        throw ArgumentError('Invalid index: $index');
    }
  }

  Widget _buildGridItem(String title, String subtitle,
      String bottomRightSVGPath, VoidCallback onTap, {String? objId, int? order}) {
    return InkWell(
        onTap: () {
          // 探索卡片点击埋点
          if (objId != null && order != null) {
            _trackExploreCardClick(objId, order);
          }
          onTap();
        },
        child: Container(
          height: 108,
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              // 文本居
              // 右下角放图片
              Positioned(
                right: 0,
                bottom: 0,
                child: SizedBox(
                  height: 58,
                  width: 48,
                  child: SvgPicture.asset(
                    context.asset(bottomRightSVGPath),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: context.cvColors().textFirst,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.cvColors().textFirst,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        ));
  }
}
