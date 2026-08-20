import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_config_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_detail_service.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_countdown_timer_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

import 'package:msx/generated/jc_assets.dart';

/// Upcoming 卡片
class MSXHomeUpcomingCard extends StatefulWidget {
  const MSXHomeUpcomingCard({super.key});

  @override
  State<MSXHomeUpcomingCard> createState() => MSX_HomeUpcomingCardState();
}

class MSX_HomeUpcomingCardState extends State<MSXHomeUpcomingCard> {

  // 缓存上一次构建的 Widget
  Widget? _cachedWidget;
  
  // 缓存上一次的数据状态，避免不必要的重新渲染
  bool? _lastUpcomingWasNull;
  
  // 缓存上一次的主题状态，用于检测主题变化
  String? _lastThemeMode;

  /// Upcoming 曝光埋点
  void _trackUpcomingExposure() {
    MSXHomeEventsTracker.trackExploreCoinListShow(
      objId: MSXHomeElementIds.exploreUpcoming,
      objText: 'Upcoming',
      buttonName: '',
    );
  }

  /// Upcoming 点击埋点
  void _trackUpcomingClick(String? symbol) {
    MSXHomeEventsTracker.trackExploreCoinListClick(
      objId: MSXHomeElementIds.exploreUpcoming,
      objText: 'Upcoming',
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
          final upcoming = configService.upcomingData;
          
          // Upcoming 曝光埋点
          if (upcoming != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _trackUpcomingExposure();
            });
          }
          final isLoading = configService.isLoading.value;
          final hasLoadedData = configService.hasLoadedData.value;
          final currentUpcomingIsNull = upcoming == null;
          
          // 获取当前主题状态
          final currentThemeMode = MSXAppInfoManager().appInfo?.themeMode ?? 'light';

          // 检查数据状态是否发生变化
          final dataStateChanged = _lastUpcomingWasNull != currentUpcomingIsNull;
          
          // 检查主题是否发生变化
          final themeChanged = _lastThemeMode != currentThemeMode;
          
          // 如果数据状态和主题都没有变化且有缓存，直接返回缓存的Widget
          if (!dataStateChanged && !themeChanged && _cachedWidget != null && !isLoading) {
            return _cachedWidget!;
          }

          // 更新缓存的状态
          _lastUpcomingWasNull = currentUpcomingIsNull;
          _lastThemeMode = currentThemeMode;

          // 如果网络请求结束后为 null，直接返回空容器（不占空间）
          if (upcoming == null) {
            _cachedWidget = const SizedBox.shrink();
            return _cachedWidget!;
          }

          return GetBuilder<MSXHomeMarketDetailService>(
            builder: (detailService) {
              return Obx(() {
                final detail = detailService.currentUpcoming.value;

                if (detail == null) {
                  // 如果详细信息为空，但基础数据存在，尝试加载详细信息
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    try {
                      if (upcoming != null) {
                        detailService.loadUpcomingDetail(upcoming);
                      }
                    } catch (e) {
                    }
                  });

                  // 显示骨架占位
                  return _buildSkeletonPlaceholder(context);
                }

                // 构建并缓存新的Widget
                _cachedWidget = _buildUpcomingCard(context, detail);
                return _cachedWidget!;
              });
            },
          );
        });
      },
    );
  }

  // 构建 Upcoming 卡片内容
  Widget _buildUpcomingCard(BuildContext context, dynamic detail) {
    return GestureDetector(
      onTap: () {
        // 发送即将上线卡片点击埋点
        final symbol = detail.upcoming.symbol;
        _trackUpcomingClick(symbol);
        
        try {
          // 跳转到K线页面
          if (symbol != null && symbol.isNotEmpty) {
            final klinePath = MSXRouterManifest.kLineMainPage(
              type: MSXKlineMarketType.spot,
              symbol: symbol,
            );
            context.push(klinePath);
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
            // 标题
            Text(
              context.l10n().home_upcoming,
              style: context.cvColors().textFirst.s14W600,
            ),
            const SizedBox(height: 12),

            // 币种信息行
            Row(
              children: [
                // 币种图标
                SizedBox(
                  width: 28,
                  height: 28,
                  child: MSXJCNetWorkImage(
                    detail.logo ?? '',
                    isCircle: true,
                    fit: BoxFit.fill,
                    placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                  ),
                ),
                const SizedBox(width: 10),

                // 币种名称
                Expanded(
                  child: Text(
                    detail.displayName ?? 'Unknown',
                    style: context.cvColors().textFirst.s16W500,
                  ),
                ),

                // 倒计时 - 只在startTime不为空时显示
                if (detail.startTime != null)
                  MSXCountdownTimerWidget(
                    targetTime: detail.startTime ?? DateTime.now(),
                    showDays: true,
                    showHours: true,
                    showMinutes: true,
                    showSeconds: true,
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
      margin: const EdgeInsets.only(left: 16, top: 0, bottom: 12, right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题骨架
          Container(
            width: 80,
            height: 16,
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 12),

          // 内容行骨架
          Row(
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

              // 币种名称骨架
              Expanded(
                child: Container(
                  width: 100,
                  height: 16,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),

              // 倒计时骨架
              Container(
                width: 80,
                height: 20,
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
