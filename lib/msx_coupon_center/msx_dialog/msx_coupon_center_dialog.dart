import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_service/msx_kyc_benefits_guard.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../msx_upgrade/msx_localization_utils.dart';
import '../../msx_widgets/msx_alert_bottom_sheet.dart';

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

/// 根据适用合约构造「前往交易」要发送的合约页跳转事件。
/// RWA 合约体验金去 RWA 合约页，其余（币币合约体验金等）去 U 本位合约页。
/// 抽成顶层纯函数便于定向测试断言适用合约与市场 key 的对应关系。
MSXFuturesTabSelectEvent futuresTradeEventForCoupon(
        MSXCouponContractScope? contractScope) =>
    MSXFuturesTabSelectEvent(
      type: contractScope == MSXCouponContractScope.rwa
          ? MSXKlineMarketType.rwaFutures.futuresMarketKey()
          : kFuturesU,
      side: 'open',
    );

/// 回到首页并切到对应的合约交易页。
/// 事件延后一帧发送，等 context.go("/") 的路由切换完成、主页监听就绪。
void goToFuturesTradeForCoupon(
    BuildContext context, MSXCouponContractScope? contractScope) {
  final tradeEvent = futuresTradeEventForCoupon(contractScope);
  context.go("/");
  WidgetsBinding.instance.addPostFrameCallback((_) {
    eventBus.fire(tradeEvent, sticky: true);
  });
}

/// 测试替换实名检查，避免页面测试请求真实用户资料；业务代码不得设置。
@visibleForTesting
Future<bool> Function(BuildContext)? couponRedeemKycCheckOverride;

/// 一轮兑换校验只持有一层全局加载，弹引导前释放，返回后可继续显示。
class MSXCouponRedeemLoading {
  bool _pending = false;
  bool _showing = false;

  Future<void> run(Future<void> Function() check) async {
    if (_pending) return;
    _pending = true;
    try {
      show();
      await check();
    } finally {
      _pending = false;
      dismiss();
    }
  }

  void show() {
    if (_showing) return;
    _showing = true;
    MSXLoading.show(blockTouches: true);
  }

  void dismiss() {
    if (!_showing) return;
    _showing = false;
    MSXLoading.dismiss(animation: false);
  }
}

/// 展示兑换说明并发起兑换。
///
/// 所有卡券兑换入口都经过此处，因此在展示说明前统一校验实名认证：
/// 未认证时由 [ensureKycBenefit] 引导认证，检查未通过、失败或页面已销毁时
/// 均不展示说明，也不会发起兑换请求。
/// [successTradeScope] 仅指定成功弹窗的交易目的地，兑换仍使用原卡券市场。
Future<void> showRedemptionInstructionsDialog(
    {required BuildContext context,
    required String couponDistributeRecordId,
    Decimal? balanceLowerLimit,
    String? currencyName,
    required Function onRefresh,
    bool showToastOnSuccess = false,
    bool isDeduct = false,
    MSXCouponContractScope? contractScope,
    MSXCouponContractScope? successTradeScope,
    bool Function()? canShow,
    VoidCallback? onBeforeDialog}) async {
  final session = MSXUserInfoCase().sessionGeneration;
  final allowed = await (couponRedeemKycCheckOverride?.call(context) ??
      ensureKycBenefit(context, MSXKycBenefit.couponRedeem,
          onBeforeVerification: onBeforeDialog));
  if (!allowed ||
      !context.mounted ||
      session != MSXUserInfoCase().sessionGeneration ||
      canShow?.call() == false) {
    return;
  }
  onBeforeDialog?.call();

  var confirmationHandled = false;
  void onConfirm() {
    if (confirmationHandled || !context.mounted) return;
    confirmationHandled = true;
    Navigator.of(context).pop();
    // 确认期间可以切换账号，旧券不能用新会话发起兑换。
    if (session != MSXUserInfoCase().sessionGeneration) return;
    if (showToastOnSuccess) {
      _requestWelfareCenterExchangeWithtoastContent(
        context,
        couponDistributeRecordId,
        onRefresh,
      );
    } else {
      _requestWelfareCenterExchange(context, couponDistributeRecordId,
          balanceLowerLimit, currencyName, onRefresh, contractScope,
          successTradeScope: successTradeScope);
    }
  }

  if (isDeduct) {
    showBasicDialog(
      context: context,
      title: context.l10n().redemption_instructions,
      customContent: _deductInstructionsBuilder(context),
      positiveText: context.l10n().redeem_now,
      positiveOnPressed: onConfirm,
    );
    return;
  }

  showCustomBottomSheet(
    context,
    title: context.l10n().redeem_trial_fund_confirm_title,
    customWidgets: [
      const SizedBox(height: 16),
      _trialFundInvalidWarning(context),
      const SizedBox(height: 16),
      Text(
        context.l10n().redeem_trial_fund_condition.format([
          balanceLowerLimit?.toString().toDecimalString() ?? '',
          currencyName?.toUpperCase() ?? '',
        ]),
        style: context.size16Color1D1D1F(),
      ),
      const SizedBox(height: 24),
    ],
    confirmTitle: context.l10n().redeem_now,
    onConfirm: onConfirm,
  );
}

