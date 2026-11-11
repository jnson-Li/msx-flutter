import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';

/// 返佣分配滑块：标题 + 0 ~ 可分配上限、按 1% 一档的滑块，
/// 下方左侧我的占比、右侧好友占比（上限 − 我的占比）。
///
/// 合约和现货各用一个，上限由 [share] 决定；没有可分配上限时滑块置灰不可拖动。
/// 滑块的 key 用 [sliderKey] 指定，便于区分合约和现货。
class MSXRebateSplitSlider extends StatelessWidget {
  const MSXRebateSplitSlider({
    super.key,
    required this.title,
    required this.share,
    required this.onChanged,
    this.sliderKey,
  });

  final String title;
  final MSXRebateShare share;
  final Key? sliderKey;

  /// 回调滑块档位（整数）
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    // Slider 要求 max > min：没有上限时用占位范围并禁用交互
    final steps = share.available ? share.steps : 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing16),
      // 布局：标题 → 滑块 → 左我的占比 / 右好友占比
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: colors.textFirst.s16W500.copyWith(height: 1.3)),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              activeTrackColor: colors.textFirst,
              inactiveTrackColor: colors.borderSubtle,
              disabledActiveTrackColor: colors.borderSubtle,
              disabledInactiveTrackColor: colors.borderSubtle,
              thumbColor: colors.layerModel,
              disabledThumbColor: colors.layerModel,
              overlayShape: SliderComponentShape.noOverlay,
              tickMarkShape: SliderTickMarkShape.noTickMark,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: MSXUIConstants.spacing12,
              ),
              child: Slider(
                key: sliderKey,
                min: 0,
                max: steps.toDouble(),
                divisions: steps,
                value: share.available ? share.step.toDouble() : 0,
                onChanged: share.available
                    ? (value) => onChanged(value.round())
                    : null,
              ),
            ),
          ),
          Row(
            children: [
              Text(
                l10n.partner_console_my_rebate,
                style: colors.textSecond.s14W400.copyWith(height: 1.3),
              ),
              const SizedBox(width: MSXUIConstants.spacing6),
              Text(
                MSXConsoleFormat.percentPlain(share.selfRate),
                style: colors.primary.s14W500.copyWith(height: 1.3),
              ),
              const Spacer(),
              Text(
                l10n.partner_console_friend_rebate,
                style: colors.textSecond.s14W400.copyWith(height: 1.3),
              ),
              const SizedBox(width: MSXUIConstants.spacing6),
              Text(
                MSXConsoleFormat.percentPlain(share.friendRate),
                style: colors.primary.s14W500.copyWith(height: 1.3),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
