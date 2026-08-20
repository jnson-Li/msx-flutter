import 'dart:io';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesCountInput extends ConsumerStatefulWidget {
  const MSXJCFuturesCountInput({
    super.key,
    this.maxAccuracy = 16,
    this.enableInput = true,
    this.enableShowText,
    required this.focusNode,
    required this.controller,
    required this.unitCallBack,
    required this.animationController,
  });

  //最大精度
  final int maxAccuracy;
  //是否允许输入
  final bool enableInput;
  //不允许输入时，显示的文案
  final String? enableShowText;
  //
  final TextEditingController controller;
  // 创建一个FocusNode对象
  final FocusNode focusNode;
  // 单位
  final Function() unitCallBack;
  // 点击动画
  final AnimationController animationController;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_JCFuturesCountInputState();
}

class MSX_JCFuturesCountInputState extends ConsumerState<MSXJCFuturesCountInput> {
  /// 是否显示浮窗
  bool isShowTopView = true;

  ///
  MSXKlineMarketType get _coinType {
    return MSXJCHomeFuturesPageState.of(context)?.coinType ??
        MSXKlineMarketType.uType;
  }

  /// 填充字体变大然后恢复原状
  late Animation<double> _animation;
  // 最大精度对应的最小步长
  // late Decimal? _minStep;

  /// 边框颜色
  Color? _borderColor;

  @override
  void initState() {
    _initData();
    super.initState();
  }