void _notifyFuturesCouponRedeemed(
    MSXCouponContractScope? contractScope, int session) {
  if (contractScope == null) return;
  eventBus.fire(MSXFuturesCouponRedeemedEvent(
    coinType: contractScope == MSXCouponContractScope.rwa
        ? MSXKlineMarketType.rwaFutures
        : MSXKlineMarketType.uType,
    session: session,
  ));
}

/// 请求兑换
void _requestWelfareCenterExchange(
    BuildContext context,
    String couponDistributeRecordId,
    Decimal? balanceLowerLimit,
    String? currencyName,
    Function onRefresh,
    MSXCouponContractScope? contractScope, {
    MSXCouponContractScope? successTradeScope,
  }) {
  final session = MSXUserInfoCase().sessionGeneration;
  MSXCouponCenterRepository()
      .welfareCouponExchange(couponDistributeRecordId)
      .then((value) {
    if (session != MSXUserInfoCase().sessionGeneration) return;
    _notifyFuturesCouponRedeemed(contractScope, session);
    if (!context.mounted) return;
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
        onRefresh,
        contractScope,
        successTradeScope);
  }, onError: (error) {
    if (!context.mounted || session != MSXUserInfoCase().sessionGeneration) {
      return;
    }
    showError(error, context, couponDistributeRecordId, balanceLowerLimit,
        currencyName, onRefresh, contractScope, successTradeScope);
  });
}

/// 请求兑换（成功后显示toast）
void _requestWelfareCenterExchangeWithtoastContent(
    BuildContext context, String couponDistributeRecordId, Function onRefresh) {
  final session = MSXUserInfoCase().sessionGeneration;
  MSXCouponCenterRepository()
      .welfareCouponExchange(couponDistributeRecordId)
      .then((value) {
    if (!context.mounted || session != MSXUserInfoCase().sessionGeneration) {
      return;
    }
    onRefresh();
    // 兑换成功，显示toast
    if (context.mounted) {
      XCMToast.success(context.l10n().redemption_successful);
    }
  }, onError: (error) {
    // 显示错误toast
    if (context.mounted && session == MSXUserInfoCase().sessionGeneration) {
      if (error is MSXJCBizError) {
        if (error.mc.isNotEmpty) {
          var errorMsg = MSXLocalizationUtils.getString(context, error.mc);
          XCMToast.error(errorMsg);
        } else {
          XCMToast.error(context.l10n().redemption_failed);
        }
      } else {
        XCMToast.error(context.l10n().redemption_failed);
      }
    }
  });
}

/// 体验金失效风险提示
Widget _trialFundInvalidWarning(BuildContext context) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    decoration: BoxDecoration(
      color: context.cvColors().bgOrange,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset(
          context.asset(ImagesIconAsset.assetSvgCircleFilledWarning,
              noDark: true),
          width: 16,
          height: 16,
          colorFilter:
              ColorFilter.mode(context.cvColors().warning, BlendMode.srcIn),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.l10n().redeem_trial_fund_invalid_warning,
            style: context.h3().copyWith(color: context.cvColors().textFirst),
          ),
        ),
      ],
    ),
  );
}

