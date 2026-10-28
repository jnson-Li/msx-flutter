import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

// ──────────────────────────────────────────────
// 卡券使用说明页（对应 RN 的 CardCenterGuide）
// ──────────────────────────────────────────────

/// 卡券中心使用说明页。
/// 展示固定的 Tab 标题（当前仅"体验金"一项）以及对应的规则文本列表。
class MSXCouponCenterGuidePage extends StatelessWidget {
  const MSXCouponCenterGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    // 体验金规则文案列表（对应 RN 的 TRIAL_FUND_RULE_KEYS）
    final ruleKeys = [
      context.l10n().coupon_center_guide_trial_fund_rule_1,
      context.l10n().coupon_center_guide_trial_fund_rule_3,
      context.l10n().coupon_center_guide_trial_fund_rule_4,
    ];

    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().coupon_center_guide_title,
      ),
      body: Column(
        children: [
          // ── Tab 标题栏（固定单 Tab，底部有下划线）──
          _GuideTabBar(context: context),
          // ── 规则内容区域 ──────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 20,
                bottom: MediaQuery.of(context).padding.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: ruleKeys.map((rule) {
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
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 说明页 Tab 栏（单 Tab，底部强调线样式）
class _GuideTabBar extends StatelessWidget {
  const _GuideTabBar({required this.context});

  final BuildContext context;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.cvColors().bgStrokePrimaryLine,
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 唯一 Tab 项，带底部选中线
              Text(
                  context.l10n().coupon_center_guide_tab_trial_fund,
                  style: context.cvColors().textFirst.s14W500,
                ),

              Container(
                height: 2,
                width: 16,
                color: context.cvColors().textFirst, 
              )
            ],
          ),
          const Expanded(
            child: SizedBox.shrink(), // 占位，保持 Tab 居左
          ),
        ],
      ),
    );
  }
}
