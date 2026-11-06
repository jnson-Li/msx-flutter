import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_fee_deduction_info_sheet.dart';

/// 交易面板使用服务端偏好，只在 PUT 已受理后改变开关。
class MSXTradeFeeDeduction extends StatefulWidget {
  const MSXTradeFeeDeduction({super.key, this.controller});
  final MSXFeeDeductionController? controller;

  @override
  State<MSXTradeFeeDeduction> createState() => _MSXTradeFeeDeductionState();
}

class _MSXTradeFeeDeductionState extends State<MSXTradeFeeDeduction> {
  bool _previewing = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return const SizedBox.shrink();
    return AnimatedBuilder(animation: controller, builder: (context, child) {
      if (!controller.visible) return const SizedBox.shrink();
      final colors = context.cvColors();
      final overview = controller.overview!;
      final label = context.l10n().trade_fee_deduction;
      final badge = context.l10n().trade_fee_discount_percent(overview.discountPercent);
      // 文案整体缩放，开关宽度固定；保存仅刷新抵扣设置区域，不监听高频行情。
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Align(alignment: Alignment.centerLeft,
            child: FittedBox(fit: BoxFit.scaleDown, child: Row(children: [
              Text(label, style: TextStyle(fontSize: 12, color: colors.textSecond)),
              const SizedBox(width: 4),
              Container(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFFB5FF28),
                  borderRadius: BorderRadius.circular(2)),
                child: Text(badge, style: const TextStyle(fontSize: 10, color: Colors.black))),
            ])),
          )),
          const SizedBox(width: 6),
          Semantics(label: '$label $badge', child: SizedBox(width: 32, height: 28,
            child: FittedBox(child: CupertinoSwitch(
              value: overview.enabled,
              activeTrackColor: const Color(0xFFB5FF28),
              inactiveTrackColor: colors.bgThird,
              onChanged: controller.canInteract && !_previewing
                  ? (value) => _toggle(controller, overview, value) : null,
            )),
          )),
        ]),
      );
    });
  }

  Future<void> _toggle(MSXFeeDeductionController controller,
      MSXFeeDeductionOverview overview, bool value) async {
    if (!controller.canInteract || controller.overview != overview) return;
    final key = controller.contextKey;
    // 四类交易统一：开启先预览确认，关闭直接保存；开关均在接口受理后更新。
    // 开启失败后重试仍需确认；关闭失败后直接重试，结果未知时沿用原幂等操作。
    if (value) {
      if (!controller.beginPreview(overview)) return;
      setState(() => _previewing = true);
      bool? confirmed;
      try {
        confirmed = await MSXFeeDeductionInfoSheet.show(context,
            requestedEnabled: value, overview: overview,
            displayName: controller.displaySymbol,
            onBuyMsx: () => pushToSpotTrade(symbol: 'msx_usdt', side: 'BUY'));
      } finally {
        controller.endPreview(overview);
      }
      if (!mounted) return;
      setState(() => _previewing = false);
      if (confirmed == null) return;
    }
    if (!mounted || key != controller.contextKey) return;
    final issue = await controller.save(expected: overview, enabled: value);
    if (!mounted || key != controller.contextKey || !controller.currentAccount) return;
    if (issue == null) {
      XCMToast.success(value
          ? context.l10n().fee_deduction_enabled
          : context.l10n().fee_deduction_disabled);
    } else {
      _showIssue(issue);
    }
  }

  void _showIssue(MSXFeeDeductionIssue issue) {
    final strings = context.l10n();
    String message;
    switch (issue) {
      case MSXFeeDeductionIssue.balanceUnavailable:
      case MSXFeeDeductionIssue.insufficient:
      case MSXFeeDeductionIssue.invalidAsset:
        // 资产用途和余额均由服务端校验，接口错误已走通用处理，不再添加本地提示。
        return;
      case MSXFeeDeductionIssue.conflict:
        message = strings.fee_deduction_conflict;
        break;
      case MSXFeeDeductionIssue.unknown:
        message = strings.fee_deduction_unknown;
        break;
      case MSXFeeDeductionIssue.unavailable:
        message = strings.fee_deduction_unavailable;
        break;
    }
    XCMToast.error(message);
  }
}
