import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_string_extension.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXFuturesAdjustLeverPage extends ConsumerStatefulWidget {
  const MSXFuturesAdjustLeverPage({
    super.key,
    required this.coinType,
    required this.longShortType,
    required this.symbolM,
    this.positionM,
  });
  final MSXKlineMarketType coinType; // 市场类型
  final MSXLongShortDirection longShortType; // 多空类型, 跟单调整杠杆传值
  final MSXFuturesSymbolModel symbolM; // 交易对的配置, 跟单调整杠杆传值
  final MSXFuturesPositionModel? positionM; // 持仓数据
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesAdjustLeverPageState();
}

class MSX_FuturesAdjustLeverPageState extends ConsumerState<MSXFuturesAdjustLeverPage> {
  
  // MSXFuturesState get _futuresState {
  //   return ref.read(futuresStateProvider(type: widget.coinType));
  // }
  MSXLongShortDirection get _longShortType => widget.longShortType;
  MSXFuturesPositionModel? get _position => widget.positionM;
  MSXFuturesSymbolModel get _symbolM => widget.symbolM;

  late MSXLeverageType _fromLeverType;
  Decimal _maxLever = 1.decimal;
  List<MSXFuturesLeverageModel>? _leverList;

  Decimal _leverValue = 1.decimal;
  int _oldLever = 1;
  // 当前杠杆最大可开
  String _currentLeverMaxOpen = "--";
  // 是否可以切换仓位类型
  bool get _cannotModifyTabType {
    if (widget.coinType.unifiedFuturesPeer != null) {
      return MSXFuturesDataCenter.hasMarginTypeBlockingActivity(
        coinType: widget.coinType,
        symbol: _symbolM.symbol,
        positionSide: _longShortType.value,
      );
    }
    final flag = _position != null && _position!.positionSize.decimal > 0.decimal;
    return flag;
  }

  // 价格精度
  int get _priceMaxF {
    return _symbolM.pricePrecision;
  }

  // 起始保证金率
  String get _oldStartMargins {
    final value =
        (100 / _oldLever).toDecimalString(minDigits: _priceMaxF, scale: _priceMaxF, mode: MSXRoundingMode.floor) ?? "";
    return "$value%";
  }

  String get _newStartMargins {
    final value = (100 / _leverValue.toDouble())
            .toDecimalString(minDigits: _priceMaxF, scale: _priceMaxF, mode: MSXRoundingMode.floor) ??
        "";
    return "$value%";
  }

  // 开仓均价
  String get _entryPriceText {
    String price = "--";
    if (_position != null) {
      price = _position!.entryPrice.decimal.formatString(digits: _symbolM.pricePrecision);
    }
    final unit = _symbolM.priceUnit;
    return "$price $unit";
  }

  // 持仓数量
  String get _amountsText {
    String amountsText = "--";
    if (_position != null) {
      final zhang = _position!.positionSize.decimal;
      amountsText = MSXFuturesDataCenter.zhangDecimalToShowAmounts(coinType: widget.coinType, symbolM: _symbolM, zhang: zhang, leverage: _position!.leverage);
    }
    final unit = widget.coinType.amountsUnit(ref: ref, symbolModel: _symbolM);
    return "$amountsText $unit";
  }

