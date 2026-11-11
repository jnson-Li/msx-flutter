import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';

/// 返佣分配滑块：标题 + 0–100% 按 1% 一档的滑块，下方左侧我的占比、右侧好友占比。
///
/// 滑块值即我的占比整数档位，好友得到剩余部分，与 Web 端创建邀请码一致。
class MSXRebateSplitSlider extends StatelessWidget {
  const MSXRebateSplitSlider({
    super.key,
    required this.title,
    required this.split,
    required this.onChanged,
  });

  final String title;
  final MSXInviteCodeSplit split;
  final ValueChanged<int> onChanged;

  static const sliderKey = Key('partner_console_rebate_split_slider');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: colors.textFirst.s16W500.copyWith(height: 1.3)),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              activeTrackColor: colors.textFirst,
              inactiveTrackColor: colors.borderSubtle,
              thumbColor: colors.layerModel,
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
                max: MSXInviteCodeSplit.maxPercent.toDouble(),
                divisions: MSXInviteCodeSplit.maxPercent,
                value: split.selfPercent.toDouble(),
                onChanged: (value) => onChanged(value.round()),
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
                '${split.selfPercent}%',
                style: colors.primary.s14W500.copyWith(height: 1.3),
              ),
              const Spacer(),
              Text(
                l10n.partner_console_friend_rebate,
                style: colors.textSecond.s14W400.copyWith(height: 1.3),
              ),
              const SizedBox(width: MSXUIConstants.spacing6),
              Text(
                '${split.friendPercent}%',
                style: colors.primary.s14W500.copyWith(height: 1.3),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
