import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_common_underline_text.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_balance_bills.dart';

/// 资金流水
class MSXJCFuturesBalanceBillsCell extends ConsumerStatefulWidget {
  const MSXJCFuturesBalanceBillsCell({
    super.key,
    required this.coinType,
    required this.billsModel,
  });

  //
  final MSXJCBalanceBillsModel billsModel;

  //
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesBalanceBillsCellState();
  }
}

class MSX_JCFuturesBalanceBillsCellState extends ConsumerState<MSXJCFuturesBalanceBillsCell> {
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  MSXJCBalanceBillsModel get _billsModel {
    return widget.billsModel;
  }

  //
  String get _symbol {
    late String symbol = _billsModel.symbol ?? "";
    if (symbol.isEmpty) {
      symbol = _billsModel.coin?.toLowerCase() ?? "";
    }
    if (symbol.isEmpty) {
      return '';
    }
    return symbol;
  }

  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  //
  late MSXFuturesSymbolModel? _symbolModel;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    final symbolModel = MSXFuturesMarketConfigRepository()
        .getFuturesMarketConfig(symbol: _symbol, isUFutures: _coinType.isUBased);
    setState(() {
      _symbolModel = symbolModel;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    List<Widget> childrens = [
      _firstRow(),
      const SizedBox(
        height: 12,
      ),
      _secondRow(),
      const SizedBox(
        height: 12,
      ),
      // 合约
      Visibility(
          visible: _billsModel.type != "COPY_TRADE_LEADER_PROFIT",
          child: Column(
            children: [
              _thirdRow(),
              const SizedBox(
                height: 12,
              ),
            ],
          )),

      _fourthRow(),
      // Visibility(
      //   visible: _billsModel.type != MSXJCBalanceBillsType.BONUS_GRANT.value &&
      //       _billsModel.type != MSXJCBalanceBillsType.BONUS_TAKE_BACK.value &&
      //       _billsModel.bonus != null &&
      //       (_billsModel.bonus?.toDouble() ?? 0) != 0,
      //   child: _bonusRow(),
      // ),
      Visibility(
          visible: _billsModel.type != "COPY_TRADE_LEADER_PROFIT",
          child: Column(
            children: [
              const SizedBox(
                height: 8,
              ),
              _fifthRow()
            ],
          )),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      // decoration: BoxDecoration(
      //   border: Border(
      //     bottom: borderSide,
      //   ),
      // ),
      child: Column(
        children: childrens,
      ),
    );
  }

  Widget _firstRow() {
    //
    final createdTime =
        _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_billsModel.createdTime ?? 0));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              _billsModel.coin?.toUpperCase() ?? "--",
              style: context.cvColors().textFirst.s16W500,
            ),
          ],
        ),
        const Expanded(child: SizedBox()),
        Row(
          children: [
            Text(
              createdTime,
              style: context.cvColors().textThird.s12W400,
            ),
          ],
        )
      ],
    );
  }

  Widget _secondRow() {
    final type = MSXJCBalanceBillsType.fromValue(_billsModel.type);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().type, // "类型",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        RichText(
          textAlign: TextAlign.left,
          text: TextSpan(children: [
            TextSpan(
              // todo: zoe
              text: type.title(context),
              style: valueTextStyle(context),
            ),
          ]),
        )
      ],
    );
  }

  Widget _thirdRow() {
    // BTCUSDT 永续
    String title = "--";
    if (_billsModel.symbol.isNotNullOrEmpty) {
      final isDelivery = _symbolModel?.isDelivery ?? false;
      if (isDelivery) {
        title = _symbolModel?.deliveryNotPostionShowName(context) ?? "--";
      } else {
        title = _symbolModel?.singleShowName(context) ?? "--";
      }
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().wallet_contract, // "合约",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        RichText(
          textAlign: TextAlign.left,
          text: TextSpan(children: [
            TextSpan(
              text: title,
              style: valueTextStyle(context),
            ),
          ]),
        )
      ],
    );
  }

  Widget _fourthRow() {
    bool showUnderLine = _billsModel.type != MSXJCBalanceBillsType.BONUS_GRANT.value &&
        _billsModel.type != MSXJCBalanceBillsType.BONUS_TAKE_BACK.value &&
        _billsModel.bonus != null &&
        (_billsModel.bonus?.toDouble() ?? 0) != 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().futures_total, // "总额",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        showUnderLine
            ? MSXCommonUnderLineText(
                text: _billsModel.amount ?? '',
                textStyle: valueTextStyle(context),
                alertContent: '${context.l10n().welfare_center_coupon_name}: ${_billsModel.bonus}')
            : RichText(
                textAlign: TextAlign.left,
                text: TextSpan(children: [
                  TextSpan(
                    text: _billsModel.amount,
                    style: valueTextStyle(context),
                  ),
                ]),
              )
      ],
    );
  }

  Widget _fifthRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${context.l10n().futures_balance}(${_billsModel.coin?.toUpperCase() ?? "--"})', // "余额",
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        RichText(
          textAlign: TextAlign.left,
          text: TextSpan(children: [
            TextSpan(
              text: _billsModel.afterAmount,
              style: valueTextStyle(context),
            ),
          ]),
        )
      ],
    );
  }

  Widget _bonusRow() {
    double? principal = _billsModel.amount == null
        ? _billsModel.bonus?.toDouble()
        : ((_billsModel.amount?.decimal ?? 0.decimal) - (_billsModel.bonus?.decimal ?? 0.decimal))
            .toDouble();
    return Column(
      children: [
        const SizedBox(
          height: 4,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
                (principal == null || principal == 0)
                    ? "(${context.l10n().welfare_center_coupon_name}${_billsModel.bonus})"
                    : "(${context.l10n().finance_benjin}$principal,${context.l10n().welfare_center_coupon_name}${_billsModel.bonus})",
                style: context.h6())
          ],
        ),
      ],
    );
  }
}

class MSXJCFuturesBalanceBillsCellShimmer extends StatelessWidget {
  const MSXJCFuturesBalanceBillsCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 102, height: 15, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Row(
                children: [
                  Container(width: 108, height: 11, color: context.cvColors().white)
                      .intoShimmer(context),
                  // const SizedBox(width: 4.5,),
                  // Image.asset(context.asset(MsximageAsset.assetWebpMsxIconsWalletIconNext), width: 5, height: 8),
                ],
              )
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 26 + 5 + 50, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 52, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 85, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 72, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
        ],
      ),
    );
  }
}
