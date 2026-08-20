import 'package:flutter/gestures.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';

/// 保证金模式弹窗
Future showFuturesAdjustLeverDialog(
  BuildContext context, {
  required MSXFuturesAdjustLeverDialog dialog,
}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return dialog;
      });
}

class MSXFuturesAdjustLeverDialog extends ConsumerStatefulWidget {
  const MSXFuturesAdjustLeverDialog({
    super.key,
    required this.coinType,
    required this.longShortType,
    required this.symbolM,
    this.positionM,
    this.isSimpleMode = false,
    this.isShowMarginType = false,
  });
  final MSXKlineMarketType coinType;
  final MSXLongShortDirection longShortType;
  final MSXFuturesSymbolModel symbolM; // 交易对的配置
  final MSXFuturesPositionModel? positionM; // 对应仓位
  final bool isSimpleMode; //是否为杠杆简约模式
  final bool isShowMarginType; // 是否显示保证金模式

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesAdjustLeverDialogState();
}

class MSX_FuturesAdjustLeverDialogState extends ConsumerState<MSXFuturesAdjustLeverDialog> {
  final _leverController = TextEditingController();
  Decimal _oldLever = 20.decimal; // 调整前的杠杆倍数
  Decimal _newLever = 20.decimal; // 调整后的杠杆倍数
  Decimal _maxLever = 20.decimal;

  bool _oldIsCross = true; // 调整前是否为全仓
  bool _isSelectedCross = true; // 调整后是否为全仓

  List<MSXFuturesLeverageModel> _leverList = [];

