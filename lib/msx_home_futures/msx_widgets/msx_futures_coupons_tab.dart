import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_common/msx_throttle_debounce.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_decimal.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_routers.dart';
import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_service/msx_future_coupon_badge_service.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_rule_sheet.dart';
import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/msx_widgets/msx_state_view.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:get/get.dart';

class MSXFuturesCouponsTabSliver extends StatefulWidget {
  const MSXFuturesCouponsTabSliver({
    super.key,
    required this.coinType,
    this.refreshVersion = 0,
  });

  final MSXKlineMarketType coinType;
  final int refreshVersion;

  @override
  State<MSXFuturesCouponsTabSliver> createState() =>
      MSX_FuturesCouponsTabSliverState();
}

class MSX_FuturesCouponsTabSliverState extends State<MSXFuturesCouponsTabSliver>
    with AutomaticKeepAliveClientMixin {
  static const String _ruleDialogThrottleKey = 'futuresCouponsRulePositive';

  final MSXCouponCenterRepository _repository = MSXCouponCenterRepository();
  final _redeemLoading = MSXCouponRedeemLoading();
  bool _hasError = false;
  List<MSXCouponCenterCouponModel> _coupons = [];
  bool _isRuleDialogOpening = false;
  int _loadRequest = 0;
  int? _couponSession;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;
  StreamSubscription<MSXFuturesCouponsRefreshEvent>? _refreshSubscription;
  Timer? _refreshTimer;

  bool get _isRwa => widget.coinType == MSXKlineMarketType.rwaFutures;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (MSXUserInfoManager().isLogin()) {
      _loadData();
    } else {
      setState(() {
        _coupons = [];
        _hasError = false;
      });
    }
    // 监听登录状态变化，登录后刷新数据
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin && mounted) {
        _refreshTimer?.cancel();
        _loadData();
      } else if (!event.isLogin && mounted) {
        _loadRequest++;
        _refreshTimer?.cancel();
        _redeemLoading.dismiss();
        setState(() {
          _coupons = [];
          _couponSession = null;
          _hasError = false;
        });
      }
    });
    _refreshSubscription =
        eventBus.on<MSXFuturesCouponsRefreshEvent>().listen((event) {
      final session = MSXUserInfoCase().sessionGeneration;
      if (!mounted || !event.appliesTo(widget.coinType, session)) return;
      if (event is MSXFuturesCouponRedeemedEvent) {
        // 兑换前发出的请求可能仍带有已兑换的券，立即使其响应失效。
        _loadRequest++;
      }
      // 保留后端同步时间，合并短时间内的多次刷新通知。
      _refreshTimer?.cancel();
      _refreshTimer = Timer(const Duration(milliseconds: 500), () {
        if (session == MSXUserInfoCase().sessionGeneration) {
          _refreshAllData(refreshBadge: true);
        }
      });
    });
  }

  @override
  void didUpdateWidget(covariant MSXFuturesCouponsTabSliver oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 重新显示或再次点击时刷新；兑换等事件已经安排刷新时直接复用。
    if (oldWidget.refreshVersion != widget.refreshVersion &&
        _refreshTimer?.isActive != true) {
      _refreshAllData();
    }
  }

  @override
  void dispose() {
    _redeemLoading.dismiss();
    _loginSubscription?.cancel();
    _refreshSubscription?.cancel();
    _refreshTimer?.cancel();
    MSXEventFilter.remove(_ruleDialogThrottleKey);
    super.dispose();
  }

  Future<void> _loadData({bool refreshBadge = false}) async {
    if (!mounted) return;
    final request = ++_loadRequest;
    final session = MSXUserInfoCase().sessionGeneration;
    bool isCurrent() => mounted &&
        request == _loadRequest &&
        session == MSXUserInfoCase().sessionGeneration;
    // 未登录时不加载数据，显示空数据
    if (!MSXUserInfoManager().isLogin()) {
      setState(() {
        _coupons = [];
        _hasError = false;
      });
      return;
    }

    setState(() {
      // 登录或切换账号时先移除旧券，避免新账户查询过程中还能操作旧列表。
      if (_couponSession != session) {
        _coupons = [];
        _couponSession = null;
      }
      _hasError = false;
    });
    try {
      final coupons = await _repository.welfareActiveFuturesTrialCoupons(
        isCurrent: isCurrent,
      );
      logger.d('更新合约卡券列表');
      if (!isCurrent()) return;

      setState(() {
        _coupons = coupons;
        _couponSession = session;
        _hasError = false;
      });
      eventBus.fire(
        MSXFuturesCouponCountEvent(widget.coinType, _coupons.length, session),
      );
      // 角标还有赠金等独立数据，显式刷新和兑换才额外更新它。
      if (refreshBadge && !_isRwa &&
          Get.isRegistered<MSXFutureCouponBadgeService>()) {
        MSXFutureCouponBadgeService.instance.refresh();
      }
    } catch (e) {
      if (!isCurrent()) return;
      setState(() {
        _hasError = true;
      });
    }
  }

  void _refreshAllData({bool refreshBadge = false}) {
    if (!MSXUserInfoManager().isLogin()) {
      return;
    }
    _loadData(refreshBadge: refreshBadge);
  }

  bool _canUseCoupon(BuildContext source, int session) =>
      mounted &&
      source.mounted &&
      _couponSession == session &&
      MSXUserInfoCase().sessionGeneration == session;

  /// 开户后检查余额门槛。查询失败时保留现有的服务端资格校验。
  Future<bool> _checkRedemptionBalance(
    BuildContext sourceContext, {
    required MSXCouponCenterCouponModel coupon,
    required MSXKlineMarketType market,
    required bool Function() canShow,
  }) async {
    final lowerLimit = coupon.balanceLowerLimit;
    if (lowerLimit == null || lowerLimit <= Decimal.zero) return true;
    final Decimal walletBalance;
    try {
      final repository = MSXFuturesRepository(type: market);
      final currency = coupon.currency?.toLowerCase() ?? 'usdt';
      final balance = await repository.coinBanlance(coin: currency);
      walletBalance = parseCouponDecimal(balance.walletBalance) ?? Decimal.zero;
    } catch (error) {
      logger.w('查询卡券兑换余额失败: ${error.runtimeType}');
      return true;
    }

    if (!sourceContext.mounted || !canShow()) return false;
    if (walletBalance >= lowerLimit) return true;
    _redeemLoading.dismiss();
    final l10n = sourceContext.l10n();
    showBasicDialog(
      context: sourceContext,
      title: l10n.hint,
      content: l10n.redemption_failed_balance.format([
        lowerLimit.toString(),
        coupon.currency?.toUpperCase() ?? '',
      ]),
      positiveText: l10n.i_know,
    );
    return false;
  }

  Future<bool> _ensureCouponAccount(
    BuildContext source, {
    required MSXKlineMarketType market,
    VoidCallback? onBeforeOpenDialog,
  }) =>
      market == MSXKlineMarketType.rwaFutures
          ? ensureRwaFuturesAccount(source, onBeforeOpenDialog: onBeforeOpenDialog)
          : checkIsOpenFutures(
              context: source,
              onBeforeOpenDialog: onBeforeOpenDialog,
            );

  Future<void> _redeemCoupon(
    BuildContext source,
    MSXCouponCenterCouponModel coupon,
    int session,
    MSXKlineMarketType market,
  ) async {
    // 校验期间列表可因回前台或账号变化刷新，刷新会生成新的券对象，
    // 因此按券记录 ID 判断卡片是否仍在列表中；缺少记录 ID 时只认同一个对象，
    // 避免把多张无 ID 的券当成同一张。
    final recordId = coupon.couponDistributeRecordId;
    bool isListed() => recordId == null
        ? _coupons.contains(coupon)
        : _coupons.any((item) => item.couponDistributeRecordId == recordId);
    bool canShow() => _canUseCoupon(source, session) &&
        isListed() &&
        ModalRoute.isCurrentOf(source) != false;

    if (!canShow()) return;
    await _redeemLoading.run(() async {
      final isOpen = await _ensureCouponAccount(
        source,
        market: market,
        onBeforeOpenDialog: _redeemLoading.dismiss,
      );
      if (!isOpen || !source.mounted || !canShow()) return;
      // RWA 开户表单关闭后继续等待余额和实名校验。
      _redeemLoading.show();
      final hasEnoughBalance = await _checkRedemptionBalance(
        source,
        coupon: coupon,
        market: market,
        canShow: canShow,
      );
      if (!hasEnoughBalance || !mounted || !canShow()) return;
      await showRedemptionInstructionsDialog(
        context: context,
        couponDistributeRecordId: coupon.couponDistributeRecordId.toString(),
        balanceLowerLimit: coupon.balanceLowerLimit,
        currencyName: coupon.currency,
        contractScope: coupon.contractScope,
        onRefresh: () => eventBus.fire(
          MSXFuturesCouponRedeemedEvent(coinType: market, session: session),
        ),
        showToastOnSuccess: true,
        canShow: canShow,
        onBeforeDialog: _redeemLoading.dismiss,
      );
    });
  }

  Future<void> _onCouponUseTap(
    BuildContext cardContext,
    MSXCouponCenterCouponModel coupon, {
    required int session,
    MSXCouponCenterCouponTaskModel? task,
  }) async {
    if (!_canUseCoupon(cardContext, session)) return;
    // 两个页面可以兑换同一张券，按券适用市场选择开户、余额和任务入口。
    final scope = coupon.contractScope;
    if (scope == null) return;
    final market = scope == MSXCouponContractScope.rwa
        ? MSXKlineMarketType.rwaFutures
        : MSXKlineMarketType.uType;
    if (coupon.userCouponStatus == MSXCouponCenterCouponStatus.active) {
      await _redeemCoupon(cardContext, coupon, session, market);
      return;
    }
    if (coupon.userCouponStatus != MSXCouponCenterCouponStatus.init) return;
    final isOpen = await _ensureCouponAccount(cardContext, market: market);
    if (!isOpen || !cardContext.mounted || !_canUseCoupon(cardContext, session)) {
      return;
    }
    if (task != null) {
      _handleActivateAction(task, market);
      return;
    }
    final recordId = coupon.couponDistributeRecordId;
    if (recordId == null) return;
    try {
      final activationTask = await _repository.welfareCouponTask(recordId);
      if (activationTask != null &&
          cardContext.mounted &&
          _canUseCoupon(cardContext, session)) {
        _handleActivateAction(activationTask, market);
      }
    } catch (error) {
      logger.w('加载卡券激活任务失败: ${error.runtimeType}');
    }
  }

  Future<void> _onCouponRuleTap(
      BuildContext context, MSXCouponCenterCouponModel coupon) async {
    final session = MSXUserInfoCase().sessionGeneration;
    if (_isRuleDialogOpening || !_canUseCoupon(context, session)) return;
    _isRuleDialogOpening = true;
    final recordId = coupon.couponDistributeRecordId;
    if (recordId == null) {
      XCMToast.warning(context.l10n().network_error_and_retry);
      _isRuleDialogOpening = false;
      return;
    }
    try {
      final task = await _repository.welfareCouponTask(recordId);
      // 请求期间卡片可能被移除，状态仍挂载也要检查点击来源。
      if (!context.mounted || !_canUseCoupon(context, session)) return;
      if (task == null) {
        XCMToast.warning(context.l10n().network_error_and_retry);
        return;
      }
      await _showCouponRuleDialog(context, coupon, task, session);
    } catch (_) {
      if (!context.mounted || !_canUseCoupon(context, session)) return;
      XCMToast.warning(context.l10n().network_error_and_retry);
    } finally {
      _isRuleDialogOpening = false;
    }
  }

  Future<void> _showCouponRuleDialog(
    BuildContext source,
    MSXCouponCenterCouponModel coupon,
    MSXCouponCenterCouponTaskModel task,
    int session,
  ) async {
    if (!mounted) {
      return;
    }
    final positiveText = _couponRulePositiveText(coupon);
    await showCouponRuleSheet(
      context,
      coupon: coupon,
      task: task,
      confirmTitle: positiveText,
      onConfirm: MSXEventFilter.throttle(_ruleDialogThrottleKey, () async {
        if (!mounted) return;
        Navigator.of(context).pop();
        await _onCouponUseTap(source, coupon, session: session, task: task);
      }),
    );
  }

  String _couponRulePositiveText(MSXCouponCenterCouponModel coupon) {
    switch (coupon.userCouponStatus) {
      case MSXCouponCenterCouponStatus.init:
        return context.l10n().coupon_center_to_active;
      case MSXCouponCenterCouponStatus.active:
        return context.l10n().go_redeem;
      default:
        return context.l10n().confirm;
    }
  }

  void _handleActivateAction(
      MSXCouponCenterCouponTaskModel task, MSXKlineMarketType market) {
    final conditions = task.taskItemTypeConditions;
    if (conditions == null) {
      return;
    }
    final List<MSXCouponCenterTaskItemType> normalTasks = [];
    bool hasKycTask = false;
    for (final condition in conditions) {
      if (condition?.isFinished == false) {
        final type = condition?.taskItemType;
        switch (type) {
          case MSXCouponCenterTaskItemType.depositTotalNetAssets:
          case MSXCouponCenterTaskItemType.futuresFirstTradeVolume:
          case MSXCouponCenterTaskItemType.futuresNDayTradeVolume:
          case MSXCouponCenterTaskItemType.futuresFirstTransferInAssets:
          case MSXCouponCenterTaskItemType.futuresTransferInTotalAssets:
            if (type != null) {
              normalTasks.add(type);
            }
            break;
          case MSXCouponCenterTaskItemType.kycPrimaryCertification:
          case MSXCouponCenterTaskItemType.kycAdvancedCertification:
          case MSXCouponCenterTaskItemType.kycEnterpriseCertification:
            hasKycTask = true;
            break;
          default:
            break;
        }
      }
    }

    final nextTask = normalTasks.firstOrNull;
    final isRwa = market == MSXKlineMarketType.rwaFutures;
    if (nextTask != null) {
      switch (nextTask) {
        case MSXCouponCenterTaskItemType.depositTotalNetAssets:
          pushToDeposit();
          break;
        case MSXCouponCenterTaskItemType.futuresFirstTradeVolume:
        case MSXCouponCenterTaskItemType.futuresNDayTradeVolume:
          if (isRwa) {
            pushToRwaFuturesTrade();
          } else {
            pushToFuturesUsdMTrade(symbol: 'btc_usdt');
          }
          break;
        case MSXCouponCenterTaskItemType.futuresFirstTransferInAssets:
        case MSXCouponCenterTaskItemType.futuresTransferInTotalAssets:
          pushToTransfer(
            from: MSXTransferAccountTag.Spot.value,
            to: (isRwa
                    ? MSXTransferAccountTag.RwaContract
                    : MSXTransferAccountTag.USDTFutures)
                .value,
            currency: 'usdt',
          );
          break;
        default:
          break;
      }
    } else if (hasKycTask && mounted) {
      pushToVerification(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _buildSliver(context);
  }

  Widget _buildSliver(BuildContext context) {
    // 未登录展示空数据；加载失败展示统一的网络失败态并提供刷新入口。
    if (!MSXUserInfoManager().isLogin()) {
      return SliverToBoxAdapter(
        child: MSXStateView.empty(context),
      );
    }
    if (_hasError) {
      return SliverToBoxAdapter(
        child: MSXStateView.error(
          context,
          onRetry: _refreshAllData,
        ),
      );
    }

    final hasCoupons = _coupons.isNotEmpty;
    // 标题行与卡券中心入口，底部保留 12px 与列表项间距。
    final List<Widget> children = [
      const MSX_FuturesCouponsHeader(),
    ];

    if (hasCoupons) {
      // 记录 ID 在列表内唯一时才作为卡片 key；缺失或重复时退回对象标识，保证 key 不冲突。
      final idCounts = <String, int>{};
      for (final coupon in _coupons) {
        final id = coupon.couponDistributeRecordId;
        if (id != null) idCounts[id] = (idCounts[id] ?? 0) + 1;
      }
      for (final coupon in _coupons) {
        // 规则和使用请求持有这张卡片的上下文，卡片被移除时上下文会卸载。
        // 刷新会生成新的券对象，因此按记录 ID 复用卡片，并配合下方的
        // findChildIndexCallback 在卡片位置变化时仍复用原卡片，避免校验中途被误判为已移除。
        final recordId = coupon.couponDistributeRecordId;
        final Key cardKey = recordId != null && idCounts[recordId] == 1
            ? ValueKey<String>(recordId)
            : ObjectKey(coupon);
        children.add(
          Builder(
            key: cardKey,
            builder: (cardContext) => MSXCouponCenterCouponWidget(
              model: coupon,
              title: cardContext.l10n().coupon_center_type_contract_trial,
              useActionLabel: cardContext.l10n().go_redeem,
              taskAction: () => _onCouponRuleTap(cardContext, coupon),
              useAction: () => _onCouponUseTap(
                cardContext,
                coupon,
                session: MSXUserInfoCase().sessionGeneration,
              ),
            ),
          ),
        );
      }
    } else {
      // 空列表保留概览和标题，列表区使用统一的空数据视图。
      children.add(
        MSXStateView.empty(
          context,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        ),
      );
    }

    // 空列表只展示“暂无数据”；只有存在卡券时才显示列表结束提示，
    // 避免同一页面同时出现“暂无数据”和“没有更多了”。
    if (hasCoupons) {
      children.add(const SizedBox(height: 12));
      children.add(
        Center(
          child: Text(
            context.l10n().futures_coupons_no_more_data,
            style: context.cvColors().textDisable.s12W400,
          ),
        ),
      );
    }


    return SliverPadding(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => children[index],
          childCount: children.length,
          // 卡片前面增删券时按 key 找到新位置，保留原卡片的上下文。
          findChildIndexCallback: (key) {
            final index = children.indexWhere((child) => child.key == key);
            return index < 0 ? null : index;
          },
        ),
      ),
    );
  }
}

