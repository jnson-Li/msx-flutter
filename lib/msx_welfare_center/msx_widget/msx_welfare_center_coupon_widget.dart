import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_welfare_center_coupon_model.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWelfareCenterCouponWidget extends StatelessWidget {
  const MSXWelfareCenterCouponWidget(
      {super.key, required this.model, this.useAction, this.taskAction});

  final MSXWelfareCenterCouponModel model;
  final VoidCallback? useAction;
  final VoidCallback? taskAction;

  @override
  Widget build(BuildContext context) {
    return _buildWidget(context);
  }

  Widget _buildWidget(BuildContext context) {
    // 卡券背景图
    String couponAssetName;
    // 面值颜色
    Color distributeColor;
    // 主要字体颜色
    Color mainTextColor;
    // 次要字体颜色
    Color subTextColor;
    // 按钮背景色
    Color activeBgColor;
    // 按钮字体色
    Color activeTextColor;
    switch (model.userCouponStatus) {
      case MSXWelfareCenterCouponStatus.init:
      case MSXWelfareCenterCouponStatus.active:
        couponAssetName =
            context.asset(MsximageAsset.assetSvgMsxWelfareCouponAvailable);
        distributeColor = context.cvColors().textBlack;
        mainTextColor = context.cvColors().textFirst;
        subTextColor = context.cvColors().textSecond;
        activeBgColor = context.cvColors().main;
        activeTextColor = context.cvColors().textBlack;
        break;
      case MSXWelfareCenterCouponStatus.used:
        couponAssetName =
            context.asset(MsximageAsset.assetSvgMsxWelfareCouponUnavailable);
        distributeColor = context.cvColors().textSecond;
        mainTextColor = context.cvColors().textFirst;
        subTextColor = context.cvColors().textSecond;
        activeBgColor = context.cvColors().blackWhiteA8;
        activeTextColor = context.cvColors().textSecond;
        break;
      default:
        couponAssetName =
            context.asset(MsximageAsset.assetSvgMsxWelfareCouponUnavailable);
        distributeColor = context.cvColors().blackWhiteA20;
        mainTextColor = context.cvColors().textDisable;
        subTextColor = context.cvColors().textDisable;
        activeBgColor = context.cvColors().blackWhiteA8;
        activeTextColor = context.cvColors().blackWhiteA20;
        break;
    }

    // 按钮标题
    String actionText = context.l10n().welfare_center_coupon_status_expire;
    switch (model.userCouponStatus) {
      case MSXWelfareCenterCouponStatus.init:
        actionText = context.l10n().welfare_center_to_active;
        break;
      case MSXWelfareCenterCouponStatus.active:

        /// 如果是合约体验金券，显示去兑换，其他类型显示去使用
        if (model.couponType == MSXWelfareCenterCouponType.futureBonus) {
          actionText = context.l10n().go_redeem;
        } else {
          actionText = context.l10n().welfare_center_to_use;
        }
        break;
      case MSXWelfareCenterCouponStatus.used:
        actionText = context.l10n().welfare_center_coupon_status_used;
        break;
      default:
        break;
    }

    String taskDescription = '';
    bool isEnableInfo = true;
    switch (model.userCouponStatus) {
      case MSXWelfareCenterCouponStatus.init:
        if (model.taskItemType != null) {
          switch (model.taskItemType) {
            case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
              final taskMessage = context
                  .l10n()
                  .welfare_center_task_deposit
                  .format([model.thresholdValue?.toDecimalString() ?? '-']);
              final taskProgress =
                  '${model.currentValue?.toDecimalString() ?? '-'}/${model.thresholdValue?.toDecimalString() ?? '-'}';
              taskDescription =
                  '$taskMessage, ${context.l10n().welfare_center_current_progress}: $taskProgress';
              break;
            case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
              final taskMessage = context
                  .l10n()
                  .welfare_center_task_futures_first_trade
                  .format([model.thresholdValue?.toDecimalString() ?? '-']);
              final taskProgress =
                  '${model.currentValue?.toDecimalString() ?? '-'}/${model.thresholdValue?.toDecimalString() ?? '-'}';
              taskDescription =
                  '$taskMessage, ${context.l10n().welfare_center_current_progress}: $taskProgress';
              break;
            case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
              final thresholds = model.taskItemTypeConditions?.split(',');
              final taskMessage = context
                  .l10n()
                  .welfare_center_task_futures_trade
                  .format([
                thresholds?.firstOrNull ?? '-',
                thresholds?.lastOrNull?.toDecimalString() ?? '-'
              ]);
              final taskProgress =
                  '${model.currentValue?.toDecimalString() ?? '-'}/${thresholds?.lastOrNull?.toDecimalString() ?? '-'}';
              taskDescription =
                  '$taskMessage, ${context.l10n().welfare_center_current_progress}: $taskProgress';
              break;
            case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
              final taskMessage = context
                  .l10n()
                  .welfare_center_task_futures_first_transfer
                  .format([model.thresholdValue?.toDecimalString() ?? '-']);
              final taskProgress =
                  '${model.currentValue?.toDecimalString() ?? '-'}/${model.thresholdValue?.toDecimalString() ?? '-'}';
              taskDescription =
                  '$taskMessage, ${context.l10n().welfare_center_current_progress}: $taskProgress';
              break;
            case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
              final taskMessage = context
                  .l10n()
                  .welfare_center_task_futures_transfer
                  .format([model.thresholdValue?.toDecimalString() ?? '-']);
              final taskProgress =
                  '${model.currentValue?.toDecimalString() ?? '-'}/${model.thresholdValue?.toDecimalString() ?? '-'}';
              taskDescription =
                  '$taskMessage, ${context.l10n().welfare_center_current_progress}: $taskProgress';
              break;
            default:
              break;
          }
        }
        break;
      default:
        List<String> limits = [];
        switch (model.couponType) {
          case MSXWelfareCenterCouponType.futureBonus:

            /// 合约体验金显示条件
            if (model.deductionRatio != null) {
              limits.add(
                  '${context.l10n().deduction_ratio}: ${(model.deductionRatio!.decimal * 100.decimal).toString().toPercentsString(mode: MSXRoundingMode.truncate, scale: 0) ?? '-'}%');
            }
            if (model.balanceLowerLimit != null) {
              limits.add(
                  '${context.l10n().futures_balance_own_funds}: ≥  ${model.balanceLowerLimit} ${model.currency?.toUpperCase() ?? '-'}');
            }
            if (limits.isNotEmpty) {
              taskDescription = limits.join(', ');
            } else {
              isEnableInfo = model.taskItemType != null;
              taskDescription = context.l10n().welfare_center_no_limit;
            }
            break;
          default:

            /// 合约赠金显示条件
            if (model.lever != null) {
              limits.add(
                  '${context.l10n().welfare_center_lever_limit}: ${model.lever ?? '-'}X');
            }
            if (model.symbol != null) {
              limits.add(
                  '${context.l10n().welfare_center_symbol_limit}: ${model.symbol?.replaceFirst('_', '').toUpperCase() ?? '-'}');
            }
            if (limits.isNotEmpty) {
              taskDescription = limits.join(', ');
            } else {
              isEnableInfo = model.taskItemType != null;
              taskDescription = context.l10n().welfare_center_no_limit;
            }
            break;
        }
        break;
    }

    String expireTimeText = '';
    switch (model.userCouponStatus) {
      case MSXWelfareCenterCouponStatus.init:
        String time = model.taskExpireTime != null
            ? DateFormat('yyyy-MM-dd HH:mm:ss').format(
                DateTime.fromMillisecondsSinceEpoch(model.taskExpireTime ?? 0))
            : '-';
        expireTimeText =
            '${context.l10n().welfare_center_activation_deadline} $time';
        break;
      case MSXWelfareCenterCouponStatus.used:
        String time = model.couponUsedTime != null
            ? DateFormat('yyyy-MM-dd HH:mm:ss').format(
                DateTime.fromMillisecondsSinceEpoch(model.couponUsedTime ?? 0))
            : '-';
        expireTimeText = '${context.l10n().welfare_center_used_time} $time';
        break;
      default:
        String time = model.couponExpireTime != null
            ? DateFormat('yyyy-MM-dd HH:mm:ss').format(
                DateTime.fromMillisecondsSinceEpoch(
                    model.couponExpireTime ?? 0))
            : '-';
        expireTimeText = '${context.l10n().welfare_center_expire_time} $time';
        break;
    }

    // 券类型
    String couponType = model.underlyingType == MSXUnderlyingType.U_BASED.name
        ? context.l10n().welfare_center_u_contract
        : context.l10n().futures_contract_c_f;

    final imageHeight = (MediaQuery.of(context).size.width - 32) * 0.4;
    final leftWidth = (MediaQuery.of(context).size.width - 32) * 0.28;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      width: double.infinity,
      height: imageHeight,
      child: Stack(children: [
        Positioned.fill(
            child: SvgPicture.asset(
          couponAssetName,
          fit: BoxFit.fill,
        )),
        Positioned.fill(
          child: SizedBox(
            height: imageHeight,
            child: Row(
              children: [
                SizedBox(
                  width: leftWidth,
                  height: imageHeight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        model.distributeAmount?.toDecimalString() ?? '-',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: MSXFontWeightXT.medium,
                          color: distributeColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        model.currency?.toUpperCase() ?? '-',
                        textAlign: TextAlign.center,
                        style: context.h4().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: distributeColor,
                            ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 13, 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          model.couponType?.name(context) ??
                              context.l10n().bonuses,
                          style: context.h2().copyWith(color: mainTextColor),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          expireTimeText,
                          style: context.h4().copyWith(color: subTextColor),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(children: [
                              Container(
                                height: 24,
                                alignment: Alignment.center,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: context.cvColors().blackWhiteA8,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  couponType,
                                  style: context.h4().copyWith(
                                        color: mainTextColor,
                                      ),
                                ),
                              ),
                            ]),
                            InkWell(
                              onTap: useAction,
                              child: Container(
                                height: 24,
                                alignment: Alignment.center,
                                constraints: const BoxConstraints(maxWidth: 56),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: activeBgColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Text(
                                  breakWord(actionText),
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.h4().copyWith(
                                      fontWeight: MSXFontWeightXT.medium,
                                      color: activeTextColor),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                  width: 0.5,
                                  color: context.cvColors().blackWhiteA8,
                                  style: BorderStyle.solid),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: taskAction,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  breakWord(taskDescription),
                                  style: context
                                      .h4()
                                      .copyWith(color: subTextColor),
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              isEnableInfo
                                  ? Image.asset(
                                      context.asset(MsximageAsset.assetWebpMsxIconsInfo),
                                      width: 15,
                                      height: 15,
                                    )
                                  : const SizedBox(height: 15),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

class MSXWelfareCenterCouponShimmerWidget extends StatelessWidget {
  const MSXWelfareCenterCouponShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      height: 138,
      child: Row(
        children: [
          const SizedBox(
            width: 96,
            height: 138,
          ).intoShimmer(context),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 19, 13, 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(width: 60, height: 16).intoShimmer(context),
                  const SizedBox(width: double.infinity, height: 12)
                      .intoShimmer(context),
                  const SizedBox(width: 80, height: 24).intoShimmer(context),
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                            width: 1,
                            color: context.cvColors().blackWhiteA8,
                            style: BorderStyle.solid),
                      ),
                    ),
                  ),
                  const SizedBox(width: double.infinity, height: 12)
                      .intoShimmer(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
