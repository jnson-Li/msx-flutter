import 'package:flutter/material.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_center_utils.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

// ──────────────────────────────────────────────
// 【RN 卡券中心】领取记录列表组件（对应 RN 项目 src/views/card-center 的 CardRecordListHeader / CardRecordListItem）
// 与原生「我的卡券」页（本目录 MSXCouponCenterMainPage 系列）为两套独立实现，请勿混淆。
// ──────────────────────────────────────────────

/// 记录列表表头：左侧"时间/名称"，右侧"数量/权益"
class MSXCouponRecordListHeader extends StatelessWidget {
  const MSXCouponRecordListHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            context.l10n().coupon_center_record_col_name_time,
            style: context.h4().copyWith(color: context.cvColors().textSecond),
          ),
          Text(
            context.l10n().coupon_center_record_col_amount_benefit,
            style: context.h4().copyWith(color: context.cvColors().textSecond),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// 记录列表单项（对应 RN 项目 src/views/card-center 的 CardRecordListItem）
// ──────────────────────────────────────────────

/// 卡券领取记录单行
class MSXCouponRecordListItem extends StatefulWidget {
  final MSXCouponModel item;

  const MSXCouponRecordListItem({super.key, required this.item});

  @override
  State<MSXCouponRecordListItem> createState() =>
      _MSXCouponRecordListItemState();
}

class _MSXCouponRecordListItemState extends State<MSXCouponRecordListItem> {
  String? _resolvedTitle;

  @override
  void initState() {
    super.initState();
    _resolveTitle();
  }

  Future<void> _resolveTitle() async {
    if (!mounted) return;
    final title = await resolveCouponTypeLabelAsync(widget.item, context);
    if (mounted) setState(() => _resolvedTitle = title);
  }

  /// 解析适用场景文本
  String _resolveApplicableScenes() {
    final trialFundType = widget.item.trialFundType ?? 0;
    if (trialFundType == 1) {
      return context.l10n().coupon_center_detail_applicable_scenes_1;
    }
    if (trialFundType == 2) {
      return context.l10n().coupon_center_detail_applicable_scenes_2;
    }
    return widget.item.applicableScenarios ?? '--';
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final typeLabel =
        _resolvedTitle ?? resolveCouponTypeLabelSync(item, context);
    final acquiredTime = formatCouponTimestamp(item.acquiredAt);
    final faceValue = item.faceValue != null ? '${item.faceValue}' : '--';
    final unit = item.rewardUnit ?? '--';
    final scenes = _resolveApplicableScenes();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // 左侧：类型名称 + 领取时间
        ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.5 - 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                typeLabel,
                style:
                    context.h3().copyWith(color: context.cvColors().textFirst),
              ),
              const SizedBox(height: 4),
              Text(
                acquiredTime,
                style:
                    context.h4().copyWith(color: context.cvColors().textSecond),
              ),
            ],
          ),
        ),
        // 右侧：面值 + 单位，适用场景
        ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.5 - 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$faceValue $unit',
                style:
                    context.h3().copyWith(color: context.cvColors().textFirst),
              ),
              const SizedBox(height: 4),
              Text(
                scenes,
                maxLines: 2,
                textAlign: TextAlign.end,
                style:
                    context.h4().copyWith(color: context.cvColors().textSecond),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────
// 记录列表骨架屏单项
// ──────────────────────────────────────────────

/// 记录列表骨架屏
class MSXCouponRecordListItemSkeleton extends StatelessWidget {
  const MSXCouponRecordListItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: 100, height: 14).intoShimmer(context),
            const SizedBox(height: 4),
            const SizedBox(width: 80, height: 12).intoShimmer(context),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const SizedBox(width: 80, height: 14).intoShimmer(context),
            const SizedBox(height: 4),
            const SizedBox(width: 60, height: 12).intoShimmer(context),
          ],
        ),
      ],
    );
  }
}
