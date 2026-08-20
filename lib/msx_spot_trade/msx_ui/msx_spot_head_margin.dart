import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_margin_loan_dialog.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';

///杠杆交易页面中的风险率，爆仓价，借款/还款的ui组件
class MSXSpotHeadMargin extends StatefulWidget {
  const MSXSpotHeadMargin({super.key,
    required this.gloKey,
    this.riskTx,
    this.liquidationPrice,
    this.leverAccountModel,
    this.currentSymbolConfig,
    this.currentMarginSymbolConfig,
    this.sellAccuracy,
    this.buyAccuracy});

  final GlobalKey gloKey;

  final String? riskTx;

  final String? liquidationPrice;

  final MSXOverviewLeverAccountModel? leverAccountModel;
  final MSXSpotMarketConfig? currentSymbolConfig;
  final MSXLeverMarketConfig? currentMarginSymbolConfig;

  final int? buyAccuracy; //买方币精度
  final int? sellAccuracy; //卖方币精度

  @override
  State<StatefulWidget> createState() {
    return MSXSpotHeadMarginState();
  }
}

class MSXSpotHeadMarginState extends State<MSXSpotHeadMargin> {
  @override
  Widget build(BuildContext context) {
    return _getSpotHeadMargin();
  }

  Widget _getSpotHeadMargin() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Row(children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context
                      .l10n()
                      .risk_rate, //风险率
                      style: context
                          .cvColors()
                          .textSecond.s12W400),
                  const SizedBox(height: 3),
                  Text(
                    widget.riskTx ?? '--',
                    style: context
                        .h4()
                        .copyWith(color: context
                        .cvColors()
                        .textFirst),
                  )
                ],
              ),
              const SizedBox(width: 30),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context
                      .l10n()
                      .burst_price, //爆仓价
                      style: context
                          .h5()
                          .copyWith(color: context
                          .cvColors()
                          .textSecond)),
                  const SizedBox(height: 3),
                  Text(
                    '${widget.liquidationPrice
                        ?.toDecimalString() ?? '--'} ${widget.leverAccountModel
                        ?.buyCoin?.coinName?.toUpperCase() ?? widget.currentSymbolConfig?.quoteCurrency?.toUpperCase()}',
                    style: context
                        .h4()
                        .copyWith(color: context
                        .cvColors()
                        .textFirst),
                  )
                ],
              ),
              Expanded(child: Container()),
              InkWell(
                  onTap: () {
                    if (MSXUserInfoManager().isLogin()) {
                      //借款/还款弹窗
                      showMarginLoanDialog(context,
                          key: widget.gloKey,
                          leverAccountMode: widget.leverAccountModel,
                          currentMarginSymbolConfig: widget.currentMarginSymbolConfig,
                          buyAccuracy: widget.buyAccuracy,
                          sellAccuracy: widget.sellAccuracy,
                          riskTv: widget.riskTx,
                          liquidationTv: widget.liquidationPrice);
                    }else{
                      pushToLogin();
                    }
                  },
                  child: Container(
                      padding: const EdgeInsets.fromLTRB(5, 5, 0, 5),
                      child: Text(
                        '${context
                            .l10n()
                            .loan}/${context
                            .l10n()
                            .repayment}',
                        style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium2),
                      )))
            ]),
          ),
          Container(
            width: double.infinity,
            height: 0.5,
            color: context
                .cvColors()
                .blackWhiteA8,
          )
        ],
      ),
    );
  }
}