  void _initData() {
    _animation = Tween(
            begin: Platform.isAndroid ? 13.0 : 14.0,
            end: Platform.isAndroid ? 15.0 : 16.0)
        .animate(widget.animationController)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.animationController.reverse();
        }
      });

    widget.focusNode.addListener(() {
      if (mounted) {
        setState(() {
          if (widget.focusNode.hasFocus) {
            _borderColor = context.cvColors().borderInput;
          } else {
            _borderColor = null;
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    widget.enableShowText?.let((self) => widget.controller.text = self);
    // _minStep = Decimal.parse(pow(10, -widget.maxAccuracy).toString());
    return _getBody(context);
  }

  Widget _getBody(BuildContext context) {
    final symbolM = ref
        .read(futuresStateProvider(type: _coinType).select((v) => v.symbolM));
    final par = symbolM.contractSize;
    final unitType = ref.watch(futuresStateProvider(type: _coinType)
        .select((value) => value.unitType));
    final unitText =
        _coinType.amountsUnit(ref: context as WidgetRef, unitType: unitType);
    var hintText = unitType.getName(context);
    if (unitType == MSXUnitType.cont) {
      hintText = "1$unitText=$par${symbolM.sellSymble}";
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
            height: 36,
            padding: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
                color: context.cvColors().bgThird,
                border: Border.all(color: _borderColor ?? Colors.transparent),
                borderRadius: BorderRadius.circular(4)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: AnimatedBuilder(
                    animation: _animation,
                    builder: (BuildContext context, Widget? child) {
                      return _getTextField(
                          unitType: unitType, hintText: hintText);
                    },
                  ),
                ),
                Visibility(
                  visible: widget.enableInput,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: InkWell(
                    onTap: () {
                      if (widget.focusNode.hasFocus) {
                        FocusScope.of(context).unfocus();
                      }
                      widget.unitCallBack();
                    },
                    child: Row(
                      children: [
                        // 单位
                        Text(
                          unitText,
                          style: orderInputRightStyle(context),
                        ),
                        Padding(
                          padding: EdgeInsets.only(
                              left: MSXUIConstants.px_6, right: MSXUIConstants.px_8),
                          child: SvgPicture.asset(
                            context.asset(
                                MsximageAsset.assetSvgMsxSpotArrowDropDown,
                                noDark: true),
                            width: 6,
                            height: 4,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().iconFillColor,
                                BlendMode.srcIn),
                          ),
                        )
                      ],
                    ),
                  ),
                )
              ],
            )),

        /// 浮窗
        // _overlayCount(context)
      ],
    );
  }

  Widget _getTextField({required MSXUnitType unitType, required String hintText}) {
    return KeyboardActions(
      config: buildConfig(context: context, focusNode: widget.focusNode),
      child: Center(
        child: TextField(
          controller: widget.controller,
          enabled: widget.enableInput,
          focusNode: widget.focusNode,
          // style: orderInputStyle(context).copyWith(
          //   fontSize: _animation.value,
          // ),
          style: orderInputStyle(context),
          scrollPadding: EdgeInsets.zero,
          keyboardType: TextInputType.numberWithOptions(
              decimal: unitType == MSXUnitType.cont ? false : true),
          inputFormatters: [
            MSXNumberTextInputFormatter(
                decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                groupSeparator: MSXAppInfoManager().groupSeparator(),
                decimalDigits:
                    unitType == MSXUnitType.cont ? 0 : widget.maxAccuracy),
          ],
          minLines: 1,
          decoration: InputDecoration(
              // 数量
              hintText: hintText,
              hintStyle: orderHintStyleStyle(context),
              isCollapsed: true,
              border: InputBorder.none,
              counterText: ''),
        ),
      ),
    );
  }

  Widget _overlayCount(BuildContext context) {
    bool isOpenSide =
        ref.read(futuresStateProvider(type: _coinType)).orderSide ==
            MSXPositionDirection.OPEN;
    ref.watch(
        futuresStateProvider(type: _coinType).select((v) => v.countInputValue));
    ref.watch(
        futuresStateProvider(type: _coinType).select((v) => v.sliderValue));
    final symbolM = ref
        .watch(futuresStateProvider(type: _coinType).select((v) => v.symbolM));
    final state = ref.read(futuresStateProvider(type: _coinType));
    final longZhang = state.getZhang(MSXLongShortDirection.LONG);
    final shortZhang = state.getZhang(MSXLongShortDirection.SHORT);
    final digits = _coinType.isUBased ? symbolM.parPrecision : 0;
    final unit = _coinType.isUBased
        ? symbolM.baseCoin.toUpperCase()
        : context.l10n().futures_cont;

    String longText = "$longZhang";
    String shortText = "$shortZhang";
    if (_coinType.isUBased) {
      longText = (symbolM.contractSize.decimal * longZhang.decimal)
          .formatString(digits: digits);
      shortText = (symbolM.contractSize.decimal * shortZhang.decimal)
          .formatString(digits: digits);
    }

    var visible = true;
    if (state.priceInputValue.isNullOrEmpty ||
        (state.countInputValue.isNullOrEmpty && state.sliderValue <= 0)) {
      visible = false;
    }
    if (_coinType.isUBased && state.unitType == MSXUnitType.amount) {
      visible = false;
    }
    if (_coinType.isUBased == false && state.unitType == MSXUnitType.cont) {
      visible = false;
    }

    return Visibility(
      visible: visible,
      child: Positioned(
        top: -12.0,
        // right: 0,
        left: 0,
        child: Offstage(
          offstage: !isShowTopView,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Container(
                // width: width,
                // height: 8,
                padding: const EdgeInsets.only(left: 4, right: 4),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                    color: context.cvColors().blackWhite,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(1),
                      topRight: Radius.circular(1),
                      bottomRight: Radius.circular(1),
                      bottomLeft: Radius.circular(1),
                    )),
                child: LimitedBox(
                  maxWidth: 200,
                  child: RichText(
                      text: TextSpan(
                          text: "≈ ",
                          style: context.font10().copyWith(
                                color: context.cvColors().textFirstWhiteBlack,
                                // height: 1,
                              ),
                          children: [
                        TextSpan(
                          text: isOpenSide ? longText : shortText,
                          style: context.font10().copyWith(
                                color: context.cvColors().positive,
                                // height: 1,
                              ),
                        ),
                        TextSpan(
                          text: "/",
                          style: context.font10().copyWith(
                                color: context.cvColors().textFirstWhiteBlack,
                                // height: 1,
                              ),
                        ),
                        TextSpan(
                          text: isOpenSide ? shortText : longText,
                          style: context.font10().copyWith(
                                color: context.cvColors().negative,
                                // height: 1,
                              ),
                        ),
                        TextSpan(
                          text: " ${unit}",
                          style: context.font10().copyWith(
                                color: context.cvColors().textFirstWhiteBlack,
                                // height: 1,
                              ),
                        ),
                      ])),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