  final _inputFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _initSymbolLeverList(widget.symbolM.symbol);
    _inputFocusNode.addListener(() {
      if (_inputFocusNode.hasFocus &&
          _leverController.selection.extent.offset == _leverController.text.length) {
        _leverController.selection =
            TextSelection.fromPosition(TextPosition(offset: _leverController.text.length - 1));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  /// 交易对的杠杆分层
  void _initSymbolLeverList(String symbol) {
    // 首先查询是否有数据
    final leverList = MSXFuturesDataCenter.getLeverList(coinType: widget.coinType, symbol: symbol);
    if (leverList.isNotEmpty) {
      _leverList = leverList;
      _initData();
      return;
    }
    // 没有数据先请求单个 symbol 的 leverList 显示UI，再请求所有的 leverList 缓存
    MSXFuturesRepository(type: widget.coinType).symbolLeverBracket(symbol: symbol).then((value) {
      _leverList = value.leverageBrackets;
      _initData();
      setState(() {});
      MSXFuturesRepository(type: widget.coinType).allSymbolLeverList().then((value) {
        if (value.isNotEmpty) {
          ref.read(futuresStateProvider(type: widget.coinType).notifier).updateAllLeverList(value);
        }
      });
    });
  }

  void _initData() {
    final leverList = _leverList;
    if (leverList.isNotEmpty) {
      // 最大杠杆倍数
      final maxLever = leverList.map((e) => e.maxLeverage.decimal.toDouble()).toList().max;
      if (maxLever > 0) {
        _maxLever = maxLever.decimal;
      }
    }

    _oldIsCross = _getLeverType(widget.longShortType) == MSXLeverageType.CROSS;
    _isSelectedCross = _oldIsCross;
    _oldLever = _getLeverage();
    _newLever = _oldLever;
    _leverController.text = "${_newLever}x";
  }

  // 是否可以切换仓位类型
  bool _isHavePositionOrEntrust() {
    final symbol = widget.symbolM.symbol;
    return MSXFuturesDataCenter.isHavePositionOrEntrust(
      coinType: widget.coinType,
      longshortType: widget.longShortType,
      symbol: symbol,
    );
  }

  // 获取多空杠杆类型(传多空类型)
  MSXLeverageType _getLeverType(MSXLongShortDirection longshortType) {
    var position = widget.positionM;
    if (position?.positionType.isEmpty == true) {
      position = null;
    }
    String? positionType = position?.positionType;
    // 简约模式优先取持仓数据对应的类型，没有则获取杠杠模式的数据
    if (widget.isSimpleMode) {
      positionType ??= ref.read(leverModelProvider).positionType;
    }
    // 没有持仓数据，显示初始仓位类型
    positionType ??= widget.symbolM.initPositionType;
    final leverType = positionType == "CROSSED" ? MSXLeverageType.CROSS : MSXLeverageType.ISOLATED;
    return leverType;
  }

  // 获取杠杆倍数(传多空类型)
  Decimal _getLeverage() {
    final position = widget.positionM;
    final symbolM = widget.symbolM;

    int initLever = symbolM.initLeverage;
    final leverList = _leverList;
    if (leverList.isNotEmpty) {
      // 最大杠杆倍数
      final maxLever = leverList.map((e) => e.maxLeverage.decimal.toDouble()).toList().max;
      if (maxLever > 0 && initLever > maxLever) {
        initLever = maxLever.toInt();
      }
    }
    final lever =
        (position == null || position.positionType.isEmpty) ? initLever : position.leverage;
    return lever.decimal;
  }

  void _fetchUpdate() async {
    EasyLoading.show();
    Future.wait([_fetchUpdateMarginType(), _fetchUpdateLeverage()]).then((value) {
      EasyLoading.dismiss();
      // ref.invalidate(getHttpPositionsProvoider);
      // ref.read(getHttpPositionsProvoider.notifier).update((state) => true);
      context.pop();
    });
  }

  Future<void> _fetchUpdateMarginType() async {
    if (_oldIsCross == _isSelectedCross) {
      return Future.value();
    }
    final symbol = widget.symbolM.symbol;
    final pType = _isSelectedCross ? "CROSSED" : "ISOLATED";
    MSXUserBehaviorTracker()
        .trackButtonClick('合约逐仓仓位调整保证金确认按钮点击', screenName: '修改保证金弹框页面', extraData: {
      'symbol': symbol,
      'positionSide': widget.longShortType.value,
      'leverage': _newLever.toString(),
      'positionType': pType,
    });
    MSXEventsTrackUtil.track(futuresMarginModeSwitchClick, properties: {
      'from_mode': _oldIsCross ? "CROSSED" : "ISOLATED",
      'to_mode': pType,
      'symbol': symbol,
      'contract_type': widget.coinType.eventTrackType,
    });
    EasyLoading.show();
    final res = await MSXFuturesRepository(type: widget.coinType).updatePositionType(
      symbol: symbol,
      positionSide: widget.longShortType.value,
      positionType: pType,
      isAllSymbol: false,
    );
  }

  Future<void> _fetchUpdateLeverage() async {
    // if (_oldLever == _newLever) {
    //   return Future.value();
    // }
    final symbol = widget.symbolM.symbol;
    var positionSide = widget.longShortType.value;

    MSXUserBehaviorTracker().trackButtonClick('调整杠杆弹框确认按钮点击', screenName: '调整杠杆弹框', extraData: {
      'symbol': symbol,
      'positionSide': positionSide,
      'leverage': _newLever.toString()
    });

    MSXEventsTrackUtil.track(futuresLeverageChangeClick, properties: {
      'from_leverage': _oldLever.toString(),
      'to_leverage': _newLever.toString(),
      'symbol': symbol,
      'contract_type': widget.coinType.eventTrackType,
    });

    final res = await MSXFuturesRepository(type: widget.coinType).updatePositionLever(
        symbol: symbol, positionSide: positionSide, leverage: _newLever.toString());
  }

  void _updateLeverValue({required Decimal lever}) {
    final minLever = 1.decimal;
    final maxLever = _maxLever;
    Decimal res = lever;
    if (lever < minLever) {
      res = minLever;
    } else if (lever > maxLever) {
      res = maxLever;
    }
    _leverController.text = "${res}x";
    if (_inputFocusNode.hasFocus &&
        _leverController.selection.extent.offset == _leverController.text.length) {
      _leverController.selection =
          TextSelection.fromPosition(TextPosition(offset: _leverController.text.length - 1));
    }
    setState(() {
      _newLever = res;
    });
  }

  Widget _body() {
    return SafeArea(
      maintainBottomViewPadding: true,
      child: GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: Container(
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          padding: EdgeInsets.only(
            bottom: kJCScreenUtil.sheetBottomPadding + MSXJCScreenUtil.getKeyboardH(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _topWidget(),
              const SizedBox(
                height: 16,
              ),
              _centerWidget(),
              _bottomButtonWidget(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topWidget() {
    return Container(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: MSXCommonDialogHeaderWidget(
          title: context.l10n().futures_lever,
          isShowCloseBtn: false,
          titleOnLeft: true,
        ));
  }

  Widget _centerWidget() {
    var list = _leverList.where((e) => _newLever <= e.maxLeverage.decimal).toList();
    list.sort((a, b) => Decimal.parse(a.maxLeverage).compareTo(Decimal.parse(b.maxLeverage)));

    final maxNominal = list.firstOrNull?.maxNominalValue.decimal ?? 0.decimal;
    final maxNominalText = maxNominal.toDouble().toDecimalString();
    final coinUnit = widget.symbolM.coinUnit;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buttonsWidget(),
          if (widget.isShowMarginType) const SizedBox(height: 20),
          _numberInputWidget(),
          const SizedBox(height: 16),
          _sliderWidget(),
          const SizedBox(height: 16),
          Text(
            "${context.l10n().futures_adjust_lever_desc1}: $maxNominalText $coinUnit",
            style: context.cvColors().textFirst.s12W400,
          ),
          const SizedBox(height: 20),
          _tipsWidget(),
        ],
      ),
    );
  }

  /// 全仓&逐仓
  Widget _buttonsWidget() {
    // 简约模式不显示
    if (widget.isShowMarginType == false) {
      return Container();
    }
    return Row(
      children: [
        _buttonItem(isCross: true, isSelected: _isSelectedCross),
        const SizedBox(width: 16),
        _buttonItem(isCross: false, isSelected: !_isSelectedCross),
      ],
    );
  }

  Widget _buttonItem({
    required bool isCross,
    required bool isSelected,
  }) {
    return Flexible(
      child: Stack(
        children: [
          InkWell(
            onTap: () {
              if (_isHavePositionOrEntrust()) {
                XCMToast.warning(context.l10n().futures_cannot_modify_ptype);
                return;
              }
              setState(() {
                _isSelectedCross = isCross;
              });
            },
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius: BorderRadius.circular(8),
                border: !isSelected
                    ? Border.fromBorderSide(
                        BorderSide(color: context.cvColors().borderStrong, width: 1))
                    : Border.fromBorderSide(
                        BorderSide(color: context.cvColors().borderInput, width: 1)),
              ),
              child: Center(
                child: Text(
                  isCross ? context.l10n().full_warehouse : context.l10n().futures_isolated,
                  style: context.cvColors().textFirst.s12W600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 请输入金额
  Widget _numberInputWidget() {
    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 0, right: 0),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              //执行减法操作
              _updateLeverValue(lever: _newLever - 1.decimal);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxSpotAmountPlus, noDark: true),
                width: MSXUIConstants.px_16,
                height: MSXUIConstants.px_16,
                colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          ),
          Expanded(
              child: TextField(
            controller: _leverController,
            enabled: true,
            focusNode: _inputFocusNode,
            textAlign: TextAlign.center,
            style: context
                .font14()
                .copyWith(fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
            scrollPadding: EdgeInsets.zero,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            minLines: 1,
            decoration: const InputDecoration(
              // hintText: context.l10n().input_money,
              // hintStyle: context.h8().copyWith(color: context.cvColors().textPrompt),
              isCollapsed: true,
              border: InputBorder.none,
            ),
            inputFormatters: [
              MSXNumberTextInputFormatter(decimalDigits: 0),
            ],
            onChanged: (text) {
              _updateLeverValue(lever: text.decimal);
            },
          )),
          InkWell(
            onTap: () {
              //执行加法操作
              _updateLeverValue(lever: _newLever + 1.decimal);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxSpotAmountMinus, noDark: true),
                width: MSXUIConstants.px_16,
                height: MSXUIConstants.px_16,
                colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _sliderWidget() {
    return Stack(
      children: [
        MSXFuturesLeverSliderWidget(
          key: ValueKey(_maxLever),
          maxLever: _maxLever.toBigInt().toInt(),
          currentLever: _newLever.toBigInt().toInt(),
          valueChanged: (lever) {
            _updateLeverValue(lever: lever.decimal);
          },
        ),
        // Positioned(
        //   top: 0,
        //   bottom: 0,
        //   left: 0,
        //   right: 0,
        //   child: Offstage(
        //     offstage: _leverList.isNotEmpty,
        //     child: Container(color: context.cvColors().bgFirst),
        //   ),
        // ),
      ],
    );
  }

  Widget _tipsWidget() {
    return Container(
      padding: const EdgeInsets.only(left: 0, right: 0, top: 8, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                style: context.cvColors().textFirst.s12W400.copyWith(height: 1.6),
                children: [
                  TextSpan(
                    text: context.l10n().futures_adjust_lever_tips.format(["[10x]"]),
                  ),
                  TextSpan(
                    text: context.l10n().jc_here,
                    style: context
                        .cvColors()
                        .main
                        .s12W400
                        .copyWith(decoration: TextDecoration.underline),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        // 点击这里跳转到合约信息-风险限额Tab下
                        context.push(MSXJCFuturesRouters.inforsPage(
                            coinType: widget.coinType, symbol: widget.symbolM.symbol, index: "4"));
                      },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomButtonWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 20, left: 16, right: 16),
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () {
                _fetchUpdate();
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: context.cvColors().main,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(
                  context.l10n().confirm,
                  style: context.cvColors().black.s16W500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
