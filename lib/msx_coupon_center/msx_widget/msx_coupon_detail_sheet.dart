import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_center_utils.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';

// 卡券详情 BottomSheet：打开后请求详情，失败时使用列表数据兜底。

class _MSXDetailContent {
  final List<String> lines;
  final bool numbered;

  const _MSXDetailContent({required this.lines, required this.numbered});
}

class _MSXDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _MSXDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  context.cvColors().textSecond.s14W400,
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              maxLines: 2,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textSecond.s14W400,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showMSXCouponDetailSheet({
  required BuildContext context,
  required MSXCouponModel coupon,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MSXCouponDetailSheetContent(coupon: coupon),
  );
}

class _MSXCouponDetailSheetContent extends StatefulWidget {
  final MSXCouponModel coupon;

  const _MSXCouponDetailSheetContent({required this.coupon});

  @override
  State<_MSXCouponDetailSheetContent> createState() =>
      _MSXCouponDetailSheetContentState();
}

class _MSXCouponDetailSheetContentState
    extends State<_MSXCouponDetailSheetContent> {
  bool _loading = true;
  MSXCouponModel? _detail;
  String _currentLang = 'en';

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final rewardId = widget.coupon.rewardId;
    final lang = await MSXLocalizationUtils().getCurrentLan();
    if (!mounted) return;
    _currentLang = lang;

    if (rewardId == null || rewardId.isEmpty) {
      setState(() => _loading = false);
      return;
    }

    try {
      final detail =
          await MSXCouponCenterRepository().getCouponDetail(rewardId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (error) {
      debugPrint('[CouponCenter] detail request failed: ${error.runtimeType}');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _resolveApplicableScenes() {
    final detail = _detail ?? widget.coupon;
    switch (detail.trialFundType) {
      case 1:
        return context.l10n().coupon_center_detail_applicable_scenes_1;
      case 2:
        return context.l10n().coupon_center_detail_applicable_scenes_2;
      default:
        return detail.applicableScenarios ?? '--';
    }
  }

  _MSXDetailContent _resolveDetailContent() {
    final detail = _detail ?? widget.coupon;

    // 服务端多语言内容优先，保留服务端换行，不额外添加序号。
    final localized = resolveLocalizedContent(
      detail.displayDetailLangs,
      _currentLang,
    );
    if (localized != null && localized.trim().isNotEmpty) {
      return _MSXDetailContent(
        lines: localized
            .split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList(),
        numbered: false,
      );
    }

    // 没有服务端详情时，按体验金类型展示本地规则。
    if (detail.trialFundType == 1) {
      return _MSXDetailContent(
        lines: [
          context.l10n().trial_bonus_rules1,
          context.l10n().trial_bonus_rules2,
          context.l10n().trial_bonus_rules3,
          context.l10n().trial_bonus_rules4,
          context.l10n().trial_bonus_rules5,
        ],
        numbered: true,
      );
    }
    if (detail.trialFundType == 2) {
      final ratio = formatLossDeductRatio(
        detail.lossDeductRatio ?? widget.coupon.lossDeductRatio,
      );
      return _MSXDetailContent(
        lines: [
          // 生成器按 arb placeholder 定义将 agent 规则生成为带参方法，内部完成 {ratio} 替换
          context.l10n().trial_bonus_agent_rules1(ratio),
          context.l10n().trial_bonus_agent_rules2(ratio),
          context.l10n().trial_bonus_agent_rules3(ratio),
          context.l10n().trial_bonus_agent_rules4(ratio),
        ],
        numbered: true,
      );
    }

    final displayDetail = detail.displayDetail?.trim() ?? '';
    return _MSXDetailContent(
      lines: displayDetail.isEmpty
          ? const []
          : displayDetail
              .split('\n')
              .map((line) => line.trim())
              .where((line) => line.isNotEmpty)
              .toList(),
      numbered: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: _loading
          ? const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            )
          : _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final detail = _detail ?? widget.coupon;
    final content = _resolveDetailContent();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                context.l10n().coupon_center_detail_title,
                textAlign: TextAlign.left,
                style: context.cvColors().textFirst.s18W500,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(), // 点击关闭
              child: Padding(
                // 增加点击热区，防止图标太小不好点
                padding: const EdgeInsets.all(8.0),
                child: Icon(
                  Icons.close, // 使用 Flutter 自带的关闭图标
                  size: 20,
                  color: context.cvColors().textFirst, // 颜色根据你的主题调整
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Column(
          children: [
            _MSXDetailRow(
              label: context.l10n().coupon_center_detail_claim_time,
              value: formatCouponTimestamp(detail.activatedAt),
            ),
            const SizedBox(height: 14),
            _MSXDetailRow(
              label: context.l10n().coupon_center_detail_expire_time,
              value: formatCouponTimestamp(detail.expireAt),
            ),
            const SizedBox(height: 14),
            _MSXDetailRow(
              label: context.l10n().coupon_center_detail_applicable_scenes,
              value: _resolveApplicableScenes(),
            ),
          ],
        ),
        if (content.lines.isNotEmpty) ...[
          const SizedBox(height: 22),
          Container(height: 1, color: context.cvColors().bgStrokePrimaryLine),
          const SizedBox(height: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < content.lines.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    content.numbered
                        ? '${index + 1}、${content.lines[index]}'
                        : content.lines[index],
                    style: context.cvColors().textSecond.s14W400,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 22),
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: double.infinity,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.cvColors().btnSoft,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              context.l10n().coupon_center_detail_close,
              style: context.cvColors().textFirst.s14W500,
            ),
          ),
        ),
      ],
    );
  }
}
