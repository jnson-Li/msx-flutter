import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:get/get.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_config_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_detail_service.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_router/msx_generated_route_navigation.dart';
import 'package:msx/msx_router/msx_generated_typed_params.dart';
import 'package:msx/msx_k_line/msx_track/msx_kline_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

import 'package:msx/generated/jc_assets.dart';

/// Spotlight Coin 卡片
class MSXHomeSpotlightCard extends StatefulWidget {
  const MSXHomeSpotlightCard({super.key});

  @override
  State<MSXHomeSpotlightCard> createState() => MSX_HomeSpotlightCardState();
}

class MSX_HomeSpotlightCardState extends State<MSXHomeSpotlightCard> {

  // 缓存上一次构建的 Widget
  Widget? _cachedWidget;

  // 标记是否已经加载过数据
  bool _hasLoadedData = false;

  @override
  void dispose() {
    // Widget 销毁时，通知服务 Spotlight 不再显示
    if (Get.isRegistered<MSXHomeMarketDetailService>()) {
      try {
        final detailService = Get.find<MSXHomeMarketDetailService>();
        detailService.setSpotlightVisible(false);
      } catch (e) {
      }
    }
    super.dispose();
  }

  /// Spotlight Coin 曝光埋点
  void _trackSpotlightCoinExposure() {
    MSXHomeEventsTracker.trackExploreCoinListShow(
      objId: MSXHomeElementIds.exploreSpotlightCoin,
      objText: 'Spotlight_Coin',
      buttonName: '',
    );
  }