  // 仓位保证金
  String get _oldPositionMargin {
    var cost = _position?.isolatedMargin;
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: widget.coinType, symbolM: _symbolM);
    cost = cost?.toDecimalString(minDigits: maxF, scale: maxF, mode: MSXRoundingMode.floor) ?? "--";
    final unit = _symbolM.coinUnit;
    return "$cost $unit";
  }

  String get _newPositionMargin {
    var cost = _position?.isolatedMargin;
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: widget.coinType, symbolM: _symbolM);
    cost = cost?.toDecimalString(minDigits: maxF, scale: maxF, mode: MSXRoundingMode.floor) ?? "--";
    final unit = _symbolM.coinUnit;
    return "$cost $unit";
  }

  // 强平价格
  String _getForcePrice() {
    if (_position == null) return "--";
    final p = _position!;
    String forcePrice = MSXFuturesPositionMath(coinType: widget.coinType, position: p).mathForcePrice();
    if (forcePrice.contains("--")) {
      return "--";
    }
    final unit = _symbolM.priceUnit;
    return "$forcePrice $unit";
  }

  // 可手动减少保证金
  String _canReducedMargins(int lever) {
    if (_position == null) return "--";
    final p = _position!;
    if (p.isCrossed) return "--";

    var res = MSXFuturesPositionMath(coinType: widget.coinType, position: p).mathIsolatedCanReducedMargins();
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: widget.coinType, symbolM: _symbolM);
    res = res.toDecimalString(minDigits: maxF, scale: maxF, mode: MSXRoundingMode.floor) ?? "--";
    final unit = _symbolM.coinUnit;
    return "$res $unit";
  }

  // 加载数据
  void _loadData() {
    int lever = _position == null ? _symbolM.initLeverage : _position!.leverage;
    final symbolLeverList = _leverList ?? MSXFuturesDataCenter.getLeverList(coinType: widget.coinType, symbol: _symbolM.symbol);
    if (symbolLeverList.isNotEmpty) {
      final maxLever = symbolLeverList.map((e) => e.maxLeverage.toInt()).toList().max;
      if (maxLever > 0) {
        lever = min(lever, maxLever);
      }
    }

    _leverValue = lever.decimal;
    _oldLever = lever;
    _currentLeverMaxOpen = _getCurrentLeverMaxOpenNominal();
    final positionType = _position == null ? _symbolM.initPositionType : _position!.positionType;
    final leverType = positionType == "CROSSED" ? MSXLeverageType.CROSS : MSXLeverageType.ISOLATED;
    _fromLeverType = leverType;
    Future.delayed(const Duration(milliseconds: 100)).then((value) {
      ref.read(leverTypeProvider.notifier).state = leverType;
    });
  }

  /// 交易对的杠杆分层
  void _fetchSymbolLeverList(String symbol) {
    MSXFuturesRepository(type: widget.coinType).symbolLeverBracket(symbol: symbol).then((value) {
      _leverList = value.leverageBrackets;
      _loadData();
      _handleMaxLever();
      setState(() {
      });
    });
  }

  // 最大杠杆倍数
  void _handleMaxLever() {
    Decimal max;
    final leverList = _leverList ?? MSXFuturesDataCenter.getLeverList(coinType: widget.coinType, symbol: _symbolM.symbol);
    if (leverList.isEmpty) {
      _maxLever = _symbolM.initLeverage.decimal;
      return;
    }
    if (_position != null && _position!.positionSize.decimal > 0.decimal) {
      // 持仓价值所在档位的最大杠杆倍数
      final pValue =
          _position!.positionValue(isUBased: widget.coinType.isUBased, par: _symbolM.contractSize.toString());
      var list = leverList.where((e) => pValue.decimal <= e.maxNominalValue.decimal).toList();
      list.sort((a, b) => a.maxNominalValue.decimal.compareTo(b.maxNominalValue.decimal));
      if (list.isEmpty) {
        max = leverList.first.maxLeverage.decimal;
      } else {
        max = list.first.maxLeverage.decimal;
      }
      final pLever = _position!.leverage.decimal;
      max = MSXDecimalEx.max(max, pLever);
      max = MSXDecimalEx.max(max, _symbolM.initLeverage.decimal);
    } else {
      max = leverList.first.maxLeverage.decimal;
      max = MSXDecimalEx.max(max, _symbolM.initLeverage.decimal);
    }
    // 最大杠杆倍数
    final maxLever = leverList.map((e) => e.maxLeverage.toInt()).toList().max;
    if (maxLever > 0) {
      max = MSXDecimalEx.min(max, maxLever.decimal);
    }
    _maxLever = max;
  }

  // 获取当前杠杆最大可开名义价值
  String _getCurrentLeverMaxOpenNominal() {
    // maintMarginRate = levers.filter{$0.maxLeverage.toInt() >= lev }.sorted {
    //         return $0.maxNominalValue.toInt() < $1.maxNominalValue.toInt()
    //     }.last?.maxNominalValue.toDouble() ?? 0
    final leverList = _leverList ?? MSXFuturesDataCenter.getLeverList(coinType: widget.coinType, symbol: _symbolM.symbol);
    var list = leverList.where((e) => _leverValue <= e.maxLeverage.decimal).toList();
    list.sort((a, b) => a.maxNominalValue.decimal.compareTo(b.maxNominalValue.decimal));
    final maxNominalValue = list.isEmpty ? "--" : list.last.maxNominalValue;
    return maxNominalValue.toDecimalString() ?? "--";
  }

  // 调整杠杆接口
  void _fetchUpdate() async {
    final symbol = _symbolM.symbol;
    final side = _longShortType.value;
    final newLeverType = ref.read(leverTypeProvider);
    if (_fromLeverType != newLeverType) {
      if (widget.coinType.unifiedFuturesPeer != null && _cannotModifyTabType) {
        XCMToast.warning(context.l10n().futures_cannot_modify_ptype);
        return;
      }
      final pType = newLeverType == MSXLeverageType.CROSS ? "CROSSED" : "ISOLATED";
      await MSXFuturesRepository(type: widget.coinType).updatePositionType(
        symbol: symbol,
        positionSide: side,
        positionType: pType,
      );
    }
    await MSXFuturesRepository(type: widget.coinType).updatePositionLever(
      symbol: symbol,
      positionSide: side,
      leverage: _leverValue.toBigInt().toString(),
    );
    if (!mounted) {
      return;
    }
    final pType = newLeverType == MSXLeverageType.CROSS ? "CROSSED" : "ISOLATED";
    final positionType = _fromLeverType == newLeverType ? null : pType;
    final leverage = _leverValue.toBigInt().toInt();
    final notifier = ref.read(futuresStateProvider(type: widget.coinType).notifier);
    notifier.applyLeverageChange(
      symbol: symbol,
      leverage: leverage,
      positionSide: side,
      positionType: positionType,
    );
    notifier.refreshPositions(
      () => MSXFuturesRepository(type: widget.coinType).allPositionList(),
    ).then((applied) {
      if (!applied) return;
      notifier.applyLeverageChange(
        symbol: symbol,
        leverage: leverage,
        positionSide: side,
        positionType: positionType,
      );
    });
    XCMToast.success(context.l10n().adjust_lever_success);

    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _loadData();
    _handleMaxLever();
    _fetchSymbolLeverList(_symbolM.symbol);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: Text(context.l10n().futures_lever)),
        body: GestureDetector(
          child: _body(),
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          onPanDown: (_) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
        ));
  }

  Widget _body() {
    return SingleChildScrollView(
        child: Container(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        _tabWidget(context),
        Container(
          margin: const EdgeInsets.fromLTRB(0, 16, 0, 0),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: context.cvColors().main,
                width: 1,
              )),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _longShortType.isLong
                      ? context.l10n().futures_position_long
                      : context.l10n().futures_position_short, // "多仓",
                  style: context.h6().copyWith(
                      color: _longShortType.isLong ? context.cvColors().positive : context.cvColors().negative),
                ),
              ),
              _inputWidget(),
              _sliderWidget(),
            ],
          ),
        ),
        Visibility(visible: (_position?.positionSize.decimal ?? 0.decimal) > 0.decimal, child: _tableWidget()),
        Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(8),
          color: context.cvColors().mainA20,
          child: Text(
            "${context.l10n().futures_adjust_lever_tip1}\n${context.l10n().futures_adjust_lever_tip2.format([_currentLeverMaxOpen, _symbolM.coinUnit])}",
            style: context.h5().copyWith(color: context.cvColors().textFirst),
          ),
        ),
        InkWell(
          onTap: () {
            EasyDebounce.debounce("adjust-lever", const Duration(milliseconds: 500), () {
              _fetchUpdate();
            });
          },
          child: Container(
            height: 48,
            margin: const EdgeInsets.fromLTRB(0, 38, 0, 50),
            decoration: BoxDecoration(color: context.cvColors().bgInversePrimary, borderRadius: BorderRadius.circular(24)),
            child: Center(
              child: Text(
                context.l10n().confirm,
                style: context.cvColors().textInverseMain.s16W500,
              ),
            ),
          ),
        )
      ]),
    ));
  }

  /// 逐仓&全仓
  Widget _tabWidget(BuildContext context) {
    final WidgetRef ref = context as WidgetRef;
    final side = ref.watch(leverTypeProvider);
    Color longBgColor;
    Color longTitleColor;
    Color shortBgColor;
    Color shortTitleColor;
    if (side == MSXLeverageType.ISOLATED) {
      longBgColor = context.cvColors().green;
      longTitleColor = context.cvColors().textSecond;
      shortBgColor = context.cvColors().inputBackground;
      shortTitleColor = context.cvColors().textSecond;
    } else {
      longBgColor = context.cvColors().inputBackground;
      longTitleColor = context.cvColors().textSecond;
      shortBgColor = context.cvColors().green;
      shortTitleColor = context.cvColors().textSecond;
    }
    return Row(
      children: [
        Expanded(
            child: InkWell(
          onTap: () {
            if (_fromLeverType != MSXLeverageType.ISOLATED && _cannotModifyTabType) {
              XCMToast.warning(context.l10n().futures_cannot_modify_ptype);
              return;
            }
            ref.read(leverTypeProvider.notifier).state = MSXLeverageType.ISOLATED;
          },
          child: Container(
            height: 36,
            decoration: BoxDecoration(
                color: longBgColor, borderRadius: const BorderRadius.horizontal(left: Radius.circular(4))),
            child: Center(
              child: Text(
                context.l10n().futures_isolated,
                style: context.h3().copyWith(color: longTitleColor),
              ),
            ),
          ),
        )),
        Expanded(
            child: InkWell(
          onTap: () {
            if (_fromLeverType != MSXLeverageType.CROSS && _cannotModifyTabType) {
              XCMToast.warning(context.l10n().futures_cannot_modify_ptype);
              return;
            }
            ref.read(leverTypeProvider.notifier).state = MSXLeverageType.CROSS;
          },
          child: Container(
            height: 36,
            decoration: BoxDecoration(
                color: shortBgColor, borderRadius: const BorderRadius.horizontal(right: Radius.circular(4))),
            child: Center(
              child: Text(
                context.l10n().full_warehouse,
                style: context.h3().copyWith(color: shortTitleColor),
              ),
            ),
          ),
        ))
      ],
    );
  }

  Widget _inputWidget() {
    final border = OutlineInputBorder(borderSide: BorderSide(color: context.cvColors().blackWhiteA8, width: 1));
    return Container(
      height: 40,
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: TextField(
        readOnly: true,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.bottom,
        decoration: InputDecoration(
          // isCollapsed: true,
          alignLabelWithHint: true,
          hintText: "${_leverValue}X",
          hintStyle: context.h2().copyWith(color: context.cvColors().textFirst),
          prefixIcon: InkWell(
            onTap: () {
              final leverValue = MSXDecimalEx.max(1.decimal, _leverValue - 1.decimal);
              _updateLeverValue(leverValue: leverValue);
            },
            child: Container(
              // color: Colors.red,
              alignment: Alignment.center,
              child: Text(
                "-",
                style: context.h3().copyWith(color: context.cvColors().textFirst),
              ),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(maxWidth: 30),
          suffixIconConstraints: const BoxConstraints(maxWidth: 30),
          suffixIcon: InkWell(
            onTap: () {
              final leverValue = MSXDecimalEx.min(_maxLever, _leverValue + 1.decimal);
              _updateLeverValue(leverValue: leverValue);
            },
            child: Container(
              // color: Colors.red,
              alignment: Alignment.center,
              child: Text(
                "+",
                style: context.h3().copyWith(color: context.cvColors().textFirst),
              ),
            ),
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          disabledBorder: border,
        ),
      ),
    );
  }

  Widget _sliderWidget() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SliderTheme(
        data: getFuturesSliderThemeData(context).copyWith(showValueIndicator: ShowValueIndicator.never),
        child: Slider(
            value: min(_leverValue.toDouble(), _maxLever.toDouble()),
            min: 0,
            max: _maxLever.toDouble(),
            // divisions: int.tryParse((_maxLever - 1.decimal).toString()),
            label: "$_leverValue",
            activeColor: context.cvColors().main,
            onChanged: (value) {
              final leverValue = MSXDecimalEx.max(1.decimal, value.toInt().decimal);
              _updateLeverValue(leverValue: leverValue);
            }),
      ),
    );
  }

  Widget _tableWidget() {
    final borderColor = context.cvColors().blackWhiteA8;
    return Container(
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          border: Border.all(
            color: context.cvColors().blackWhiteA8,
            width: 1,
          )),
      child: Column(children: [
        SizedBox(
          height: 40,
          child: Row(
            children: [
              _tableHederItemWidget(""),
              Container(
                width: 1,
                color: borderColor,
              ),
              _tableHederItemWidget(context.l10n().futures_before_modify),
              Container(
                width: 1,
                color: borderColor,
              ),
              _tableHederItemWidget(context.l10n().futures_after_modify),
            ],
          ),
        ),
        Container(
          height: 1,
          color: borderColor,
        ),
        _tableRowWidget(context.l10n().flutter_margin, "$_oldLever", "${_leverValue.toBigInt()}"),
        Container(
          height: 1,
          color: borderColor,
        ),
        _tableRowWidget(context.l10n().futures_start_margin_rate, _oldStartMargins, _newStartMargins),
        Container(
          height: 1,
          color: borderColor,
        ),
        _tableRowWidget(context.l10n().jc_entry_price, _entryPriceText, _entryPriceText),
        Container(
          height: 1,
          color: borderColor,
        ),
        _tableRowWidget(context.l10n().futures_size, _amountsText, _amountsText),
        Container(
          height: 1,
          color: borderColor,
        ),
        _tableRowWidget(context.l10n().futures_position_margins, _oldPositionMargin, _newPositionMargin),
        Container(
          height: 1,
          color: borderColor,
        ),
        _tableRowWidget(context.l10n().futures_liq_price, _getForcePrice(), _getForcePrice()),
        Container(
          height: 1,
          color: borderColor,
        ),
        _tableRowWidget(context.l10n().futures_can_reduce_margins, _canReducedMargins(_oldLever),
            _canReducedMargins(_leverValue.toString().toInt())),
      ]),
    );
  }

  Widget _tableHederItemWidget(String title) {
    return Expanded(
      child: Container(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
          alignment: Alignment.centerLeft,
          color: context.cvColors().bgSecond,
          // decoration: BoxDecoration(
          //   color: Colors.purple.withAlpha(60),
          //   borderRadius: BorderRadius.circular(0),
          //   border: Border.all(
          //     color: context.cvColors().blackWhiteA20,
          //     width: 1,
          //   )),
          child: Text(title)),
    );
  }

  Widget _tableRowWidget(String title, String oldText, String newText) {
    final borderColor = context.cvColors().blackWhiteA8;
    final newColor = (newText == oldText) ? context.cvColors().textFirst : context.cvColors().green;
    return SizedBox(
        height: 40,
        child: Row(children: [
          Expanded(
              child: Container(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
            alignment: Alignment.centerLeft,
            child: Text(title),
          )),
          Container(
            width: 1,
            color: borderColor,
          ),
          Expanded(
              child: Container(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
            alignment: Alignment.centerLeft,
            child: Text(oldText),
          )),
          Container(
            width: 1,
            color: borderColor,
          ),
          Expanded(
              child: Container(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
            alignment: Alignment.centerLeft,
            child: Text(
              newText,
              style: TextStyle(color: newColor),
            ),
          )),
        ]));
  }

  /// 更新最大值
  void _updateLeverValue({
    required Decimal leverValue
  }) {
    setState(() {
      _leverValue = leverValue >= _maxLever ? _maxLever : leverValue;
      _currentLeverMaxOpen = _getCurrentLeverMaxOpenNominal();
    });
  }
}
