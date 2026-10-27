import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_limits_model.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_k_line_information.dart';

class MSXFuturesInformationTabPageRiskLimits extends StatefulWidget {
  final bool showSelect;
  final String symbol;
  final String futuresTypeApi;
  final MSXFuturesInformationController? controller;

  const MSXFuturesInformationTabPageRiskLimits({
    Key? key,
    required this.showSelect,
    required this.symbol,
    required this.futuresTypeApi,
    this.controller,
  }) : super(key: key);

  @override
  State<MSXFuturesInformationTabPageRiskLimits> createState() =>
      MSX_FuturesInformationTabPageRiskLimits();
}

class MSX_FuturesInformationTabPageRiskLimits
    extends State<MSXFuturesInformationTabPageRiskLimits> {
  MSX_FuturesInformationTabPageRiskLimits();

  final _informationRepository = MSXFuturesInformationRepository();

  //持仓单位
  late String? positionUnit = "";

  //风险限额列表
  late List<MSXLeverageBracket?>? riskLimitList = [];

  late String _symbol;
  late String _futuresTypeApi;

  @override
  void initState() {
    super.initState();
    _symbol = widget.symbol;
    _futuresTypeApi = widget.futuresTypeApi;
    _getRiskLimitsList();
    _getSymbolInfo();
    widget.controller?.addListener(() {
      final symbol = widget.controller?.symbol;
      final futuresTypeApi = widget.controller?.futuresTypeApi;
      if (symbol != null && futuresTypeApi != null) {
        _symbol = symbol;
        _futuresTypeApi = futuresTypeApi;
        _getRiskLimitsList();
        _getSymbolInfo();
      }
    });
  }

  // 信息页独立解析市场配置；切换币对/市场或销毁后不应用旧结果。
  void _getSymbolInfo() async {
    final requestedSymbol = _symbol;
    final requestedApi = _futuresTypeApi;
    try {
      final infoBean = await MSXFuturesMarketDataRepository.instance.resolve(MSXFuturesMarketDataRepository.marketForApi(_futuresTypeApi), _symbol);
    if (!mounted || requestedSymbol != _symbol || requestedApi != _futuresTypeApi) return;
      setState(() {
        if (infoBean?.underlyingType == "U_BASED") {
          positionUnit = infoBean?.quoteCoin.toUpperCase();
        } else {
          positionUnit = infoBean?.baseCoin.toUpperCase();
        }
      });
    } catch (e) {
      logger.e(e);
    }
  }

  void _getRiskLimitsList() async {
    final bean = await _informationRepository.getRiskLimitsList(
        futuresTypeApi: _futuresTypeApi, symbol: _symbol);
    if (bean != null && bean.leverageBrackets != null) {
      setState(() {
        riskLimitList = bean.leverageBrackets;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 12,horizontal: 16),
      separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 16),
      itemCount: riskLimitList?.length ?? 0,
      itemBuilder: _itemBuilder,
    ));
  }

  //列表
  Widget? _itemBuilder(BuildContext context, int index) {
    var itemBean = riskLimitList?[index];
    //等级
    String? grade = "";
    if (null != itemBean?.bracket) {
      grade = itemBean?.bracket.toString();
    }
    //杠杆倍数
    String? leverageMultiplier = "";
    if (null != itemBean?.maxLeverage) {
      leverageMultiplier = "${itemBean?.maxLeverage}X";
    }
    //名义价值
    String? notionalValue;
    if (index == 0) {
      notionalValue =
          "${0.toDecimalString()} - ${itemBean?.maxNominalValue?.toDecimalString()}";
    } else {
      notionalValue =
          "${(getItemOrNull(riskLimitList?[index - 1])).toDecimalString()} - ${itemBean?.maxNominalValue?.toDecimalString()}";
    }
    //保证金比率
    String? marginRatio = "";
    var ratio = 0.0;
    if (itemBean?.maintMarginRate != null &&
        itemBean?.maintMarginRate!.toDouble() != null) {
      ratio = (itemBean?.maintMarginRate!.toDouble())! * 100;
    }
    marginRatio = "${ratio.toStringAsFixed(2)}%";

    Widget item;
    item = MSXRiskLimitListItemWidget(
      positionUnit: positionUnit ?? "USDT",
      grade: grade ?? "",
      leverageMultiplier: leverageMultiplier,
      notionalValue: notionalValue,
      marginRatio: marginRatio,
      padding: 12,
    );
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          width: 0.5,
          color: context.cvColors().borderSubtle,
        ),
        borderRadius: BorderRadius.circular(12)
      ),
      child: item,
    );
  }

  String getItemOrNull(MSXLeverageBracket? model) {
    try {
      if (model != null && model.maxNominalValue != null) {
        return model.maxNominalValue!;
      } else {
        return "0";
      }
    } catch (e) {
      return "0";
    }
  }
}

// 选择条件
// Widget _selectBox(BuildContext context) {
//   return Row(
//     crossAxisAlignment: CrossAxisAlignment.center,
//     children: [
//       //合约类型
//       SizedBox(
//           child: SizedBox(
//         child: Text("333", style: context.h3()),
//       )),
//       //合约市场
//       SizedBox(
//           child: SizedBox(
//         child: Text("444", style: context.h3()),
//       )),
//     ],
//   );
// }

class MSXRiskLimitListItemWidget extends StatelessWidget {
  const MSXRiskLimitListItemWidget({
    super.key,
    required this.positionUnit,
    this.grade,
    this.leverageMultiplier,
    this.notionalValue,
    this.marginRatio,
    this.padding = 16.0,
  });

  final String positionUnit;

  //等级
  final String? grade;

  //杠杆倍数
  final String? leverageMultiplier;

  //名义价值
  final String? notionalValue;

  //保证金比率
  final String? marginRatio;

  // 内边距
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 12,
        ),
        Padding(
          padding: EdgeInsets.only(left: padding),
          child: Text("LV$grade",
              style: context.cvColors().textFirst.s16W600),
        ),
        const SizedBox(
          height: 8,
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
          Expanded(
            flex: 1,
            child: Padding(
              padding: EdgeInsets.only(left: padding),
              child: Text(
                  context
                      .l10n()
                      .flutter_futures_have_position_value
                      .format([positionUnit]),
                  style: context.cvColors().textSecond.s14W400),
            ),
          ),
          const SizedBox(width: 20,),
          Expanded(
            flex: 1,
            child: Padding(
              padding: EdgeInsets.only(right: padding),
              child: Text(notionalValue ?? "",
                  textAlign: TextAlign.end,
                  style: context.cvColors().textFirst.s14W500),
            ),
          ),
        ]),
        const SizedBox(
          height: 8,
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Padding(
            padding: EdgeInsets.only(left: padding),
            child: Text(context.l10n().flutter_futures_max_bracket,
                style: context.cvColors().textSecond.s14W400),
          ),
          Padding(
            padding: EdgeInsets.only(right: padding),
            child:
                Text(leverageMultiplier ?? "", style: context.cvColors().textFirst.s14W500),
          )
        ]),
        const SizedBox(
          height: 8,
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Padding(
            padding: EdgeInsets.only(left: padding),
            child: Text(context.l10n().flutter_futures_main_margin_rate,
                style: context.cvColors().textSecond.s14W400),
          ),
          Padding(
            padding: EdgeInsets.only(right: padding),
            child: Text(marginRatio ?? "", style: context.cvColors().textFirst.s14W500),
          )
        ]),
        const SizedBox(
          height: 16,
        ),
      ],
    );
  }
}
