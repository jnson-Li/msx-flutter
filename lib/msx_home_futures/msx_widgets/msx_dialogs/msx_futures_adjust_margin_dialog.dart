import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_margin_adjustment.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';

/// 调整保证金弹框
void showAdjustMarginBottomSheet(
  BuildContext context, {
  required MSXKlineMarketType coinType,
  required MSXFuturesPositionModel positionModel,
  required MSXFuturesSymbolModel symbolM,
}) {
  MSXUserBehaviorTracker().trackPageView('调整保证金弹框', isDialog: true, extraData: {
    'symbol': positionModel.symbol,
    'leverage': positionModel.leverage,
    'positionSide': positionModel.positionSide,
    'positionType': positionModel.positionType,
  });
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXJCFuturesAdjustMarginDialog(
          coinType: coinType,
          positionModel: positionModel,
          symbolM: symbolM,
        );
      });
}

class MSXJCFuturesAdjustMarginDialog extends ConsumerStatefulWidget {
  const MSXJCFuturesAdjustMarginDialog({
    super.key,
    required this.coinType,
    required this.positionModel,
    required this.symbolM,
  });

  ///
  final MSXKlineMarketType coinType;

  ///
  final MSXFuturesPositionModel positionModel;

  ///
  final MSXFuturesSymbolModel symbolM;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXJCFuturesAdjustMarginDialogState();
}

