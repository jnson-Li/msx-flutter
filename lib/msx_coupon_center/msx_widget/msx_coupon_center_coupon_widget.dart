import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

const _cardMargin = EdgeInsets.fromLTRB(16, 0, 16, 12);
const _cardPadding = EdgeInsets.all(12);
const _cardRadius = BorderRadius.all(Radius.circular(8));
const _ticketWidth = 101.0;
const _ticketHeight = 85.0;
const _ticketAssets = 'assets/images/coupon_center';

class MSXCouponCenterCouponWidget extends StatelessWidget {
  const MSXCouponCenterCouponWidget({
    super.key,
    required this.model,
    this.title,
    this.useAction,
    this.taskAction,
    this.useActionLabel,
  });

  final MSXCouponCenterCouponModel model;
  final String? title;
  final VoidCallback? useAction;
  final VoidCallback? taskAction;

  /// 提供文案时，由调用方通过回调决定可用状态下是否显示可点击主按钮。
  final String? useActionLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final isDark = colors == MSXColors.dark();
    final status = model.userCouponStatus;
    final type = model.couponType;
    final isUsing = status == MSXCouponCenterCouponStatus.using;
    final isAvailable = status == MSXCouponCenterCouponStatus.init ||
        status == MSXCouponCenterCouponStatus.active ||
        isUsing;
    final scope = model.contractScope;
    final canUse = isAvailable &&
        (useActionLabel != null ? useAction != null : scope != null);
    // 只淡化不可使用的券面和状态，深色券面保留足够的文字对比。
    final inactiveTextColor = isDark ? colors.textSecond : colors.textDisable;

    // 待激活显示激活截止时间，其余状态统一显示卡券有效期。
    String dateLabel = l10n.coupon_center_validity_label;
    int? timestamp = model.couponExpireTime;
    String actionLabel =
        (status ?? MSXCouponCenterCouponStatus.expire).name(context);
    switch (status) {
      case MSXCouponCenterCouponStatus.init:
        dateLabel = l10n.coupon_center_activation_deadline;
        timestamp = model.taskExpireTime;
        if (canUse) actionLabel = l10n.coupon_center_to_active;
        break;
      case MSXCouponCenterCouponStatus.active:
        if (canUse) actionLabel = l10n.go_redeem;
        break;
      case MSXCouponCenterCouponStatus.using:
        if (canUse) actionLabel = l10n.coupon_center_to_use;
        break;
      default:
        break;
    }
    final date = timestamp == null
        ? '-'
        : DateFormat('yyyy-MM-dd HH:mm:ss')
            .format(DateTime.fromMillisecondsSinceEpoch(timestamp));
    final secondaryStyle = TextStyle(color: colors.textSecond, fontSize: 12);

    // 券面固定使用 SVG 原始比例，中间信息可换行，操作胶囊在右侧垂直居中。
    return Padding(
      padding: _cardMargin,
      child: Material(
        color: context.cvColors().layerCard,
        borderRadius: _cardRadius,
        child: Padding(
          padding: _cardPadding,
          child: Row(
            children: [
              _buildTicket(
                context,
                canUse: isAvailable,
                isDark: isDark,
                inactiveTextColor: inactiveTextColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title ??
                          scope?.label(context) ??
                          type?.name(context) ??
                          l10n.bonuses,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textFirst,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(dateLabel.trimRight(), style: secondaryStyle),
                    Text(date, style: secondaryStyle),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: taskAction,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              l10n.coupon_center_coupon_usage_rules,
                              style: secondaryStyle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.info_outline,
                              color: colors.textSecond, size: 11),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: canUse
                    ? (isDark ? colors.textFirst : MSXJCBaseColor.gray15)
                    : colors.btnSoft,
                borderRadius: BorderRadius.circular(24),
                child: InkWell(
                  onTap: canUse ? useAction : null,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 60,
                      maxWidth: 84,
                      minHeight: 32,
                    ),
                    alignment: Alignment.center,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      useActionLabel ?? actionLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color:
                            canUse ? colors.textInverseMain : inactiveTextColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTicket(
    BuildContext context, {
    required bool canUse,
    required bool isDark,
    required Color inactiveTextColor,
  }) {
    final asset = canUse
        ? '$_ticketAssets/coupon_right_high_icon.svg'
        : isDark
            ? '$_ticketAssets/coupon_left_gray_icon_dark.svg'
            : '$_ticketAssets/coupon_left_gray_icon.svg';

    // 分类标签在票券虚线之上，面值和币种在下方居中显示。
    return SizedBox(
      width: _ticketWidth,
      height: _ticketHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(asset),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                SizedBox(
                  height: 25,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.l10n().coupon_center_futures_coupon_label,
                        style: TextStyle(
                          color: canUse
                              ? MSXJCBaseColor.primary9
                              : inactiveTextColor,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          Text(
                            model.distributeAmount
                                    ?.toString()
                                    .toDecimalString() ??
                                '-',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: canUse ? Colors.black : inactiveTextColor,
                            ),
                          ),
                          Text(
                            model.currency?.toUpperCase() ?? '-',
                            style: TextStyle(
                              fontSize: 10,
                              color: canUse
                                  ? MSXJCBaseColor.gray8
                                  : inactiveTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MSXCouponCenterCouponShimmerWidget extends StatelessWidget {
  const MSXCouponCenterCouponShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 骨架屏沿用卡片和券面的尺寸，加载完成后列表间距保持一致。
    return Container(
      margin: _cardMargin,
      padding: _cardPadding,
      decoration: BoxDecoration(
        color: colors == MSXColors.dark()
            ? colors.container
            : MSXJCBaseColor.gray2,
        borderRadius: _cardRadius,
      ),
      child: Row(
        children: [
          const SizedBox(width: _ticketWidth, height: _ticketHeight)
              .intoShimmer(context),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: 96, height: 16).intoShimmer(context),
                const SizedBox(height: 8),
                const SizedBox(width: 112, height: 12).intoShimmer(context),
                const SizedBox(height: 8),
                const SizedBox(width: 48, height: 12).intoShimmer(context),
              ],
            ),
          ),
          const SizedBox(width: 60, height: 32).intoShimmer(context),
        ],
      ),
    );
  }
}
