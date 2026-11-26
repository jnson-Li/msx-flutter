import 'package:dartx/dartx.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_decimal.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';

/// 共用规则弹窗的标题、内容和底部按钮布局，由入口决定按钮文案及点击行为。
Future<void> showCouponRuleSheet(
  BuildContext context, {
  required MSXCouponCenterCouponModel coupon,
  required MSXCouponCenterCouponTaskModel task,
  required String confirmTitle,
  required VoidCallback onConfirm,
  VoidCallback? onClose,
}) {
  return showCustomBottomSheet(
    context,
    title: context.l10n().coupon_center_coupon_rule,
    customWidgets: [
      const SizedBox(height: 16),
      MSX_CouponRuleContent(coupon: coupon, task: task),
      const SizedBox(height: 16),
    ],
    isShowCancel: false,
    confirmTitle: confirmTitle,
    onConfirm: onConfirm,
    onClose: onClose,
    isShowCloseBtn: true,
  );
}

/// 格式化交易对数组：将 BTC_USDT 格式化为 BTCUSDT
String formatCouponSymbols(List<String> symbols) {
  if (symbols.isEmpty) return '';
  // 去掉下划线并转为大写，然后用逗号连接
  return symbols
      .map((s) => s.trim().replaceAll('_', '').toUpperCase())
      .where((s) => s.isNotEmpty)
      .join(', ');
}

class MSX_CouponRuleContent extends StatelessWidget {
  const MSX_CouponRuleContent({
    super.key,
    required this.coupon,
    required this.task,
  });

  final MSXCouponCenterCouponModel coupon;
  final MSXCouponCenterCouponTaskModel task;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final List<Widget> children = [
      MSX_CouponRuleRow(
        title: context.l10n().coupon_center_coupon_status,
        value: coupon.contractScope != null &&
                coupon.userCouponStatus == MSXCouponCenterCouponStatus.active
            ? l10n.otc_pay_method_used
            : coupon.userCouponStatus?.name(context) ?? l10n.no_data,
      ),
      const SizedBox(height: 16),
    ];

    // 赠金和体验金展示各自的使用限制，抵扣金展示比例及剩余额度。
    if (coupon.couponType == MSXCouponCenterType.deduction) {
      if (coupon.deductionRatio != null) {
        children.add(MSX_CouponRuleRow(
          title: l10n.deduction_ratio,
          value: formatCouponDeductionRatio(coupon.deductionRatio),
        ));
        children.add(const SizedBox(height: 16));
      }
      final remaining = coupon.currentValue;
      final total = coupon.thresholdValue;
      if (remaining != null && total != null) {
        children.add(MSX_CouponRuleRow(
          title: l10n.msx_pay_remaining,
          value: '${remaining.toString().toDecimalString() ?? '-'}/'
              '${total.toString().toDecimalString() ?? '-'}',
        ));
        children.add(const SizedBox(height: 16));
      }
    } else {
      final isGrant = coupon.couponType == MSXCouponCenterType.futureExperience;
      final balanceLowerLimit = coupon.balanceLowerLimit;
      children.add(Column(children: [
        MSX_CouponRuleRow(
            title: isGrant
                ? context.l10n().coupon_center_lever_limit
                : context.l10n().deduction_ratio,
            value: isGrant
                ? '${coupon.lever ?? '-'}X'
                : formatCouponDeductionRatio(coupon.deductionRatio)),
        const SizedBox(height: 16),
        if (isGrant ||
            (balanceLowerLimit != null && balanceLowerLimit > Decimal.zero))
          MSX_CouponRuleRow(
              title: isGrant
                  ? context.l10n().coupon_center_symbol_limit
                  : context.l10n().futures_balance_own_funds,
              value: isGrant
                  ? _symbolLimit()
                  : '≥ $balanceLowerLimit ${coupon.currency?.toUpperCase() ?? '-'}'),
        const SizedBox(height: 16),
      ]));
    }

