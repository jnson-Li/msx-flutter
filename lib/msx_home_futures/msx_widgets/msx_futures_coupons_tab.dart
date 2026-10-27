import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_common/msx_throttle_debounce.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_futures/msx_coupons/msx_futures_coupon_order_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_welfare_center/msx_dialog/msx_welfare_center_dialog.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_welfare_center_coupon_model.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';
import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_DashLine.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// 格式化交易对数组：将 BTC_USDT 格式化为 BTCUSDT
String _formatSymbols(List<String> symbols) {
  if (symbols.isEmpty) return '';
  // 去掉下划线并转为大写，然后用逗号连接
  return symbols
      .map((s) => s.trim().replaceAll('_', '').toUpperCase())
      .where((s) => s.isNotEmpty)
      .join(', ');
}

class MSXFuturesCouponsTabSliver extends StatefulWidget {
  const MSXFuturesCouponsTabSliver({
    super.key,
    required this.coinType,
    required this.symbol,
  });

  final MSXKlineMarketType coinType;
  final String symbol;

  @override
  State<MSXFuturesCouponsTabSliver> createState() =>
      MSX_FuturesCouponsTabSliverState();
}

class MSX_FuturesCouponsTabSliverState extends State<MSXFuturesCouponsTabSliver>
    with AutomaticKeepAliveClientMixin {
  static const String _ruleDialogThrottleKey = 'futuresCouponsRulePositive';

  final MSXWelfareCenterRepository _repository = MSXWelfareCenterRepository();
  final MSXRequest _request = MSXRequest();
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd HH:mm:ss');
  bool _isLoading = true;
  bool _hasError = false;
  List<MSXWelfareCenterCouponModel> _coupons = [];
  String _trialFundBalance = '--';
  String _voucherBalance = '--';
  bool _isRuleDialogOpening = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (MSXUserInfoManager().isLogin()) {
      _loadData();
      _loadBalanceSummary();
    } else {
      setState(() {
        _coupons = [];
        _isLoading = false;
        _hasError = false;
        _trialFundBalance = '--';
        _voucherBalance = '--';
      });
    }
    // 监听登录状态变化，登录后刷新数据
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin && mounted) {
        _loadData();
        _loadBalanceSummary();
      } else if (!event.isLogin && mounted) {
        setState(() {
          _coupons = [];
          _isLoading = false;
          _hasError = false;
          _trialFundBalance = '--';
          _voucherBalance = '--';
        });
      }
    });
    eventBus.on<MSXFuturesCouponsRefreshEvent>().listen((event) {
      if (mounted && event.coinType == widget.coinType) {
        // 避免服务器数据尚未同步，延迟500ms刷新数据
        Future.delayed(const Duration(milliseconds: 500)).then((value) {
          _refreshAllData();
        });
      }
    });
  }

  @override
  void dispose() {
    MSXEventFilter.remove(_ruleDialogThrottleKey);
    super.dispose();
  }

  Future<void> _loadData() async {
    // 未登录时不加载数据，显示空数据
    if (!MSXUserInfoManager().isLogin()) {
      setState(() {
        _coupons = [];
        _isLoading = false;
        _hasError = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final result = await _repository.welfareUserCoupon(
        status: MSXWelfareCenterCouponStatus.active,
        limit: 100,
      );
      print("更新卡券列表");
      if (!mounted) {
        return;
      }

      /// 需要过滤数据
      List<MSXWelfareCenterCouponModel> showModel = [];
      if (result != null && result.items != null) {
        for (var item in result.items!) {
          if (item != null) {
            if (item.couponType == MSXWelfareCenterCouponType.futureExperience) {
              if (item.symbols != null &&
                  item.symbols!.contains(widget.symbol)) {
                showModel.add(item);
              }
            } else {
              showModel.add(item);
            }
          }
        }
        _coupons = showModel ?? [];
      } else {
        _coupons = [];
      }
      _isLoading = false;
      _hasError = false;
      setState(() {});
      if (Get.isRegistered<MSXFutureCouponBadgeService>()) {
        MSXFutureCouponBadgeService.instance.refresh();
      }
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  void _refreshAllData() {
    if (!MSXUserInfoManager().isLogin()) {
      return;
    }
    _loadData();
    _loadBalanceSummary();
  }

  void _showRedemptionDialogAndExchange({
    required MSXWelfareCenterCouponModel coupon,
  }) {
    showRedemptionInstructionsDialog(
      context: context,
      couponDistributeRecordId: coupon.couponDistributeRecordId.toString(),
      balanceLowerLimit: coupon.balanceLowerLimit,
      currencyName: coupon.currency,
      onRefresh: _refreshAllData,
      showToastOnSuccess: true,
      isDeduct: coupon.couponType == MSXWelfareCenterCouponType.deduction
    );
  }

  /// 检查兑换条件
  Future<void> _checkRedemptionConditions({
    required MSXWelfareCenterCouponModel coupon,
    required VoidCallback onSuccess,
  }) async {
    // 1. 检查是否开通合约
    final isOpen = await checkIsOpenFutures();
    if (!isOpen) return;

    // 2. 检查账户余额是否满足要求
    if (coupon.balanceLowerLimit != null && coupon.balanceLowerLimit! > 0) {
      try {
        final repository = MSXFuturesRepository(type: widget.coinType);
        final currency = coupon.currency?.toLowerCase() ?? 'usdt';
        final balance = await repository.coinBanlance(coin: currency);
        final walletBalance =
            double.tryParse(balance.walletBalance ?? '0') ?? 0;

        if (walletBalance < coupon.balanceLowerLimit!) {
          // 余额不足，显示提示
          if (!mounted) return;
          showBasicDialog(
            context: context,
            title: context.l10n().hint,
            content: context.l10n().redemption_failed_balance.format([
              coupon.balanceLowerLimit.toString(),
              coupon.currency?.toUpperCase() ?? '',
            ]),
            positiveText: context.l10n().i_know,
          );
          return;
        }
      } catch (e) {
        // 获取余额失败，继续执行（后端会再次检查）
      }
    }

    // 3. 检查是否有持仓或订单（可选，后端也会检查）
    // 这里不阻止兑换，让后端返回具体错误信息

    // 条件满足，执行成功回调
    onSuccess();
  }

  Future<void> _loadBalanceSummary() async {
    // 未登录时不请求接口
    if (!MSXUserInfoManager().isLogin()) {
      setState(() {
        _trialFundBalance = '--';
        _voucherBalance = '--';
      });
      return;
    }

    try {
      final repository = MSXFuturesRepository(type: widget.coinType);
      final balance = await repository.coinBanlance(coin: 'usdt');
      final trial = double.tryParse(balance.bonus) ?? 0;
      final voucher = await _fetchVoucherBalance();
      if (!mounted) return;
      setState(() {
        _trialFundBalance = _formatBalanceAmount(trial);
        _voucherBalance = _formatBalanceAmount(voucher);
      });
    } catch (_) {}
  }

  String _formatBalanceAmount(double value) {
    if (value == 0) {
      return '0.00';
    }
    return value.toStringAsFixed(2);
  }

  Future<double> _fetchVoucherBalance() async {
    try {
      final pathSegment =
          widget.coinType == MSXKlineMarketType.uType ? 'future-u' : 'future-b';
      final response = await _request.get(
        path: '/ex/$pathSegment/user/welfare/coupon',
        queryParameters: {'coin': 'usdt'},
      );
      return _parseVoucherResponse(response);
    } catch (_) {
      return 0;
    }
  }

  double _parseVoucherResponse(dynamic response) {
    if (response == null) {
      return 0;
    }
    if (response is num) {
      return response.toDouble();
    }
    if (response is String) {
      return double.tryParse(response) ?? 0;
    }
    if (response is Map) {
      final candidates = [
        response['amount'],
        response['couponAmount'],
        response['coupon'],
        response['value'],
        response['data'],
      ];
      for (final item in candidates) {
        if (item == null) continue;
        if (item is num) {
          return item.toDouble();
        }
        if (item is String) {
          final parsed = double.tryParse(item);
          if (parsed != null) {
            return parsed;
          }
        }
      }
    }
    return 0;
  }

  Future<void> _onCouponRuleTap(
      BuildContext context, MSXWelfareCenterCouponModel coupon) async {
    if (_isRuleDialogOpening) return;
    _isRuleDialogOpening = true;
    final recordId = coupon.couponDistributeRecordId;
    if (recordId == null) {
      XCMToast.warning(context.l10n().network_error_and_retry);
      _isRuleDialogOpening = false;
      return;
    }
    try {
      final task = await _repository.welfareCouponTask(recordId);
      if (!mounted) {
        _isRuleDialogOpening = false;
        return;
      }
      if (task == null) {
        XCMToast.warning(context.l10n().network_error_and_retry);
        _isRuleDialogOpening = false;
        return;
      }
      await _showCouponRuleDialog(coupon, task);
    } catch (_) {
      if (!mounted) {
        _isRuleDialogOpening = false;
        return;
      }
      XCMToast.warning(context.l10n().network_error_and_retry);
    } finally {
      _isRuleDialogOpening = false;
    }
  }

  Future<void> _showCouponRuleDialog(
    MSXWelfareCenterCouponModel coupon,
    MSXWelfareCenterCouponTaskModel task,
  ) async {
    if (!mounted) {
      return;
    }
    final positiveText = _couponRulePositiveText(coupon);
    await showCustomBottomSheet(
      context,
      title: context.l10n().welfare_center_coupon_rule,
      customWidgets: [
        const SizedBox(height: 24),
        MSX_CouponRuleContent(coupon: coupon, task: task),
        const SizedBox(height: 20),
      ],
      isShowCancel: false,
      isShowConfirm: true,
      confirmTitle: positiveText,
      onConfirm: MSXEventFilter.throttle(_ruleDialogThrottleKey, () async {
        Navigator.of(context).pop();
        final isOpen = await checkIsOpenFutures();
        if (!isOpen) {
          return;
        }
        if (!mounted) return;
        final currentContext = context;
        if (!currentContext.mounted) return;
        switch (coupon.userCouponStatus) {
          case MSXWelfareCenterCouponStatus.init:
            _handleActivateAction(task);
            break;
          case MSXWelfareCenterCouponStatus.active:

            /// 判断是否是赠金卡券：couponType 为 futureExperience
            if (coupon.couponType ==
                MSXWelfareCenterCouponType.futureExperience) {
              // 延迟一下，确保前一个弹窗完全关闭
              Future.delayed(const Duration(milliseconds: 100), () {
                if (!mounted) return;
                final ctx = context;
                if (!ctx.mounted) return;
                final futuresCouponModel = _convertToFuturesCouponModel(coupon);
                showCouponOrderConfirmDialog(
                  ctx,
                  coinType: widget.coinType,
                  couponM: futuresCouponModel,
                );
              });
            } else if (coupon.couponType ==
                    MSXWelfareCenterCouponType.futureBonus ||
                coupon.couponType == MSXWelfareCenterCouponType.deduction) {
              // 体验金或抵扣金，先检查兑换条件
              _checkRedemptionConditions(
                coupon: coupon,
                onSuccess: () {
                  _showRedemptionDialogAndExchange(
                    coupon: coupon,
                  );
                },
              );
            } else {
              pushToWelfareCenterUse(
                market: coupon.symbol,
                id: coupon.couponDistributeRecordId,
                type: coupon.couponType?.value,
              );
            }
            break;
          default:
            break;
        }
      }),
    );
  }

  String _couponRulePositiveText(MSXWelfareCenterCouponModel coupon) {
    switch (coupon.userCouponStatus) {
      case MSXWelfareCenterCouponStatus.init:
        return context.l10n().welfare_center_to_active;
      case MSXWelfareCenterCouponStatus.active:
        return coupon.couponType == MSXWelfareCenterCouponType.futureBonus
            ? context.l10n().go_redeem
            : context.l10n().welfare_center_to_use;
      default:
        return context.l10n().confirm;
    }
  }

  /// 将 MSXWelfareCenterCouponModel 转换为 MSXFuturesCouponModel
  MSXFuturesCouponModel _convertToFuturesCouponModel(
      MSXWelfareCenterCouponModel coupon) {
    return MSXFuturesCouponModel(
      welfareId: int.tryParse(coupon.couponDistributeRecordId ?? '0') ?? 0,
      symbol: coupon.symbol ?? '',
      coin: coupon.currency?.toLowerCase() ?? '',
      type: 'FUTURE_EXPERIENCE',
      startTime: 0,
      endTime: coupon.couponExpireTime ?? 0,
      leverage: coupon.lever ?? 1,
      amount: coupon.distributeAmount?.toString() ?? '0',
      positionType: 'ISOLATED',
      contractType: 'PERPETUAL',
    );
  }

  void _handleCouponUseAction(
      MSXWelfareCenterCouponModel coupon, MSXWelfareCenterCouponTaskModel task) {
    final conditions = task.taskItemTypeConditions;
    if (conditions == null) {
      return;
    }
    final List<MSXWelfareCenterTaskItemType> normalTasks = [];
    bool hasKycTask = false;
    for (final condition in conditions) {
      if (condition?.isFinished == false) {
        final type = condition?.taskItemType;
        switch (type) {
          case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
          case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
          case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
          case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
          case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
            if (type != null) {
              normalTasks.add(type);
            }
            break;
          case MSXWelfareCenterTaskItemType.kycPrimaryCertification:
          case MSXWelfareCenterTaskItemType.kycAdvancedCertification:
          case MSXWelfareCenterTaskItemType.kycEnterpriseCertification:
            hasKycTask = true;
            break;
          default:
            break;
        }
      }
    }

    final nextTask = normalTasks.firstOrNull;
    if (nextTask != null) {
      switch (nextTask) {
        case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
          pushToDeposit();
          break;
        case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
        case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
          pushToFuturesUsdMTrade(symbol: 'btc_usdt');
          break;
        case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
        case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
          pushToTransfer(from: 'SPOT', to: 'FUTURES_U', currency: 'usdt');
          break;
        default:
          break;
      }
    } else if (hasKycTask && mounted) {
      pushToVerification(context);
    }
  }

  void _handleActivateAction(MSXWelfareCenterCouponTaskModel task) {
    final conditions = task.taskItemTypeConditions;
    if (conditions == null) {
      return;
    }
    final List<MSXWelfareCenterTaskItemType> normalTasks = [];
    bool hasKycTask = false;
    for (final condition in conditions) {
      if (condition?.isFinished == false) {
        final type = condition?.taskItemType;
        switch (type) {
          case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
          case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
          case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
          case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
          case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
            if (type != null) {
              normalTasks.add(type);
            }
            break;
          case MSXWelfareCenterTaskItemType.kycPrimaryCertification:
          case MSXWelfareCenterTaskItemType.kycAdvancedCertification:
          case MSXWelfareCenterTaskItemType.kycEnterpriseCertification:
            hasKycTask = true;
            break;
          default:
            break;
        }
      }
    }

    final nextTask = normalTasks.firstOrNull;
    if (nextTask != null) {
      switch (nextTask) {
        case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
          pushToDeposit();
          break;
        case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
        case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
          pushToFuturesUsdMTrade(symbol: 'btc_usdt');
          break;
        case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
        case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
          pushToTransfer(from: 'SPOT', to: 'FUTURES_U', currency: 'usdt');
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
    if (!MSXUserInfoManager().isLogin() || _hasError) {
      return SliverPadding(
        padding:
            const EdgeInsets.only(top: 40, bottom: 40, left: 32, right: 32),
        sliver: SliverToBoxAdapter(
          child: MSXEmptyDataWidget(
            top: 0,
            prompt: context.l10n().no_data,
            icon: context.asset(MsximageAsset.assetSvgMsxIconsNoAssetsIcon),
          ),
        ),
      );
    }

    final hasCoupons = _coupons.isNotEmpty;
    final List<Widget> children = [
      MSX_SummaryRow(
        trialAmount: _trialFundBalance,
        voucherAmount: _voucherBalance,
      ),
      const SizedBox(height: 24),
      Text(
        context.l10n().futures_coupons_list_title,
        style: context.cvColors().textFirst.s16W600,
      ),
      const SizedBox(height: 12),
    ];

    if (hasCoupons) {
      for (var i = 0; i < _coupons.length; i++) {
        children.add(
          Padding(
            padding: EdgeInsets.only(bottom: i == _coupons.length - 1 ? 0 : 12),
            child: MSX_CouponCard(
              coupon: _coupons[i],
              dateFormat: _dateFormat,
              coinType: widget.coinType,
              onRuleTap: (context, coupon) => _onCouponRuleTap(context, coupon),
              onUseAction: _refreshAllData,
              onActivateAction: (coupon, task) =>
                  _handleCouponUseAction(coupon, task),
            ),
          ),
        );
      }
    } else {
      children.add(
        Center(
          child: Text(
            context.l10n().no_data,
            style: context.cvColors().textSecond.s14W400,
          ),
        ),
      );
    }

    // 空列表只展示“暂无数据”；只有存在卡券时才显示列表结束提示，
    // 避免同一页面同时出现“暂无数据”和“没有更多了”。
    if (hasCoupons) {
      children.add(const SizedBox(height: 24));
      children.add(
        Center(
          child: Text(
            context.l10n().futures_coupons_no_more_data,
            style: context.cvColors().textDisable.s12W400,
          ),
        ),
      );
    }
    // 空状态文案与卡券中心按钮保持 24px；有数据时保留结束提示的紧凑间距。
    children.add(SizedBox(height: hasCoupons ? 12 : 24));
    children.add(const MSX_BottomActions());

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => children[index],
          childCount: children.length,
        ),
      ),
    );
  }

  String _formatAmount(double value) {
    final text = value.toStringAsFixed(4);
    final trimmed = text.contains('.')
        ? text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '')
        : text;
    return trimmed.isEmpty ? '0' : trimmed;
  }
}

class MSX_CouponCard extends StatelessWidget {
  const MSX_CouponCard({super.key, 
    required this.coupon,
    required this.dateFormat,
    required this.coinType,
    required this.onRuleTap,
    required this.onUseAction,
    required this.onActivateAction,
  });

  /// 将 MSXWelfareCenterCouponModel 转换为 MSXFuturesCouponModel
  static MSXFuturesCouponModel _convertToFuturesCouponModel(
      MSXWelfareCenterCouponModel coupon) {
    return MSXFuturesCouponModel(
      welfareId: int.tryParse(coupon.couponDistributeRecordId ?? '0') ?? 0,
      symbol: coupon.symbol ?? '',
      coin: coupon.currency?.toLowerCase() ?? '',
      type: 'FUTURE_EXPERIENCE',
      startTime: 0,
      endTime: coupon.couponExpireTime ?? 0,
      leverage: coupon.lever ?? 1,
      amount: coupon.distributeAmount?.toString() ?? '0',
      positionType: 'ISOLATED',
      contractType: 'PERPETUAL',
    );
  }

  final MSXWelfareCenterCouponModel coupon;
  final DateFormat dateFormat;
  final MSXKlineMarketType coinType;
  final void Function(BuildContext context, MSXWelfareCenterCouponModel coupon)
      onRuleTap;
  final VoidCallback onUseAction;
  final void Function(MSXWelfareCenterCouponModel coupon,
      MSXWelfareCenterCouponTaskModel task) onActivateAction;

  @override
  Widget build(BuildContext context) {
    final amountText = _formatAmount(coupon.distributeAmount);
    final expireText = coupon.couponExpireTime == null
        ? context.l10n().no_data
        : dateFormat.format(
            DateTime.fromMillisecondsSinceEpoch(coupon.couponExpireTime!),
          );
    final tags = _buildTags(context);
    final isFutureExperience =
        coupon.couponType == MSXWelfareCenterCouponType.futureExperience;
    final actionText = isFutureExperience
        ? context.l10n().welfare_center_to_use
        : context.l10n().go_redeem;

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          MSX_CouponCardHeader(
            title: coupon.couponType?.name(context) ?? context.l10n().bonuses,
            amount: '$amountText USDT',
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                    color: context.cvColors().borderSubtle, width: 0.5),
                right: BorderSide(
                    color: context.cvColors().borderSubtle, width: 0.5),
                bottom: BorderSide(
                    color: context.cvColors().borderSubtle, width: 0.5),
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${context.l10n().welfare_center_expire_time} $expireText',
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      color: context.cvColors().textThird,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  // 抵扣金显示抵扣比例和剩余信息，不显示使用规则
                  if (coupon.couponType ==
                      MSXWelfareCenterCouponType.deduction) ...[
                    if (coupon.deductionRatio != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${context.l10n().deduction_ratio} ${(coupon.deductionRatio!.decimal * 100.decimal).toString().toPercentsString(mode: MSXRoundingMode.truncate, scale: 0)}%',
                        textAlign: TextAlign.left,
                        style: TextStyle(
                          color: context.cvColors().textThird,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                    if (coupon.currentValue != null &&
                        coupon.thresholdValue != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${context.l10n().jupay_remaining} ${coupon.currentValue?.toDecimalString() ?? '-'}/${coupon.thresholdValue?.toDecimalString() ?? '-'}',
                        textAlign: TextAlign.left,
                        style: TextStyle(
                          color: context.cvColors().textThird,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ] else if (coupon.balanceLowerLimit != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${context.l10n().welfare_center_coupon_rule}: ${context.l10n().futures_balance_own_funds} ≥ ${_formatAmount(coupon.balanceLowerLimit)} USDT',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        color: context.cvColors().textThird,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.start,
                      children: tags.map((e) => MSX_TagChip(text: e)).toList(),
                    ),
                  ],
                  // 显示使用规则和按钮（所有卡券类型都显示）
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 0.5,
                    child: MSXDashedLine(
                      height: 0.5,
                      color: context.cvColors().borderSubtle,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onRuleTap(context, coupon),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.l10n().welfare_center_coupon_rule,
                              style: TextStyle(
                                color: context.cvColors().textThird,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: context.cvColors().textThird,
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      MSX_CouponActionButton(
                        label: actionText,
                        backgroundColor: context.cvColors().textFirst,
                        textColor: context.cvColors().textInverseMain,
                        onTap: () async {
                          final isOpen = await checkIsOpenFutures();
                          if (!isOpen) return;
                          switch (coupon.userCouponStatus) {
                            case MSXWelfareCenterCouponStatus.init:
                              final repository = MSXWelfareCenterRepository();
                              repository
                                  .welfareCouponTask(coupon
                                      .couponDistributeRecordId
                                      .toString())
                                  .then((task) {
                                if (task != null && context.mounted) {
                                  onActivateAction(coupon, task);
                                }
                              }).onError((error, stackTrace) {});
                              break;
                            case MSXWelfareCenterCouponStatus.active:

                              /// 判断是否是赠金卡券：couponType 为 futureExperience
                              if (coupon.couponType ==
                                  MSXWelfareCenterCouponType.futureExperience) {
                                if (!context.mounted) return;
                                final futuresCouponModel =
                                    MSX_CouponCard._convertToFuturesCouponModel(
                                        coupon);
                                showCouponOrderConfirmDialog(
                                  context,
                                  coinType: coinType,
                                  couponM: futuresCouponModel,
                                );
                              } else if (coupon.couponType ==
                                      MSXWelfareCenterCouponType.futureBonus ||
                                  coupon.couponType ==
                                      MSXWelfareCenterCouponType.deduction) {
                                // 体验金或抵扣金，先检查兑换条件
                                MSX_CouponCard._checkRedemptionConditionsForCard(
                                  context: context,
                                  coupon: coupon,
                                  coinType: coinType,
                                  onSuccess: () {
                                    MSX_CouponCard
                                        ._showRedemptionDialogAndExchangeForCard(
                                      context: context,
                                      coupon: coupon,
                                      onRefresh: onUseAction,
                                    );
                                  },
                                );
                              } else {
                                pushToWelfareCenterUse(
                                  market: coupon.symbol,
                                  id: coupon.couponDistributeRecordId
                                      .toString(),
                                  type: coupon.couponType?.value,
                                );
                              }
                              break;
                            default:
                              break;
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatAmount(num? amount) {
    if (amount == null) {
      return '--';
    }
    final text = amount.toStringAsFixed(4);
    final trimmed = text.contains('.')
        ? text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '')
        : text;
    return trimmed.isEmpty ? '0' : trimmed;
  }

  List<String> _buildTags(BuildContext context) {
    final List<String> tags = [];
    if ((coupon.lever ?? 0) > 0) {
      final leverageText = (() {
        final template =
            "${context.l10n().futures_coupons_limited_leverage}${coupon.lever.toString()}X";
        return template;
      })();
      tags.add(leverageText);
    }
    if (coupon.underlyingType != null) {
      tags.add(
        coupon.underlyingType?.toUpperCase() == 'U_BASED'
            ? context.l10n().futures_coupons_u_contract
            : context.l10n().futures_coupons_coin_contract,
      );
    }
    if (coupon.symbols != null && coupon.symbols!.isNotEmpty) {
      // 使用 symbols 字段（字符串数组），格式化为 BTCUSDT（去掉下划线）
      final formattedSymbols = _formatSymbols(coupon.symbols!);
      tags.add(formattedSymbols);
    }
    return tags;
  }

  /// 检查兑换条件（静态方法，用于 MSX_CouponCard）
  static Future<void> _checkRedemptionConditionsForCard({
    required BuildContext context,
    required MSXWelfareCenterCouponModel coupon,
    required MSXKlineMarketType coinType,
    required VoidCallback onSuccess,
  }) async {
    // 1. 检查是否开通合约
    final isOpen = await checkIsOpenFutures();
    if (!isOpen) return;

    // 2. 检查账户余额是否满足要求
    if (coupon.balanceLowerLimit != null && coupon.balanceLowerLimit! > 0) {
      try {
        final repository = MSXFuturesRepository(type: coinType);
        final currency = coupon.currency?.toLowerCase() ?? 'usdt';
        final balance = await repository.coinBanlance(coin: currency);
        final walletBalance =
            double.tryParse(balance.walletBalance ?? '0') ?? 0;

        if (walletBalance < coupon.balanceLowerLimit!) {
          // 余额不足，显示提示
          if (!context.mounted) return;
          showBasicDialog(
            context: context,
            title: context.l10n().hint,
            content: context.l10n().redemption_failed_balance.format([
              coupon.balanceLowerLimit.toString(),
              coupon.currency?.toUpperCase() ?? '',
            ]),
            positiveText: context.l10n().i_know,
          );
          return;
        }
      } catch (e) {
        // 获取余额失败，继续执行（后端会再次检查）
      }
    }
    onSuccess();
  }

  static void _showRedemptionDialogAndExchangeForCard({
    required BuildContext context,
    required MSXWelfareCenterCouponModel coupon,
    required VoidCallback onRefresh,
  }) {
    showRedemptionInstructionsDialog(
      context: context,
      couponDistributeRecordId: coupon.couponDistributeRecordId.toString(),
      balanceLowerLimit: coupon.balanceLowerLimit,
      currencyName: coupon.currency,
      onRefresh: onRefresh,
      showToastOnSuccess: true,
      isDeduct: coupon.couponType == MSXWelfareCenterCouponType.deduction
    );
  }
}

class MSX_CouponMetaRow extends StatelessWidget {
  const MSX_CouponMetaRow({super.key, 
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: context.cvColors().textSecond.s12W400,
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: context.cvColors().textFirst.s14W500,
            ),
          ),
        ],
      ),
    );
  }
}

class MSX_TagChip extends StatelessWidget {
  const MSX_TagChip({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: context.cvColors().textThird,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}

class MSX_CouponActionButton extends StatelessWidget {
  const MSX_CouponActionButton({super.key, 
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: textColor.s14W500,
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

class MSX_BottomActions extends StatelessWidget {
  const MSX_BottomActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MSX_BottomButton(
          label: context.l10n().futures_coupons_view_more_data,
          urlBuilder: MSXCommonlH5Url.wealCenterUseUrl,
        ),
        /*const SizedBox(width: 12),
        MSX_BottomButton(
          label: context.l10n().futures_coupons_event,
          urlBuilder: MSXCommonlH5Url.wealCenterUrl,
        ),*/
      ],
    );
  }
}

class MSX_BottomButton extends StatelessWidget {
  const MSX_BottomButton({super.key, 
    required this.label,
    required this.urlBuilder,
  });

  final String label;
  final String urlBuilder;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final url = MSXAppInfoManager().getFixedBaseH5(urlBuilder);
        pushToWebView(url: url);
      },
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
          style: context.cvColors().textFirst.s12W400,
        ),
      ),
    );
  }
}

class MSX_CouponRuleContent extends StatelessWidget {
  const MSX_CouponRuleContent({super.key, 
    required this.coupon,
    required this.task,
  });

  final MSXWelfareCenterCouponModel coupon;
  final MSXWelfareCenterCouponTaskModel task;

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [
      MSX_CouponRuleRow(
        title: context.l10n().welfare_center_coupon_status,
        value: coupon.couponType == MSXWelfareCenterCouponType.futureBonus
            ? (coupon.userCouponStatus == MSXWelfareCenterCouponStatus.active
                ? context.l10n().otc_pay_method_used
                : coupon.userCouponStatus?.name(context) ??
                    context.l10n().no_data)
            : coupon.userCouponStatus?.name(context) ?? context.l10n().no_data,
      ),
      const SizedBox(height: 8),
    ];

    /// 激活方式
    switch (coupon.userCouponStatus) {
      case MSXWelfareCenterCouponStatus.init:
      case MSXWelfareCenterCouponStatus.active:
      case MSXWelfareCenterCouponStatus.used:
      case MSXWelfareCenterCouponStatus.expire:
        if (task.taskItemTypeConditions?.isNotEmpty ?? false) {
          Widget? defaultTaskItem;
          Widget? kycTaskItem;

          for (var element in task.taskItemTypeConditions!) {
            switch (element?.taskItemType) {
              case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .welfare_center_task_deposit
                      .format([
                    element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .welfare_center_task_futures_first_trade
                      .format([
                    element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
                final thresholds = element?.taskItemTypeConditions?.split(',');
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .welfare_center_task_futures_trade
                      .format([
                    thresholds?.firstOrNull ?? '-',
                    thresholds?.lastOrNull?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .welfare_center_task_futures_first_transfer
                      .format([
                    element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
                defaultTaskItem = MSX_RuleTaskItemDescription(
                  description: context
                      .l10n()
                      .welfare_center_task_futures_transfer
                      .format([
                    element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                  ]),
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXWelfareCenterTaskItemType.kycPrimaryCertification:
                kycTaskItem = MSX_RuleTaskItemDescription(
                  description: context.l10n().auth_verification,
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXWelfareCenterTaskItemType.kycAdvancedCertification:
                kycTaskItem = MSX_RuleTaskItemDescription(
                  description: context.l10n().auth_verification,
                  isFinished: element?.isFinished ?? false,
                );
                break;
              case MSXWelfareCenterTaskItemType.kycEnterpriseCertification:
                kycTaskItem = MSX_RuleTaskItemDescription(
                  description:
                      context.l10n().welfare_center_task_kyc_enterprise,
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
            Widget activeTypeWidget =
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                context.l10n().welfare_center_active_mode,
                style: context.h4(),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: activeItems),
              )
            ]);
            children.add(activeTypeWidget);
            children.add(const SizedBox(height: 8));
          }

          if (defaultTaskItem != null) {
            double progress = 0;
            if (coupon.thresholdValue != null && coupon.thresholdValue != 0) {
              progress = (coupon.currentValue ?? 0) / coupon.thresholdValue!;
            }

            /// 进度
            Widget progressWidget = Column(children: [
              MSX_CouponRuleRow(
                title: context.l10n().welfare_center_progress,
                value:
                    '${coupon.currentValue?.toDecimalString() ?? '-'}/${coupon.thresholdValue?.toDecimalString() ?? '-'}',
              ),
              const SizedBox(height: 6),
              Container(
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
              )
            ]);
            children.add(progressWidget);
            children.add(const SizedBox(height: 20));
          }
        }
        break;
      default:
        break;
    }

    /// 限定条件:合约赠金限定条件(杠杆、交易对),合约体验金限定条件（抵扣比例、合约账户自有资金余额）
    /// 抵扣金只显示状态和抵扣比例
    if (coupon.couponType == MSXWelfareCenterCouponType.deduction) {
      // 抵扣金只显示抵扣比例
      if (coupon.deductionRatio != null) {
        children.add(MSX_CouponRuleRow(
          title: context.l10n().deduction_ratio,
          value:
              '${(coupon.deductionRatio!.decimal * 100.decimal).toString().toPercentsString(mode: MSXRoundingMode.truncate, scale: 0)}%',
        ));
      }
    } else {
      children.add(Column(children: [
        MSX_CouponRuleRow(
            title:
                coupon.couponType == MSXWelfareCenterCouponType.futureExperience
                    ? context.l10n().welfare_center_lever_limit
                    : context.l10n().deduction_ratio,
            value: coupon.couponType ==
                    MSXWelfareCenterCouponType.futureExperience
                ? '${coupon.lever ?? '-'}X'
                : '${coupon.deductionRatio == null ? "-%" : (coupon.deductionRatio!.decimal * 100.decimal).toString().toPercentsString(mode: MSXRoundingMode.truncate, scale: 0)}%'),
        const SizedBox(height: 8),
        Visibility(
          visible: coupon.couponType != MSXWelfareCenterCouponType.futureBonus ||
              (coupon.balanceLowerLimit != null &&
                  coupon.balanceLowerLimit!.toDouble() > 0),
          child: MSX_CouponRuleRow(
              title: coupon.couponType ==
                      MSXWelfareCenterCouponType.futureExperience
                  ? context.l10n().welfare_center_symbol_limit
                  : context.l10n().futures_balance_own_funds,
              value: coupon.couponType ==
                      MSXWelfareCenterCouponType.futureExperience
                  ? (coupon.symbols != null && coupon.symbols!.isNotEmpty
                      ? _formatSymbols(coupon.symbols!)
                      : '-')
                  : '≥ ${coupon.balanceLowerLimit} ${coupon.currency?.toUpperCase() ?? '-'}'),
        ),
      ]));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  String _statusValue(BuildContext context) {
    if (coupon.couponType == MSXWelfareCenterCouponType.futureBonus &&
        coupon.userCouponStatus == MSXWelfareCenterCouponStatus.active) {
      return context.l10n().otc_pay_method_used;
    }
    return coupon.userCouponStatus?.name(context) ?? context.l10n().no_data;
  }

  bool _shouldShowBalanceLimit() {
    if (coupon.couponType != MSXWelfareCenterCouponType.futureBonus) {
      return true;
    }
    return coupon.balanceLowerLimit != null &&
        coupon.balanceLowerLimit!.toDouble() > 0;
  }
}

class MSX_CouponRuleRow extends StatelessWidget {
  const MSX_CouponRuleRow({super.key, 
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
            style: context.cvColors().textSecond.s14W400,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: context.cvColors().textFirst.s14W500,
          ),
        ),
      ],
    );
  }
}

class MSX_RuleTaskItemDescription extends StatelessWidget {
  const MSX_RuleTaskItemDescription({super.key, 
    required this.description,
    required this.isFinished,
  });

  final String description;
  final bool isFinished;

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.end,
      text: TextSpan(
        style: context.h4().copyWith(color: context.cvColors().textFirst),
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Image.asset(
              isFinished
                  ? context.asset(MsximageAsset.assetWebpMsxIconsPass,
                      noDark: true)
                  : context.asset(MsximageAsset.assetWebpMsxIconsError,
                      noDark: true),
              alignment: Alignment.centerLeft,
              width: 16,
              height: 14,
            ),
          ),
          TextSpan(text: description),
        ],
      ),
    );
  }
}

class MSX_CouponCardHeader extends StatelessWidget {
  const MSX_CouponCardHeader({super.key, 
    required this.title,
    required this.amount,
  });

  final String title;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(12),
        topRight: Radius.circular(12),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            // 背景图片 - 宽度不被裁剪，高度自适应
            Positioned.fill(
              child: SvgPicture.asset(
                context
                    .asset(MsximageAsset.assetSvgMsxFuturesCouponsHeaderBg),
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
              ),
            ),
            // 内描边 - 仅顶部圆角处
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: context.cvColors().borderSubtle,
                      width: 0.5,
                    ),
                  ),
                ),
              ),
            ),
            // 内容 - 文字垂直居中，用于确定 Stack 的高度
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Transform.translate(
                offset: const Offset(0, -4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: context.cvColors().textFirst,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: amount.replaceAll(' USDT', ''),
                            style: TextStyle(
                              color: context.cvColors().textWarning,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextSpan(
                            text: ' USDT',
                            style: TextStyle(
                              color: context.cvColors().textWarning,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
    );
  }
}
