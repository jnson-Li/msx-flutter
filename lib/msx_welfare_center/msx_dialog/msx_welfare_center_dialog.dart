import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_throttle_debounce.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../msx_upgrade/msx_localization_utils.dart';

/// 兑换成功
const String redemptionSuccess = "redemption_success";

/// 自有资金余额不足
const String insufficientCapital = "insufficient_capital";

/// 合约帐户有旧体验金余额，且抵扣比例不一致， 是否移除旧体验金并完成兑换？
const String inconsistentDeductionRatioAndExistenceBonus =
    "inconsistent_deduction_ratio_and_existence_bonus";

/// U本位合约帐户有旧体验金余额且抵扣比例不一致， 请平仓或撤单后再试。
const String inconsistentDeductionRatioAndExistencePositions =
    "inconsistent_deduction_ratio_and_existence_positions";
const String inconsistentDeductionRatioAndExistenceOrders =
    "inconsistent_deduction_ratio_and_existence_orders";

void showRedemptionInstructionsDialog(
    {required BuildContext context,
    required String couponDistributeRecordId,
    num? balanceLowerLimit,
    String? currencyName,
    required Function onRefresh,
    bool showToastOnSuccess = false,
    bool isDeduct = false}) {
  showBasicDialog(
    context: context,
    title: context.l10n().redemption_instructions,
    customContent: isDeduct
        ? _deductInstructionsBuilder(context)
        : _redemptionInstructionsBuilder(context, balanceLowerLimit, currencyName),
    positiveText: context.l10n().redeem_now,
    positiveOnPressed: MSXEventFilter.throttle('dialogPositivePress', () {
      Navigator.of(context).pop();
      if (showToastOnSuccess) {
        _requestWelfareCenterExchangeWithtoastContent(
          context,
          couponDistributeRecordId,
          onRefresh,
        );
      } else {
        _requestWelfareCenterExchange(
            context, couponDistributeRecordId, balanceLowerLimit, currencyName, onRefresh);
      }
    }),
  );
}

/// 请求兑换
void _requestWelfareCenterExchange(
    BuildContext context,
    String couponDistributeRecordId,
    num? balanceLowerLimit,
    String? currencyName,
    Function onRefresh) {
  MSXWelfareCenterRepository()
      .welfareCouponExchange(couponDistributeRecordId)
      .then((value) {
    onRefresh();
    // 兑换成功
    showWelfareCouponExchangeResult(
            context,
            context.l10n().frozen_go_trade,
            couponDistributeRecordId,
            redemptionSuccess,
            "",
            balanceLowerLimit,
            currencyName,
            onRefresh);
  }, onError: (error) {
    showError(error, context, couponDistributeRecordId, balanceLowerLimit,
        currencyName, onRefresh);
  });
}

/// 请求兑换（成功后显示toast）
void _requestWelfareCenterExchangeWithtoastContent(
    BuildContext context,
    String couponDistributeRecordId,
    Function onRefresh) {
  MSXWelfareCenterRepository()
      .welfareCouponExchange(couponDistributeRecordId)
      .then((value) {
    onRefresh();
    // 兑换成功，显示toast
    if (context.mounted) {
      XCMToast.success(context.l10n().redemption_successful);
    }
  }, onError: (error) {
    // 显示错误toast
    if (context.mounted) {
      if (error is MSXJCBizError) {
        if(error.mc.isNotEmpty){
          var errorMsg =  MSXLocalizationUtils.getString(context,error.mc);
          XCMToast.error(errorMsg);
        }else{
          XCMToast.error(context.l10n().redemption_failed);
        }
      } else {
        XCMToast.error(context.l10n().redemption_failed);
      }
    }
  });
}

/// 兑换说明内容
Widget _redemptionInstructionsBuilder(
  BuildContext context,
  num? balanceLowerLimit,
  String? currencyName,
) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        context.l10n().redemption_instructions_content.format([
          balanceLowerLimit.toString(),
          currencyName?.toUpperCase() ?? "",
        ]),
        style: context
            .h4()
            .copyWith(color: context.cvColors().textFirst),
      ),
      const SizedBox(height: 20),
      Text(
        context.l10n().redemption_instructions_note,
        style: context.h4().copyWith(color: context.cvColors().red),
      ),
    ],
  );
}