  /// Spotlight Coin 点击埋点
  void _trackSpotlightClick(String? symbol) {
    MSXHomeEventsTracker.trackExploreCoinListClick(
      objId: MSXHomeElementIds.exploreSpotlightCoin,
      objText: 'Spotlight_Coin',
      buttonName: 'Trade',
      coinType: symbol ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXHomeMarketConfigService>(
      builder: (configService) {
        // 检查服务是否已初始化
        if (!Get.isRegistered<MSXHomeMarketConfigService>()) {
          Get.put<MSXHomeMarketConfigService>(MSXHomeMarketConfigService(), permanent: true);
        }
        // 使用 MSXHomeMarketDetailService 获取详细信息
        if (!Get.isRegistered<MSXHomeMarketDetailService>()) {
          Get.put<MSXHomeMarketDetailService>(MSXHomeMarketDetailService(), permanent: true);
        }

        return Obx(() {
          final spotlight = configService.spotlightData;
          final isLoading = configService.isLoading.value;

          // ⭐ 更新 Spotlight 显示状态，控制推送
          if (Get.isRegistered<MSXHomeMarketDetailService>()) {
            final detailService = Get.find<MSXHomeMarketDetailService>();
            final isVisible = spotlight != null;
            detailService.setSpotlightVisible(isVisible);
          }
          
          // Spotlight Coin 曝光埋点
          if (spotlight != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _trackSpotlightCoinExposure();
            });
          }

          // 如果正在加载且从未加载过数据，显示骨架占位
          if (isLoading && !_hasLoadedData) {
            return _buildSkeletonPlaceholder(context);
          }

          // 如果网络请求结束后为 null，直接返回空容器（不占空间）
          if (spotlight == null) {
            _hasLoadedData = false; // 重置加载状态
            return const SizedBox.shrink();
          }

          return GetBuilder<MSXHomeMarketDetailService>(
            builder: (detailService) {
              return Obx(() {
                final detail = detailService.currentSpotlight.value;

                // 检查交易对是否变化
                final currentSymbol = spotlight.symbol;
                final detailSymbol = detail?.spotlight.symbol;
                final symbolChanged = detailSymbol != null && 
                                     currentSymbol != null && 
                                     detailSymbol != currentSymbol;

                // 如果 detail 为 null 或交易对变化，需要重新加载
                if (detail == null || symbolChanged) {
                  // 如果交易对变化，清理旧数据
                  if (symbolChanged) {
                    // 清理旧的详细信息，触发重新加载
                    detailService.currentSpotlight.value = null;
                    // 清理缓存
                    _cachedWidget = null;
                    _hasLoadedData = false;
                  }

                  // 如果详细信息为空但基础数据存在，标记为已加载
                  if (!_hasLoadedData && !symbolChanged) {
                    _hasLoadedData = true;
                  }

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    try {
                      detailService.loadSpotlightDetail(spotlight);
                    } catch (e) {
                    }
                  });

                  // 如果已经加载过数据且交易对未变化，不显示骨架占位，保持当前状态
                  if (_hasLoadedData && _cachedWidget != null && !symbolChanged) {
                    return _cachedWidget!;
                  }

                  // 首次加载或交易对变化时显示骨架占位
                  return _buildSkeletonPlaceholder(context);
                }

                // 标记已经加载过数据
                _hasLoadedData = true;

                // 数据有变化时，构建新的 Widget 并缓存
                final newWidget = _buildSpotlightCard(context, detail);
                _cachedWidget = newWidget;
                return newWidget;
              });
            },
          );
        });
      },
    );
  }

  /// 构建 Spotlight 卡片
  Widget _buildSpotlightCard(BuildContext context, MSXSpotlightDetailModel detail) {
    final symbol = detail.spotlight.symbol;
    final tradeType = detail.spotlight.tradeType;
    String displayName = detail.displayName ?? '';
    if(tradeType == 2){
      displayName = displayName.replaceAll('/', '');
    }
    return GestureDetector(
      onTap: () {
        // 发送 Spotlight 卡片点击埋点
        _trackSpotlightClick(symbol);
        
        try {
          // 跳转到K线页面
          if (symbol != null && symbol.isNotEmpty) {
            if(tradeType == 2){
              /// 跳转合约
              context.push(MSXRouterManifest.kLineMainPage(
                type: MSXKlineMarketType.uType,
                symbol: symbol,
                enterFrom: MSXKLineEventsTracker.enterFromOfSpotlight,
              ));
            } else {
              /// 跳转现货
              final klinePath = MSXRouterManifest.kLineMainPage(
                type: MSXKlineMarketType.spot,
                symbol: symbol,
                enterFrom: MSXKLineEventsTracker.enterFromOfSpotlight,
              );
              context.push(klinePath);
            }
          }
        } catch (e) {
        }
      },
      child: Container(
        margin: const EdgeInsets.only(left: 16, top: 0, bottom: 12, right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            Row(
              children: [
                Text(
                  context.l10n().home_spotlight_coin,
                  style: context.cvColors().textFirst.s14W600,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 币种信息行
            Row(
              children: [
                // 币种图标
                SizedBox(
                  width: 28,
                  height: 28,
                  child: Builder(
                    builder: (context) {
                      final logoUrl = detail.logo ?? '';

                      if (logoUrl.isEmpty) {
                        return SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault);
                      }

                      return MSXJCNetWorkImage(
                        logoUrl,
                        isCircle: true,
                        fit: BoxFit.fill,
                        placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),

                // 币种名称和价格变化
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: context.cvColors().textFirst.s16W500,
                      ),
                      const SizedBox(width: 8),

                      // 交易类型标签
                      Visibility(
                        visible: detail.spotlight.tradeType == 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          margin: const EdgeInsets.only(right: 6),
                          height: 16,
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: context.cvColors().bgSecond
                          ),
                          alignment: Alignment.center,
                          child: Text(detail.spotlight.tradeType == 2 ? 'Perp' : '',
                            style: context.cvColors().textFirst.s10W400,
                          ),
                        ),
                      ),

                      if (detail.changeRate != null && detail.changeRate?.isNotEmpty == true) ...[
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const SizedBox(height: 1),
                          Text(
                            _formatChangeRate(detail.changeRate ?? ''),
                            style: TextStyle(
                              color: _getChangeRateColor(context, detail.changeRate),
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ]),
                      ] else ...[
                        Text(
                          '--',
                          style: context.cvColors().textSecond.s16W500,
                        ),
                      ],
                    ],
                  ),
                ),

                // 交易按钮
                GestureDetector(
                  onTap: () {
                    try {
                      final symbol = detail.spotlight.symbol;
                      final tradeType = detail.spotlight.tradeType;
                      if (symbol != null && symbol.isNotEmpty) {
                        if(tradeType == 2) {
                          // 跳转到合约交易页面
                          pushToFuturesUsdMTrade(symbol: symbol);
                        } else {
                          // 跳转到现货交易页面
                          final params = MSXTradeSpotParams(
                            market: symbol,
                            side: null, // 不指定买卖方向，让用户自己选择
                          );
                          MSXGeneratedRouteNavigation.navigateToTradeSpot(context, params);
                        }
                      }
                    } catch (e) {
                    }
                  },
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.cvColors().textFirst,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Center(
                      child: Text(
                        context.l10n().home_trade,
                        style: context.cvColors().textInverseMain.s14W500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 构建骨架占位符，保持固定高度避免布局跳动
  Widget _buildSkeletonPlaceholder(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 16, top: 0, bottom: 16, right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 标题行骨架 - 使用 IntrinsicHeight 确保与实际 Text 高度一致
          IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 80,
                  height: 16,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 币种信息行骨架 - 使用 IntrinsicHeight 确保高度一致
          IntrinsicHeight(
            child: Row(
              children: [
                // 币种图标骨架
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                const SizedBox(width: 10),

                // 币种名称和价格变化区域骨架
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 币种名称骨架
                      Container(
                        width: 60,
                        height: 16,
                        decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // 涨跌幅骨架
                      Container(
                        width: 50,
                        height: 16,
                        decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ),

                // 交易按钮骨架
                Container(
                  width: 60,
                  height: 32,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 根据涨跌幅获取正确的颜色
Color _getChangeRateColor(BuildContext context, String? changeRate) {
  try {
    if (changeRate == null || changeRate.isEmpty) {
      return context.cvColors().textSecond;
    }

    // 移除可能的百分号
    String cleanRate = changeRate.replaceAll('%', '');

    // 尝试解析为数字
    double? rate = double.tryParse(cleanRate);
    if (rate == null) return context.cvColors().textSecond;

    // 根据数值正负判断颜色，与排行榜逻辑一致
    if (rate > 0) {
      return context.cvColors().positive;  // 正数使用 positive 颜色
    } else if (rate < 0) {
      return context.cvColors().negative;  // 负数使用 negative 颜色
    } else {
      return context.cvColors().textSecond;  // 0 使用次要文本颜色
    }
  } catch (e) {
    return context.cvColors().textSecond;
  }
}

/// 格式化涨跌幅数据，显示为带正负号的百分比格式并保留2位小数
/// 与榜单保持一致的格式化逻辑
String _formatChangeRate(String changeRate) {
  try {
    // 移除可能的百分号
    String cleanRate = changeRate.replaceAll('%', '');

    // 尝试解析为数字
    double? rate = double.tryParse(cleanRate);
    if (rate == null) return '--';

    // 转换为百分比并格式化，保留2位小数
    String? temp = (rate * 100).toDecimalString(minDigits: 2, scale: 2);
    if (temp == null) return '--';

    // 添加百分号
    String changeString = '$temp%';
    
    // 添加正号（负数不需要添加负号，因为已经包含在数值中）
    if (rate > 0) {
      changeString = '+$changeString';
    }
    
    return changeString;
  } catch (e) {
    return '--';
  }
}
