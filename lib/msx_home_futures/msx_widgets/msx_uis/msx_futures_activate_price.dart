import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';

class MSXJCFuturesActivatePriceView extends ConsumerStatefulWidget {
  const MSXJCFuturesActivatePriceView({
    super.key,
    required this.width,
    required this.coinType,
    required this.activatePriceBack,
  });

  // 宽度
  final double width;
  // 币种
  final MSXKlineMarketType coinType;
  // 激活价格
  final Function(bool) activatePriceBack;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesActivatePriceViewState();
  }
}

class MSXJCFuturesActivatePriceViewState
    extends ConsumerState<MSXJCFuturesActivatePriceView> {
  // 币种
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 合约监听
  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: widget.coinType));
  }

  // 激活价格输入框
  TextEditingController? _controller;
  // 激活价格输入框
  FocusNode? _focusNode;
  // 激活价格是否选择
  bool _isSelectedActivatePrice = false;
  // 激活价格类型
  MSXFuturesOrderType? _orderType;

  /// 最新 标记  指数
  MSXJCCoinSelectedPrice _activationPriceType = MSXJCCoinSelectedPrice.NEW;
  // 激活价格的最小值
  Decimal get _minActivationPrice {
    final value = pow(10, 0 - _futuresState.symbolM.pricePrecision);
    return value.decimal;
  }

  // 激活价格的最大值
  Decimal get _maxActivationPrice {
    return 1000000.decimal;
  }

  @override
  void initState() {
    _initData();
    _initListener();
    super.initState();
  }

  void _initData() {
    _focusNode = FocusNode();
    _controller = TextEditingController();
    _activationPriceType = _futuresState.activationPriceType;
  }

  void _initListener() {
    /// 跟踪委托激活价格的输入框
    _focusNode!.addListener(() {
      if (_focusNode!.hasFocus == false) {
        String activationPrice = _controller!.text;
        if (activationPrice.isNullOrBlank) {
          _controller!.text = '';
          return;
        }
        if (activationPrice.decimal < _minActivationPrice) {
          _controller!.text = "$_minActivationPrice";
        } else if (activationPrice.decimal > _maxActivationPrice) {
          _controller!.text = "$_maxActivationPrice";
        }
        activationPrice = _controller!.text;
        activationPrice = "${activationPrice.decimal}".toDecimalString(
                scale: _futuresState.symbolM.pricePrecision,
                isNeedGroupSeparator: false) ??
            "$_minActivationPrice";
        activationPrice = ref
            .read(futuresStateProvider(type: widget.coinType))
            .getFinalStepPrice(activationPrice);
        ref
            .read(futuresStateProvider(type: widget.coinType).notifier)
            .updateActivationPrice(activationPrice);
        _controller!.text = activationPrice;
      }
    });

    _controller?.addListener(() {
      final val = _controller?.text.decimal ?? Decimal.zero;
      if (val >= _maxActivationPrice) {
        _controller!.text = "$_maxActivationPrice";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _addListener();
    _isSelectedActivatePrice = ref
        .read(futuresStateProvider(type: widget.coinType))
        .isSelectedActivatePrice;
    ref.read(futuresStateProvider(type: _coinType).select((value) {
      if (_orderType != value.orderType) {
        setState(() {
          _orderType = value.orderType;
          _isSelectedActivatePrice = false;
        });
      }
    }));

    return _getBuildContext();
  }

  void _addListener() {
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.symbolM),
        (previous, next) {
      if (next.symbol != previous?.symbol) {
        _controller!.text = "";
      }
    });
    // 监听更新价格输入框的值
    ref.listen<String>(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.priceInputFillValue), (previous, next) {
      // 计划委托&市价状态不更新价格
      if (_futuresState.orderType == MSXFuturesOrderType.TRACKING) {
        final digits = _futuresState.symbolM.pricePrecision;
        final price = next.removeGroupingSeparator() ?? "";
        String controllerPriceText = price.decimal
            .formatString(digits: digits)
            .removeGroupingSeparator()
            .toString();
        _controller!.text = controllerPriceText;
        return;
      }
    });
  }

  Widget _getBuildContext() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              MSXCheckboxView(
                value: _isSelectedActivatePrice,
                title: context.l10n().futures_activate_price,
                size: 14,
                paddingTop: 0,
                isCenter: true,
                textStyle: context.cvColors().textSecond.s12W400,
                onChanged: (value) {
                  setState(() {
                    _isSelectedActivatePrice = !_isSelectedActivatePrice;
                  });
                  widget.activatePriceBack(_isSelectedActivatePrice);
                  _controller!.text = "";
                  ref
                      .read(futuresStateProvider(type: _coinType).notifier)
                      .updateIsSelectedActivatePrice(_isSelectedActivatePrice);
                  ref
                      .read(futuresStateProvider(type: _coinType).notifier)
                      .updateActivationPrice("");
                },
              ),
              InkWell(
                onTap: () {
                  showCommonTipsBottomSheetDialog(context,
                      title: context.l10n().futures_activate_price,
                      content: context.l10n().futures_activate_price_tips,
                      useInverseButtonStyle: true);
                },
                child: Container(
                    margin: const EdgeInsets.only(left: 3),
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonTips),
                      width: 12,
                      height: 12,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcATop),
                    )),
              ),
            ],
          ),
          _getTpSlWidget(),
        ],
      ),
    );
  }

  //
  Widget _getTpSlWidget() {
    if (_isSelectedActivatePrice == false) {
      // 没有展开
      return const SizedBox();
    }
    // 输入框
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: MSXCommonTradeTextfieldWidget(
              height: 36,
              textSize: 12,
              rightTextSize: 12,
              hintText: context.l10n().futures_activate_price, // 激活价格
              focusNode: _focusNode!,
              controller: _controller!,
              inputFormatters: [
                MSXNumberTextInputFormatter(
                  decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                  groupSeparator: MSXAppInfoManager().groupSeparator(),
                  decimalDigits: _futuresState.symbolM.pricePrecision,
                ),
              ],
            ),
          ),
          //
          _trackingPartBtn(),
        ],
      ),
    );
  }

  Widget _trackingPartBtn() {
    return InkWell(
      onTap: () {
        _selectedTriggerType();
      },
      child: Container(
        width: 48,
        height: 36,
        margin: const EdgeInsets.only(left: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: context.cvColors().bgThird,
            borderRadius: BorderRadius.circular(4)),
        child: Text(
          _activationPriceType.shortTitle(context),
          style: context.cvColors().textFirst.s12W500,
        ),
      ),
    );
  }

  _selectedTriggerType() {
    final coinTypeList = [
      MSXJCCoinSelectedPrice.NEW,
      MSXJCCoinSelectedPrice.MARK,
    ];
    final titles = coinTypeList.map((value) {
      return value.title(context);
    }).toList();
    showItemChooseDialog(context,
            title: context.l10n().future_trigger_type,
            list: titles,
            selectedText: _activationPriceType.title(context))
        .then((value) {
      setState(() {
        int index = value["index"];
        // MSXJCCoinSelectedPrice type = coinTypeList[index];
        setState(() {
          _activationPriceType =
              MSXJCCoinSelectedPrice.fromInt(index) ?? MSXJCCoinSelectedPrice.NEW;
          ref
              .read(futuresStateProvider(type: widget.coinType).notifier)
              .updateActivationPriceType(_activationPriceType);
        });
      });
    });
  }
}