/// 抵扣金兑换说明内容
Widget _deductInstructionsBuilder(BuildContext context) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        context.l10n().deduct_instructions_content,
        style: context
            .h4()
            .copyWith(color: context.cvColors().textFirst),
      ),
      const SizedBox(height: 20),
      Text(
        context.l10n().deduct_instructions_note,
        style: context.h4().copyWith(color: context.cvColors().red),
      ),
    ],
  );
}

/// 兑换结果
Future<void> showWelfareCouponExchangeResult(
    BuildContext context,
    String positiveText,
    String couponDistributeRecordId,
    String? result,
    String? resultDetail,
    num? balanceLowerLimit,
    String? currencyName,
    Function onRefresh) {
  return showBasicDialog(
    context: context,
    ifShowClose: true,
    title: context.l10n().tips,
    customContent: Center(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SvgPicture.asset(
            context.asset(
                result == redemptionSuccess
                    ? MsximageAsset.assetSvgMsxIconsToastSuccess
                    : MsximageAsset.assetSvgMsxIconsToastError,
                noDark: true),
            width: 40,
            height: 40,
          ),
          const SizedBox(
            height: 10,
          ),
          Text(
            result == redemptionSuccess
                ? context.l10n().redemption_successful
                : context.l10n().redemption_failed,
            style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
          ),
          Visibility(
            visible: result != redemptionSuccess,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                resultDetail ?? "",
                style: context.h4(),
              ),
            ),
          )
        ],
      ),
    ),
    negativeText: (result == insufficientCapital ||
            result == inconsistentDeductionRatioAndExistenceBonus)
        ? context.l10n().cancel
        : null,
    positiveText: positiveText,
    positiveOnPressed: MSXEventFilter.throttle('dialogPositivePress', () {
      Navigator.of(context).pop();
      // 确认按钮执行流程
      if (result == redemptionSuccess ||
          result == inconsistentDeductionRatioAndExistencePositions ||
          result == inconsistentDeductionRatioAndExistenceOrders) {
        //前往交易
        context.go("/");
        eventBus.fire(MSXFuturesTabSelectEvent(), sticky: true);
      } else if (result == insufficientCapital) {
        //前往划转
        String path = MSXRouterManifest.transferMain(MSXTransferAccountTag.Spot.value,
            MSXTransferAccountTag.USDTFutures.value, "usdt", "");
        context.push(path);
      } else {
        //移除旧体验金
        MSXWelfareCenterRepository()
            .welfareCouponReplace(couponDistributeRecordId)
            .then((value) {
          if (value == true) {
            onRefresh();
            // 移除成功
            showWelfareCouponExchangeResult(
                    context,
                    context.l10n().frozen_go_trade,
                    couponDistributeRecordId,
                    redemptionSuccess,
                    "",
                    balanceLowerLimit,
                    currencyName,
                    onRefresh);
          }
        }, onError: (error) {
          showError(error, context, couponDistributeRecordId, balanceLowerLimit,
              currencyName, onRefresh);
        });
      }
    },
    ),
  );
}

/// 接口错误提示
void showError(
    Object error,
    BuildContext context,
    String couponDistributeRecordId,
    num? balanceLowerLimit,
    String? currencyName,
    Function onRefresh) {
  if (error is MSXJCBizError) {
    switch (error.mc) {
      case insufficientCapital:
      // 自有余额不足
        showWelfareCouponExchangeResult(
            context,
            context.l10n().transfer_now,
            couponDistributeRecordId,
            insufficientCapital,
            context.l10n().redemption_failed_balance.format([
              balanceLowerLimit.toString(),
              currencyName?.toUpperCase() ?? ""
            ]),
            balanceLowerLimit,
            currencyName,
            onRefresh);
        break;
      case inconsistentDeductionRatioAndExistenceBonus:
      // 移除旧体验金
        showWelfareCouponExchangeResult(
            context,
            context.l10n().confirm_removal,
            couponDistributeRecordId,
            inconsistentDeductionRatioAndExistenceBonus,
            context.l10n().redemption_failed_remove_old_bonus,
            balanceLowerLimit,
            currencyName,
            onRefresh);
        break;
      case inconsistentDeductionRatioAndExistencePositions:
      case inconsistentDeductionRatioAndExistenceOrders:
      // 移除旧体验金
        showWelfareCouponExchangeResult(
            context,
            context.l10n().frozen_go_trade,
            couponDistributeRecordId,
            inconsistentDeductionRatioAndExistencePositions,
            context.l10n().redemption_failed_remove_trade,
            balanceLowerLimit,
            currencyName,
            onRefresh);
        break;
      default:
        break;
    }
  }
}
