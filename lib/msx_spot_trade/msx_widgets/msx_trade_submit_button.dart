import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';

///现货交易的下单按钮的封装
class MSXTradeSubmitButton extends ConsumerStatefulWidget {
  const MSXTradeSubmitButton(
      {super.key,
      required this.state,
        this.isStock,
      this.isPause,
      this.currentSymbolConfig,
      required this.canOnClick,
      required this.callBack,});

  //买入状态还是卖出状态
  final int state;

  //是否是暂停状态，包括升级中，暂停交易等不可点击状态
  final bool? isPause;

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
    String baseCurrency = MSXCurrencyConfigRepository()
            .getCurrencyConfig(
                currency: widget.currentSymbolConfig?.baseCurrency ?? '')
            ?.displayName ??
        '';

    return InkWell(
      onTap: () async {
        if (widget.isPause == true) {
          return;
        }
        if (MSXUserInfoManager().isLogin()) {
          if (widget.isStock == true) {
            if (await _checkKYCController.checkKYC(context)) {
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
      },
      child: Container(
        width: double.infinity,
        height: MSXUIConstants.px_36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.state == 0
              ? widget.isPause == true
                  ? context.cvColors().positiveA20
                  : context.cvColors().positive
              : widget.isPause == true
                  ? context.cvColors().negativeA20
                  : context.cvColors().negative,
          borderRadius: BorderRadius.circular(MSXUIConstants.px_4),
        ),
        child: Text(
          MSXUserInfoManager().isLogin()
              ? widget.state == 0
                  ? context.l10n().buy_with_coin.format([baseCurrency])
                  : context.l10n().sell_with_coin.format([baseCurrency])
              : context.l10n().login,
          style: context.cvColors().white.s12W500.copyWith(height: 16 / 12),
        ),
      ),
    );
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
