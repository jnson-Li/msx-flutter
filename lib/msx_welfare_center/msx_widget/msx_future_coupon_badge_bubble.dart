import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

/// 合约角标浮动气泡组件
class MSXFutureCouponBadgeBubble extends StatelessWidget {
  const MSXFutureCouponBadgeBubble({super.key});

  @override
  Widget build(BuildContext context) {
    if (!MSXUserInfoManager().isLogin()) {
      return const SizedBox.shrink();
    }

    if (!Get.isRegistered<MSXFutureCouponBadgeService>()) {
      return const SizedBox.shrink();
    }

    return Obx(() {
      final service = Get.find<MSXFutureCouponBadgeService>();
      
      // 使用 shouldShowTipRx 控制气泡显示（有卡券数据且未关闭时才显示）
      if (!service.shouldShowTipRx.value) {
        return const SizedBox.shrink();
      }

      // 确保有卡券数据
      if (!service.hasBadge) {
        return const SizedBox.shrink();
      }

      final tipText = service.getTipText(context);
      final actionText = service.getActionText(context);
      final shouldUseTrialIcon = service.shouldUseTrialIcon;
      if (tipText == null || actionText == null) {
        return const SizedBox.shrink();
      }
      
      final screenWidth = MediaQuery.of(context).size.width;
      final safeAreaBottom = MediaQuery.of(context).padding.bottom;
      // 底部导航栏有5个tab，合约tab是第4个（索引3）
      // 合约tab的中心位置 = screenWidth * 3.5 / 5
      final futuresTabCenterX = screenWidth * 3.5 / 5 + 10;
      // 底部导航栏高度约56，加上SafeArea底部高度
      final bottomNavBarHeight = 56.0 + safeAreaBottom;
      const arrowHeight = 6.0;
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final bubbleColor = isDark ? Colors.black : Colors.white;
      final textPainter = TextPainter(
        text: TextSpan(
          text: tipText,
          style: context.cvColors().textFirst.s12W400,
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      final actionTextPainter = TextPainter(
        text: TextSpan(
          text: actionText,
          style: context.cvColors().textWarning.s10W500,
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      );
      actionTextPainter.layout();
      final contentWidth = 20.0 + 8.0 + textPainter.size.width;
      final actionWidth = actionTextPainter.size.width + 2.0 + 14.0;
      final rightContentWidth = contentWidth > actionWidth ? contentWidth : actionWidth;
      final bubbleWidth = 12.0 + 20.0 + 8.0 + rightContentWidth + 12.0;
      
      return Positioned(
        left: futuresTabCenterX - bubbleWidth / 2 - 10,
        bottom: bottomNavBarHeight + 2 + arrowHeight,
        child: GestureDetector(
          onTap: () {
            service.markTipClosed();

            context.go("/");
            eventBus.fire(MSXFuturesTabSelectEvent(), sticky: true);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 气泡主体
              Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IntrinsicWidth(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Image.asset(
                        shouldUseTrialIcon
                            ? MsximageAsset.assetPngMsxWelfareTabBubbleAvailableTrial
                            : MsximageAsset.assetPngMsxWelfareTabBubbleZeroFee,
                        width: 50,
                        height: 50,
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tipText,
                            style: context.cvColors().textFirst.s12W400,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                actionText,
                                style: context.cvColors().textWarning.s10W500,
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.arrow_forward,
                                color: context.cvColors().textWarning,
                                size: 12,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, -1),
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxHomeBabbleArrow,
                  width: 12,
                  height: arrowHeight,
                  colorFilter: ColorFilter.mode(
                    bubbleColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

