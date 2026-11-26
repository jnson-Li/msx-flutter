import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';

/// 展示「我的卡券」卡券说明底部弹窗
Future<void> showCouponCenterGuideSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const MSXCouponCenterGuidePage(),
  );
}

/// 「我的卡券」卡券说明弹窗组件
/// 包含顶部拖拽指示条、标题「卡券说明」、子标题「体验金」及详细规则条目。
class MSXCouponCenterGuidePage extends StatelessWidget {
  const MSXCouponCenterGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    // 体验金规则文案列表（对应设计 UI 的 4 条规则）
    final rules = [
      context.l10n().coupon_center_guide_trial_fund_rule_1,
      context.l10n().coupon_center_guide_trial_fund_rule_2,
      context.l10n().coupon_center_guide_trial_fund_rule_3,
      context.l10n().coupon_center_guide_trial_fund_rule_4,
    ];

    // 弹窗主体布局：包含顶部圆角、背景色、自适应安全区与滚动区域
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              // 顶部拖拽把手
              Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: context.cvColors().divideSecondLine,
                    borderRadius: const BorderRadius.all(Radius.circular(2)),
                  ),
                  height: 4,
                  width: 33,
                ),
              ),
              const SizedBox(height: 16),
              // 主标题
              Text(
                context.l10n().coupon_center_guide_title,
                style: context.cvColors().textFirst.s18W600,
              ),
              const SizedBox(height: 20),
              // 分类子标题：体验金
              Text(
                context.l10n().coupon_center_guide_tab_trial_fund,
                style: context.cvColors().textFirst.s16W600,
              ),
              const SizedBox(height: 12),
              // 规则条目列表
              ...rules.map((rule) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Text(
                    rule,
                    style: context.h4().copyWith(
                          color: context.cvColors().textFirst,
                          height: 20 / 14,
                        ),
                  ),
                );
              }),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}