enum MSX_SummaryCardType { trial, voucher }

class MSX_SummaryRow extends StatelessWidget {
  const MSX_SummaryRow({super.key, 
    required this.trialAmount,
    required this.voucherAmount,
  });

  final String trialAmount;
  final String voucherAmount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: MSX_SummaryCard(
            title: context.l10n().futures_contract_bill,
            amount: trialAmount,
            type: MSX_SummaryCardType.trial,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MSX_SummaryCard(
            title: context.l10n().flutter_wallet_deductions,
            amount: voucherAmount,
            type: MSX_SummaryCardType.voucher,
          ),
        ),
      ],
    );
  }
}

class MSX_SummaryCard extends StatelessWidget {
  const MSX_SummaryCard({super.key, 
    required this.title,
    required this.amount,
    required this.type,
  });

  final String title;
  final String amount;
  final MSX_SummaryCardType type;

  @override
  Widget build(BuildContext context) {
    final gradientColors = _buildGradientColors(context);

    final iconAsset = type == MSX_SummaryCardType.trial
        ? MsximageAsset.assetSvgMsxFuturesBounsIcon
        : MsximageAsset.assetSvgMsxFuturesCouponsIcon;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.cvColors().borderSubtle, width: 0.5),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.cvColors().textFirst.s12W500,
                ),
                const SizedBox(height: 6),
                Text(
                  '$amount USDT',
                  style: context.cvColors().textFirst.s16W600,
                ),
              ],
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: SvgPicture.asset(
              context.asset(iconAsset),
            ),
          ),
        ],
      ),
    );
  }

  List<Color> _buildGradientColors(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (type == MSX_SummaryCardType.trial) {
      return isDark
          ? [const Color(0xFF151517), const Color(0xFF292316)]
          : [const Color(0xFFFFFEFD), const Color(0xFFFFF8E8)];
    } else {
      return isDark
          ? [const Color(0xFF151517), const Color(0xFF1F2632)]
          : [const Color(0xFFFEFEFF), const Color(0xFFEFF5FF)];
    }
  }
}

class MSX_FuturesCouponsHeader extends StatelessWidget {
  const MSX_FuturesCouponsHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            context.l10n().futures_coupons_list_title,
            style: context.cvColors().textFirst.s14W500,
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => MSXCouponCenterRouters.open(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n().futures_my_coupons,
                  style: context.cvColors().textFirst.s14W500,
                ),
                const SizedBox(width: 4),
                SvgPicture.asset(
                  ImagesIconAsset.assetSvgChevronRight,
                  width: 14,
                  height: 14,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcIn,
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

class MSX_BottomActions extends StatelessWidget {
  const MSX_BottomActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MSX_BottomButton(
          label: context.l10n().futures_coupons_view_more_data,
          onTap: () => MSXCouponCenterRouters.open(context),
        ),
      ],
    );
  }
}

class MSX_BottomButton extends StatelessWidget {
  const MSX_BottomButton({super.key, 
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(30),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: context.cvColors().textFirst.s14W500,
        ),
      ),
    );
  }
}