/// 抵扣金兑换说明内容
Widget _deductInstructionsBuilder(BuildContext context) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        context.l10n().deduct_instructions_content,
        style: context.h4().copyWith(color: context.cvColors().textFirst),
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
    Decimal? balanceLowerLimit,
    String? currencyName,
    Function onRefresh,
    [MSXCouponContractScope? contractScope,
    MSXCouponContractScope? successTradeScope]) {
  // 结果弹窗独立防止重复确认，避免刚点过「立即兑换」时拦截「前往交易」。
  var actionHandled = false;
  final session = MSXUserInfoCase().sessionGeneration;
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
    positiveOnPressed: () {
      if (actionHandled || !context.mounted) return;
      actionHandled = true;
      Navigator.of(context).pop();
      // 切换账号后只关闭旧结果，避免旧券触发新账号的划转或替换请求。
      if (session != MSXUserInfoCase().sessionGeneration) return;
      // 确认按钮执行流程
      if (result == redemptionSuccess) {
        goToFuturesTradeForCoupon(context, successTradeScope ?? contractScope);
      } else if (result == inconsistentDeductionRatioAndExistencePositions ||
          result == inconsistentDeductionRatioAndExistenceOrders) {
        // 处理现有持仓或委托时，前往卡券适用的市场。
        goToFuturesTradeForCoupon(context, contractScope);
      } else if (result == insufficientCapital) {
        // 自有资金不足时划转到卡券适用的合约账户。
        String path = MSXRouterManifest.transferMain(
            MSXTransferAccountTag.Spot.value,
            (contractScope == MSXCouponContractScope.rwa
                    ? MSXTransferAccountTag.RwaContract
                    : MSXTransferAccountTag.USDTFutures)
                .value,
            "usdt",
            "");
        context.push(path);
      } else {
        //移除旧体验金
        MSXCouponCenterRepository()
            .welfareCouponReplace(couponDistributeRecordId)
            .then((value) {
          if (value != true || session != MSXUserInfoCase().sessionGeneration) {
            return;
          }
          _notifyFuturesCouponRedeemed(contractScope, session);
          if (!context.mounted) return;
          onRefresh();
          showWelfareCouponExchangeResult(
              context,
              context.l10n().frozen_go_trade,
              couponDistributeRecordId,
              redemptionSuccess,
              "",
              balanceLowerLimit,
              currencyName,
              onRefresh,
              contractScope,
              successTradeScope);
        }, onError: (error) {
          if (!context.mounted ||
              session != MSXUserInfoCase().sessionGeneration) {
            return;
          }
          showError(error, context, couponDistributeRecordId, balanceLowerLimit,
              currencyName, onRefresh, contractScope, successTradeScope);
        });
      }
    },
  );
}

/// 接口错误提示
void showError(
    Object error,
    BuildContext context,
    String couponDistributeRecordId,
    Decimal? balanceLowerLimit,
    String? currencyName,
    Function onRefresh,
    [MSXCouponContractScope? contractScope,
    MSXCouponContractScope? successTradeScope]) {
  if (!context.mounted) return;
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
            onRefresh,
            contractScope);
        return;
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
            onRefresh,
            contractScope,
            successTradeScope);
        return;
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
            onRefresh,
            contractScope);
        return;
      default:
        break;
    }
    final messageKey = error.mc.trim().replaceAll(RegExp(r'[-/]'), '_');
    if (messageKey.isNotEmpty) {
      final message = MSXLocalizationUtils.getString(
        context,
        messageKey,
        args: error.ma.whereType<Object>().toList(),
      );
      if (message != messageKey && message.trim().isNotEmpty) {
        XCMToast.error(message);
        return;
      }
    }
  }
  XCMToast.error(context.l10n().redemption_failed);
}