    /// 激活方式
    switch (coupon.userCouponStatus) {
      case MSXCouponCenterCouponStatus.init:
      case MSXCouponCenterCouponStatus.active:
      case MSXCouponCenterCouponStatus.using:
      case MSXCouponCenterCouponStatus.used:
      case MSXCouponCenterCouponStatus.expire:
        if (task.taskItemTypeConditions?.isNotEmpty ?? false) {
          Widget? defaultTaskItem;
          Widget? kycTaskItem;

          for (var element in task.taskItemTypeConditions!) {
            switch (element?.taskItemType) {
              case MSXCouponCenterTaskItemType.depositTotalNetAssets:
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .coupon_center_task_deposit
                      .format([
                    element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXCouponCenterTaskItemType.futuresFirstTradeVolume:
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .coupon_center_task_futures_first_trade
                      .format([
                    element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXCouponCenterTaskItemType.futuresNDayTradeVolume:
                final thresholds = element?.taskItemTypeConditions?.split(',');
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .coupon_center_task_futures_trade
                      .format([
                    thresholds?.firstOrNull ?? '-',
                    thresholds?.lastOrNull?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXCouponCenterTaskItemType.futuresFirstTransferInAssets:
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .coupon_center_task_futures_first_transfer
                      .format([
                    element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXCouponCenterTaskItemType.futuresTransferInTotalAssets:
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .coupon_center_task_futures_transfer
                      .format([
                    element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXCouponCenterTaskItemType.kycPrimaryCertification:
                kycTaskItem = MSX_RuleTaskItemDescription(
                  description: context.l10n().auth_verification,
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXCouponCenterTaskItemType.kycAdvancedCertification:
                kycTaskItem = MSX_RuleTaskItemDescription(
                  description: context.l10n().auth_verification,
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXCouponCenterTaskItemType.kycEnterpriseCertification:
                kycTaskItem = MSX_RuleTaskItemDescription(
                  description: context.l10n().coupon_center_task_kyc_enterprise,
                  isFinished: element?.isFinished ?? false,
                );
                break;
              default:
                break;
            }
          }

          List<Widget> activeItems = [];
          if (kycTaskItem != null) {
            activeItems.add(kycTaskItem);
            if (defaultTaskItem != null) {
              activeItems.add(const SizedBox(height: 8));
            }
          }
          if (defaultTaskItem != null) {
            activeItems.add(defaultTaskItem);
          }
          if (activeItems.isNotEmpty) {
            children.add(Text(
              context.l10n().coupon_center_active_mode,
              style: context.cvColors().textSecond.s16W400,
            ));
            children.add(const SizedBox(height: 8));
            children.add(Container(
              height: 1,
              color: context.cvColors().bgStrokePrimaryLine,
            ));
            children.add(const SizedBox(height: 12));
            children.add(Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: activeItems,
            ));
          }

          if (defaultTaskItem != null) {
            final progress =
                couponTaskProgress(coupon.currentValue, coupon.thresholdValue);

            /// 进度
            Widget progressWidget = Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: context.cvColors().blackWhiteA8,
                      color: context.cvColors().main,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${coupon.currentValue?.toString().toDecimalString() ?? '-'}/${coupon.thresholdValue?.toString().toDecimalString() ?? '-'}',
                  style: context.cvColors().textSecond.s16W400,
                ),
              ],
            );
            children.add(progressWidget);
            children.add(const SizedBox(height: 20));
          }
        }
        break;
      default:
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  String _symbolLimit() {
    // 卡券中心的赠金也可能只下发单个交易对。
    final symbols = formatCouponSymbols(coupon.symbols ?? const []);
    return symbols.isNotEmpty ? symbols : coupon.symbol?.toUpperCase() ?? '-';
  }
}

class MSX_CouponRuleRow extends StatelessWidget {
  const MSX_CouponRuleRow({
    super.key,
    required this.title,
    required this.value,
  });

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            title,
            style: context.cvColors().textSecond.s16W400,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: context.cvColors().textFirst.s16W400,
          ),
        ),
      ],
    );
  }
}

class MSX_RuleTaskItemDescription extends StatelessWidget {
  const MSX_RuleTaskItemDescription({
    super.key,
    required this.description,
    required this.isFinished,
  });

  final String description;
  final bool isFinished;

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.start,
      text: TextSpan(
        style: context.h4().copyWith(color: context.cvColors().textFirst),
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: SvgPicture.asset(
              isFinished
                  ? context.asset(MsximageAsset.assetSvgMsxIconsToastSuccess,
                      noDark: true)
                  : context.asset(MsximageAsset.assetSvgMsxIconsToastError,
                      noDark: true),
              width: 16,
              height: 16,
            ),
          ),
          TextSpan(text: description),
        ],
      ),
    );
  }
}