class MSXJCFuturesAdjustMarginDialogState extends ConsumerState<MSXJCFuturesAdjustMarginDialog>
    with SingleTickerProviderStateMixin {
  ///
  MSXKlineMarketType get _coinType => widget.coinType;

  ///
  MSXFuturesSymbolModel get _symbolM {
    return widget.symbolM;
  }

  /// 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  ///
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }

  late MSXFuturesPositionModel _positionModel;

  MSXFuturesPositionMath get _positionMath {
    return MSXFuturesPositionMath(coinType: _coinType, position: _positionModel);
  }

  ///
  final GlobalKey<MSXJCDiamondNodeSlisderState> _slisderStateKey = GlobalKey();

  /// 标签控制器
  late TabController _tabController;

  /// 增加保证金和减少保证金类型
  late MSXJCAdjustMargin _adjustMargin = MSXJCAdjustMargin.addMargin;

  /// 数量
  late TextEditingController _countController;
  final _countFocusNode = FocusNode();

  // 滑条的值
  int _sliderValue = 0;

  bool get _isAdding => _adjustMargin == MSXJCAdjustMargin.addMargin;

  /// 减少保证金上限是否使用“逐仓可划转”新公式（标记价口径，仅 U 本位/RWA U 本位）。
  /// 联调发现问题时改为 false，即可恢复旧的 mathIsolatedCanReducedMargins 逻辑。
  static const bool _useTransferableFormula = true;

  MSXFuturesMarginAdjustment _readAdjustment() {
    final maximum = _isAdding
        ? MSXFuturesDataCenter.tryGetRealAvailableBalanceValue(
            coinType: _coinType, symbolM: _symbolM)
        : msxMoneyDecimal(_useTransferableFormula && _symbolM.isUBased
            ? _positionMath.mathIsolatedTransferableMargins()
            : _positionMath.mathIsolatedCanReducedMargins(isMinPNL: true));
    return MSXFuturesMarginAdjustment(
        maximum: maximum, precision: _symbolM.coinPrecision);
  }

  void _initData() {
    _countController = TextEditingController();
    _countController.addListener(() {
      _textFieldOnChanged(_countController.text);
    });
    _tabController = TabController(length: 2, vsync: this);
    _countFocusNode.addListener(() {
      if (_countFocusNode.hasFocus == true && _sliderValue > 0) {
        _countController.text = "";
        _sliderValue = 0;
        _slisderStateKey.currentState?.updateValue(0);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _positionModel = widget.positionModel;
    _initData();
    _getUserBalance();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _countController.dispose();
    _countFocusNode.dispose();
    super.dispose();
  }

  /// 数据初始化
  void _getUserBalance() async {
    final balanceModelList =
        kGlobalRef.read(futuresStateProvider(type: _coinType)).balanceModelList;
    if (balanceModelList.isEmpty) {
      final value = await _apiServer.allBanlanceList();
      if (mounted) _stateNotifier.updateBalanceModelList(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allPositionList),
        (previous, next) {
      final m = _positionModel;
      final target = next.firstWhereOrNull((e) =>
          e.symbol == m.symbol &&
          e.positionSide == m.positionSide &&
          e.positionSize.decimal > 0.decimal);
      if (target != null) {
        _positionModel = target;
        setState(() {});
      }
    });
    final stateProvider = futuresStateProvider(type: _coinType);
    ref.watch(stateProvider.select((state) => state.allLeverList));
    ref.watch(stateProvider.select((state) => state.allCoinTickersMap));
    ref.watch(stateProvider.select((state) => state.allMarkPriceMap));
    ref.watch(stateProvider.select((state) => state.balanceModelList));
    ref.watch(stateProvider.select((state) => state.balanceM));
    final adjustment = _readAdjustment();
    final newMargin = adjustment.marginAfterAdjustment(
      input: _countController.text,
      currentMargin: _positionModel.isolatedMargin,
      isAdding: _isAdding,
    );
    var liqPrice = newMargin == null
        ? '--'
        : _positionMath.mathForcePrice(margins: newMargin);
    if (liqPrice.startsWith('-') && liqPrice != '--') {
      liqPrice = Decimal.zero.formatString(digits: _symbolM.pricePrecision);
    }
    final liqPriceText = "$liqPrice ${_symbolM.priceUnit}";

    final margin = _positionModel.isolatedMargin.decimal
        .formatString(digits: _symbolM.coinPrecision, mode: MSXRoundingMode.ceil);

    final marginValue = "$margin ${_symbolM.buySymble}";

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            /// this.left, this.top, this.right, this.bottom
            padding: EdgeInsets.fromLTRB(
                16, 0, 16, kJCScreenUtil.sheetBottomPadding + MSXJCScreenUtil.getKeyboardH(context)),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _titleWidget(),
                const SizedBox(
                  height: 16,
                ),
                Row(
                  children: [
                    Text(
                      _positionModel.singleShowName(context),
                      style: context.cvColors().textFirst.s14W600,
                    ),
                    Container(
                      margin: const EdgeInsets.only(
                        left: 4,
                      ),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgSecond,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Text(
                        _positionModel.futureType(context) ?? "",
                        style: context.cvColors().textFirst.s10W500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 16,
                ),
                _getTabBarButtons(),

                /// 输入框
                _numberInputWidget(),

                const SizedBox(
                  height: 4,
                ),

                /// 滑竿
                _customSlider(),

                /// 当前仓位保证金
                _getTitleValueWidget(4, context.l10n().futures_current_position_margin,
                    value: marginValue),

                /// 最大可增加 _adjustMargin 最大可减少
                _maxAddOrSubWidget(adjustment),

                /// 调整后参考强平价
                _getTitleValueWidget(
                    4,
                    _adjustMargin == MSXJCAdjustMargin.addMargin
                        ? context.l10n().futures_lip_price_arfter_increase
                        : context.l10n().futures_lip_price_arfter_decrease,
                    value: liqPriceText),

                _bottomButtonWidget(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 最大可增加 _adjustMargin 最大可减少
  Widget _maxAddOrSubWidget(MSXFuturesMarginAdjustment adjustment) {
    final addOrSubFormat = adjustment.maximum == null
        ? '--'
        : adjustment.limit.formatString(digits: adjustment.precision);
    final addOrSubText = "$addOrSubFormat ${_symbolM.buySymble}";

    final maxTitle = _adjustMargin == MSXJCAdjustMargin.addMargin
        ? context.l10n().futures_max_increase
        : context.l10n().futures_max_decrease;

    return Consumer(
      builder: (context, ref, child) {
        return _getTitleValueWidget(32, maxTitle, value: addOrSubText);
      },
    );
  }

  /// 标题
  Widget _titleWidget() {
    return MSXCommonDialogHeaderWidget(
      title: context.l10n().futures_set_margin,
      isShowCloseBtn: false,
      titleOnLeft: true,
    );
  }

  ///
  Widget _getTabBarButtons() {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(50)),
        color: context.cvColors().bgSecond,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          Flexible(
            flex: 1,
            child: InkWell(
              onTap: () {
                const thisAdjustMargin = MSXJCAdjustMargin.addMargin;
                if (_adjustMargin != thisAdjustMargin) {
                  setState(() {
                    _adjustMargin = thisAdjustMargin;
                  });
                  _slisderStateKey.currentState?.updateValue(0);
                  _updateTextPosition("");
                }
              },
              child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: _adjustMargin == MSXJCAdjustMargin.addMargin
                      ? BoxDecoration(
                          color: context.cvColors().bgFirst,
                          borderRadius: BorderRadius.circular(50),
                        )
                      : null,
                  child: Center(
                    child: Text(
                      context.l10n().futures_add_margin,
                      style: (_adjustMargin == MSXJCAdjustMargin.addMargin
                              ? context.cvColors().textFirst
                              : context.cvColors().textThird)
                          .s14W500,
                    ),
                  )),
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          Flexible(
            flex: 1,
            child: InkWell(
              onTap: () {
                const thisAdjustMargin = MSXJCAdjustMargin.reduceMargin;
                if (_adjustMargin != thisAdjustMargin) {
                  setState(() {
                    _adjustMargin = thisAdjustMargin;
                  });
                  _slisderStateKey.currentState?.updateValue(0);
                  _updateTextPosition("");
                }
              },
              child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: _adjustMargin == MSXJCAdjustMargin.reduceMargin
                      ? BoxDecoration(
                          color: context.cvColors().bgFirst,
                          borderRadius: BorderRadius.circular(50),
                        )
                      : null,
                  child: Center(
                    child: Text(
                      context.l10n().futures_reduce_margin,
                      style: (_adjustMargin == MSXJCAdjustMargin.reduceMargin
                              ? context.cvColors().textFirst
                              : context.cvColors().textThird)
                          .s14W500,
                    ),
                  )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getTitleValueWidget(double top, String title,
      {String? value, bool isShowButton = false, Color? valueColor}) {
    return Container(
      margin: EdgeInsets.only(top: top),
      child: Row(
        children: <Widget>[
          Text(
            title,
            textAlign: TextAlign.left,
            style: context.cvColors().textThird.s12W400,
          ),
          const Expanded(child: SizedBox()),
          if (value != null && value.isNotEmpty)
            Text(
              value,
              style: context.cvColors().textFirst.s12W500,
            )
          else
            const SizedBox(),
          const SizedBox(
            width: 6.5,
          ),
          if (isShowButton)
            Text(
              context.l10n().all,
              style: context.font14().copyWith(
                    fontWeight: FontWeight.w500,
                    color: context.cvColors().main,
                  ),
            )
          else
            const SizedBox(),
        ],
      ),
    );
  }

  /// 请输入金额
  Widget _numberInputWidget() {
    String inputType = _symbolM.coinUnit;
    return Container(
      padding: const EdgeInsets.only(top: 16),
      child: MSXCommonTradeTextfieldWidget(
        controller: _countController,
        focusNode: _countFocusNode,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [MSXNumberTextInputFormatter(decimalDigits: _symbolM.coinPrecision)],
        hintText: context.l10n().input_money,
        topText: '${context.l10n().input_money}($inputType)',
      ),
    );
  }

  /// 金额输入框的回调
  void _textFieldOnChanged(String text) {
    final adjustment = _readAdjustment();
    final amount = msxMoneyDecimal(text);
    if (adjustment.maximum != null &&
        amount != null &&
        amount > adjustment.limit) {
      _updateTextPosition(adjustment.limit.toString());
      return;
    }

    final valid = adjustment.validAmount(text);
    final progress = valid == null
        ? Decimal.zero
        : (valid / adjustment.limit).toDecimal(scaleOnInfinitePrecision: 16);
    // 仅滑杆绘制使用浮点。回填和提交都从十进制金额计算。
    _slisderStateKey.currentState?.updateValue(progress.toDouble());
    setState(() {});
  }

  /// 设置光标的
  void _updateTextPosition(String value) {
    setState(() {
      _countController.text = value.removeGroupingSeparator() ?? "";
      _countController.value = TextEditingValue(
        text: _countController.text,
        selection: TextSelection.fromPosition(
          TextPosition(
            affinity: TextAffinity.downstream,
            offset: _countController.text.length,
          ),
        ),
      );
    });
  }

  /// 滑竿
  Widget _customSlider() {
    double screenWidth = MediaQuery.of(context).size.width;
    double sliderWidth = screenWidth - 16 * 2;
    return SizedBox(
      height: 20,
      child: MSXJCDiamondNodeSlisder(
        key: _slisderStateKey,
        width: sliderWidth,
        bubbleUnit: "%",
        isShowBubble: false,
        valueChanged: (value) {
          _sliderValue = value;
          if (value <= 0) {
            _updateTextPosition("");
          } else {
            final amount = _readAdjustment().amountAtPercent(value);
            _updateTextPosition(amount.toString());
          }
        },
      ),
    );
  }

  /// 底部按钮
  Widget _bottomButtonWidget() {
    double screenWidth = MediaQuery.of(context).size.width;
    double buttonWidth = screenWidth - 16 * 2;
    return InkWell(
      onTap: () {
        if (_readAdjustment().validAmount(_countController.text) == null) {
          XCMToast.error(context.l10n().input_money);
          return;
        }
        EasyDebounce.debounce(
            "modify-margin", const Duration(milliseconds: 500), _fetchModifyMargin);
      },
      child: Container(
        margin: const EdgeInsets.only(top: 32),
        width: buttonWidth,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.cvColors().bgInversePrimary,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          context.l10n().confirm,
          style: context.cvColors().textInverseMain.s16W500,
        ),
      ),
    );
  }

  void _fetchModifyMargin() {
    if (!mounted) return;
    final amount = _readAdjustment().validAmount(_countController.text);
    if (amount == null) {
      XCMToast.error(context.l10n().input_money);
      return;
    }
    final count = amount.toString();
    final type = _adjustMargin == MSXJCAdjustMargin.addMargin ? "ADD" : "SUB";
    MSXUserBehaviorTracker().trackButtonClick('futures_adjust_margin_dialog_button_sure_click',
        screenName: 'fururesAdjustMarginDialog',
        extraData: {
          'symbol': _positionModel.symbol,
          'margin': count,
          'positionSide': _positionModel.positionSide,
          'positionType': _positionModel.positionType,
          'type': type,
        });
    MSXEventsTrackUtil.track(
        _adjustMargin == MSXJCAdjustMargin.addMargin
            ? futuresMarginAddClick
            : futuresMarginRemoveClick,
        properties: {
          'symbol': _positionModel.symbol,
          'amount': count,
          'contract_type': MSXKlineMarketType.uType.eventTrackType
        });
    MSXFuturesRepository(type: _coinType)
        .modifyMargin(
      symbol: _symbolM.symbol,
      margin: count,
      positionSide: _positionModel.positionSide,
      type: type,
    )
        .then((value) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      XCMToast.success(context.l10n().jc_operation_successful);
      // 刷新数据
      Future.delayed(const Duration(milliseconds: 500)).then((_) {
        ref.invalidate(refreshPositionDataProvoider);
        ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
      });
    });
  }
}
