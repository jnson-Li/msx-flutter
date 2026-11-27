import 'package:flutter/foundation.dart' show listEquals;
import 'package:msx/msx_biz/msx_identity_verification/msx_service/msx_kyc_benefits_guard.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';
import 'package:msx/msx_widgets/msx_button.dart';

///现货交易的下单按钮的封装
class MSXTradeSubmitButton extends ConsumerStatefulWidget {
  const MSXTradeSubmitButton(
      {super.key,
      required this.state,
        this.isStock,
      this.isPause,
      this.isMarketClosed = false,
      this.isHalted = false,
      this.isSubmitting = false,
      this.requiresKycBenefit = false,
      this.kycBenefitCheck,
      this.orderIntent,
      this.currentSymbolConfig,
      required this.canOnClick,
      required this.callBack,});

  /// 由交易面板即时读取表单版本；输入变化无需等待按钮重建。
  final ValueGetter<List<Object?>>? orderIntent;

  final bool requiresKycBenefit;
  final Future<bool> Function(BuildContext)? kycBenefitCheck;

  //买入状态还是卖出状态
  final int state;

  //是否是暂停状态，包括升级中，暂停交易等不可点击状态
  final bool? isPause;

  /// RWA 市价单受时段限制时，显示本地化休市文案并禁用买卖和登录点击。
  final bool isMarketClosed;

  /// RWA 停牌：所有订单类型禁用，文案显示「暂停交易」，优先于休市文案。
  final bool isHalted;

  /// 由实际下单 Future 驱动旋转和防重复点击状态。
  final bool isSubmitting;

  //是否可点击的父组件方法回调
  final ValueGetter<bool> canOnClick;

  //下单按钮的点击回调
  final VoidCallback callBack;

  //当前市场配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  //是否是股票
  final bool? isStock;

  @override
  ConsumerState<MSXTradeSubmitButton> createState() {
    return MSXTradeSubmitButtonState();
  }
}

class MSXTradeSubmitButtonState extends ConsumerState<MSXTradeSubmitButton>
    with WidgetsBindingObserver {
  final MSXStockCheckKYCController _checkKYCController = MSXStockCheckKYCController();

  @override
  Widget build(BuildContext context) {
    final currency = widget.currentSymbolConfig?.baseCurrency;
    // 交易对尚未加载时不查询空币种配置，避免占位按钮触发无意义的配置请求。
    final baseCurrency = currency == null || currency.isEmpty
        ? ''
        : MSXCurrencyConfigRepository()
                .getCurrencyConfig(currency: currency)
                ?.displayName ??
            '';

    return MSXGeneralButton(
      label: widget.isHalted && MSXUserInfoManager().isLogin()
          ? context.l10n().pause_trade
          : widget.isMarketClosed
          ? context.l10n().market_session_status_closed
          : MSXUserInfoManager().isLogin()
              ? widget.state == 0
                  ? context.l10n().buy_with_coin.format([baseCurrency])
                  : context.l10n().sell_with_coin.format([baseCurrency])
              : context.l10n().login,
      style: widget.state == 0
          ? MSXGeneralButtonStyle.green
          : MSXGeneralButtonStyle.red,
      size: MSXGeneralButtonSize.s40,
      maxRadius: true,
      expanded: true,
      enabled: !widget.isHalted && !widget.isMarketClosed && widget.isPause != true,
      loading: widget.isSubmitting || _checkingKyc,
      onTap: () {
        _onSubmitTap();
      },
    );
  }

  bool _checkingKyc = false;
  int _intentRevision = 0;

  @override
  void didUpdateWidget(covariant MSXTradeSubmitButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 方向/币对切走后又切回，也不能复用切换前正在等待的点击。
    if (oldWidget.state != widget.state ||
        oldWidget.currentSymbolConfig?.symbol != widget.currentSymbolConfig?.symbol ||
        oldWidget.requiresKycBenefit != widget.requiresKycBenefit) {
      _intentRevision++;
    }
  }

  Future<void> _onSubmitTap() async {
    if (_checkingKyc) return;
    if (widget.isHalted || widget.isMarketClosed || widget.isPause == true || widget.isSubmitting) {
      return;
    }
    if (MSXUserInfoManager().isLogin()) {
      // RWA 买卖统一先刷新认证状态，检查期间禁用按钮且不执行下单校验。
      if (widget.requiresKycBenefit) {
        final revision = _intentRevision;
        final side = widget.state;
        final symbol = widget.currentSymbolConfig?.symbol;
        final intent = widget.orderIntent?.call().toList(growable: false);
        setState(() => _checkingKyc = true);
        try {
          final allowed = await (widget.kycBenefitCheck?.call(context) ??
              ensureKycBenefit(context, MSXKycBenefit.rwaSpot));
          if (!mounted || !allowed || widget.isSubmitting ||
              widget.isHalted || widget.isMarketClosed || widget.isPause == true ||
              !widget.requiresKycBenefit || revision != _intentRevision ||
              side != widget.state || symbol != widget.currentSymbolConfig?.symbol ||
              !listEquals(intent, widget.orderIntent?.call())) {
            return;
          }
        } finally {
          if (mounted) setState(() => _checkingKyc = false);
        }
      }
      if (widget.isStock == true) {
        if (await _checkKYCController.checkKYC(context)) {
          if (!mounted || widget.isSubmitting) return;
          if (widget.canOnClick()) {
            widget.callBack.call();
          }
        }
      } else {
        if (widget.canOnClick()) {
          widget.callBack.call();
        }
      }
    } else {
      pushToLogin();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      setState(() {});
    }
  }
}
