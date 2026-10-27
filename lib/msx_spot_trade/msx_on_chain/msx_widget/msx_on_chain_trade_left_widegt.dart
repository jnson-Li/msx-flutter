// ignore_for_file: invalid_use_of_protected_member

import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_on_chain/msx_on_chain_trade_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_clear_input_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_state_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_on_chain_pres.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_controller/msx_spot_on_chain_trade_controller.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_dialog/msx_on_chain_add_balance_option_dialog.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_dialog/msx_on_chian_order_confirm_dialog.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_calc_order_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_trade_setting_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_on_chain_trade_submit_button.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_add_balance_option_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_change_unit_et.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_measure_size.dart';

///链上交易区域的左边下单区域组件
class MSXOnChainTradeLeftWidget extends ConsumerStatefulWidget {
  const MSXOnChainTradeLeftWidget(
    this.bizType, {
    super.key,
    this.state = 0,
    this.orderType = MSXOnChainOrderType.market,
    required this.onChanged,
    required this.clearInputController,
    this.orderLayout,
    this.onChainDetailModel,
    this.stateChangeController,
    this.orderCreateCallBack,
    required this.tickersChangeController,
    required this.symbolChangeController,
    required this.assetChangeController,
    required this.onRealHeightChange,
    required this.postivePath,
    required this.nativePath,
  });

  final MSXSymbolChangeController symbolChangeController;
  final MSXAvailableChangeController assetChangeController;

  final String? orderLayout;

  final MSXBizType bizType;

  //买入状态:0 or 卖出状态:1
  final int state;

  //下单类型: 市价单
  final MSXOnChainOrderType orderType;

  //买入卖出的按钮切换变化通知
  final ValueChanged<int> onChanged;

  /// 币对详情
  final MSXOnChainTokenDetailModel? onChainDetailModel;

  final MSXClearInputController clearInputController;

  final MSXStateChangeController? stateChangeController;

  final MSXTickersChangeController tickersChangeController;

  final VoidCallbackType<double> onRealHeightChange;

  /// 下单成功回调
  final VoidCallback? orderCreateCallBack;

  final String postivePath;
  final String nativePath;

  @override
  ConsumerState<MSXOnChainTradeLeftWidget> createState() {
    return MSXOnChainTradeLeftWidgetState();
  }
}

class MSXOnChainTradeLeftWidgetState
    extends ConsumerState<MSXOnChainTradeLeftWidget>
    with TickerProviderStateMixin, LifecycleAware, LifecycleMixin {
  late int state; //是否是买入的状态，0：买入按钮点击状态，1：卖出按钮点击状态
  late MSXOnChainOrderType _orderType; //市价单

  final _onChainTradeRepository = MSXOnChainTradeRepository();

  final focusNodeAmount = FocusNode();
  final focusNodeEstimatedAcquisition = FocusNode();
  final focusNodeEntryValue = FocusNode();

  final controllerAmount = TextEditingController();
  final controllerEstimatedAcquisition = TextEditingController();

  /// 买入价值
  final controllerEntryValue = TextEditingController();

  final GlobalKey<MSXJCDiamondNodeSlisderState> _slisderStateKey = GlobalKey();

  String? _estimatedFeeValue; //预估手续费

  /// 订单总额
  String? _totalOrderAmount;

  /// 估值
  String? _appraisementValue;

  bool isSliding = false; // 滑块正在滑动中

  /// 预创建订单
  late MSXOnChainCalcOrderModel? calcOrderModel;

  /// 控制器
  late MSXOnChainTradeController onChainTradeController;

  /// 输入框防连点
  final _debounceInputTextTag = "_debounceInputTextTag";

  /// 获取可卖资产
  String get getBalanceAssets {
    var onChainAssetModel =
        onChainTradeController.onChainAssetList.value.firstWhereOrNull((e) {
      return e.symbol == widget.onChainDetailModel?.symbol &&
          e.address == widget.onChainDetailModel?.contractAddress;
    });
    return onChainAssetModel?.balance ?? '0';
  }

  /// 获取可用币种的可用资产,SOL的资产
  String get getAvailableAssets {
    var spotAssetModel =
        onChainTradeController.spotAssetList.value.firstWhereOrNull((e) {
      return e.symbol == widget.onChainDetailModel?.chainCoinSymbol;
    });
    return spotAssetModel?.balance ?? '0';
  }

  /// 预计算事件监听对象
  StreamSubscription? _calcSubscription;

  /// 计算接口调用定时器，10秒钟调用一次计算接口
  /// 外部条件触发计算统一由 onChainTradeController.calcOrderEvent 收口
  Timer? _timer;
  final int calcTimerInterval = 10;

  @override
  void initState() {
    super.initState();
    onChainTradeController = Get.find();
    widget.symbolChangeController.addListener(() {
      if (widget.symbolChangeController.bizType != MSXBizType.onChain) {
        return;
      }
      clearData();
      clearSlider();
    });
    state = widget.state;
    _orderType = widget.orderType;

    widget.clearInputController.addListener(() {
      clearData();
      clearSlider();
    });
    widget.stateChangeController?.addListener(() {
      setState(() {
        state = widget.stateChangeController?.side == 'SELL' ? 1 : 0;
      });
    });

    //数量输入框的监听
    controllerAmount.addListener(() {
      if (focusNodeAmount.hasFocus) {
        EasyDebounce.debounce(
            _debounceInputTextTag, const Duration(milliseconds: 300), () {
          if (controllerAmount.text.isNotNullOrBlank) {
            if (state == 0) {
             // _requestOrderCalc(orderAmount: controllerAmount.text);
            } else {
             // _requestOrderCalc(tokenQuantity: controllerAmount.text);
            }
          } else {
            clearData();
          }
        });
      }
    });

    /// 价值输入框
    controllerEntryValue.addListener(() {
      if (focusNodeEntryValue.hasFocus) {
        EasyDebounce.debounce(
            _debounceInputTextTag, const Duration(milliseconds: 300), () {
          if (controllerEntryValue.text.isNotNullOrBlank) {
            //_requestOrderCalc(valueInUsdt: controllerEntryValue.text);
          } else {
            clearData();
          }
        });
      }
    });

    /// 预估买入/预计获得输入框
    controllerEstimatedAcquisition.addListener(() {
      if (focusNodeEstimatedAcquisition.hasFocus) {
        EasyDebounce.debounce(
            _debounceInputTextTag, const Duration(milliseconds: 300), () {
          if (controllerEstimatedAcquisition.text.isNotNullOrBlank) {
            if (state == 0) {
              // _requestOrderCalc(
              //     tokenQuantity: controllerEstimatedAcquisition.text);
            } else {
              // _requestOrderCalc(
              //     orderAmount: controllerEstimatedAcquisition.text);
            }
          } else {
            clearData();
          }
        });
      }
    });

    /// 监听订单预计算事件
    _calcSubscription = onChainTradeController.calcOrderStream.listen((_) {
      if (controllerAmount.text.isNullOrEmpty) {
        return;
      }
      if (state == 0) {
        //_requestOrderCalc(orderAmount: controllerAmount.text);
      } else {
       // _requestOrderCalc(tokenQuantity: controllerAmount.text);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MSXMeasureSize(
          onChange: (size) {
            if (size != null) {
              widget.onRealHeightChange.call(size.height);
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _getBuySellTypeWidget(),
              _getOrderType(),
              _getAmountInput(),
              _customSlider(),
              ..._buildContentWidget(),
              _getBtn()
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildContentWidget() {
    List<Widget> itemChildren = [];
    if (state == 0) {
      itemChildren = [
        _getValueTextFieldWidget(),
        const SizedBox(height: 4),
        _getAvailable(),
        const SizedBox(height: 4),
        _estimatedFee(),
        const SizedBox(height: 4),
        _orderAmountWdiget(),
        const SizedBox(height: 4),
        _getEstimatedAcquisitionInput()
      ];
    } else {
      itemChildren = [
        _getSellWidget(),
        const SizedBox(height: 4),
        _estimatedFee(),
        const SizedBox(height: 4),
        _getAvailable(),
        const SizedBox(height: 4),
        _getEstimatedAcquisitionInput(),
        const SizedBox(height: 4),
        _appraisementValueWidget()
      ];
    }
    return itemChildren;
  }

  //滑块
  Widget _customSlider() {
    var screenWidth = (MediaQuery.of(context).size.width - 32) * 99 / 176;
    var sliderWidth = screenWidth.toDecimalString(
            minDigits: 0, scale: 0, isNeedGroupSeparator: false) ??
        '0';
    return Container(
      height: 54,
      color: context.cvColors().bgFirst,
      child: Visibility(
        visible: true,
        child: MSXJCDiamondNodeSlisder(
          key: _slisderStateKey,
          isShowBubble: true,
          bubbleUnit: '%',
          width: double.parse(sliderWidth),
          onTapEnd: (value) {
            isSliding = false;
          },
          valueChanged: (value) {
            isSliding = true;
            FocusScope.of(context).unfocus();
            warehouseCalculation(value);
          },
        ),
      ),
    );
  }

  /// 确认按钮是否可点击
  bool canOnclick() {
    if (state == 0) {
      if (controllerAmount.text.isNullOrBlank ||
          controllerAmount.text.decimal <= 0.decimal) {
        XCMToast.warning(context.l10n().input_money);
        return false;
      }
    } else {
      if (controllerAmount.text.isNullOrBlank ||
          controllerAmount.text.decimal <= 0.decimal) {
        XCMToast.warning(context.l10n().jc_enter_count);
        return false;
      }
    }
    return true;
  }

  //持有余额不足，下单失败。请调整您的下单或充值资产。
  void popOrderFail(BuildContext context) {
    showAddBalanceDialog(
        context,
        context.l10n().insufficient_balance,
        state == 0
            ? widget.onChainDetailModel?.symbol
            : widget.onChainDetailModel?.chain,
        bizType: widget.bizType,
        symbol: widget.onChainDetailModel?.symbol);
  }

  //登录，买入，卖出按钮
  Widget _getBtn() {
    return Container(
      margin: const EdgeInsets.only(top: MSXUIConstants.px_28),
      child: MSXOnChainTradeSubmitButton(
        state: state,
        onChainDetailModel: widget.onChainDetailModel,
        canOnClick: canOnclick,
        callBack: () {
          MSXOnChainTracker.trackButtonClick(
            'OnChain下单按钮点击',
            screenName: '交易页面',
            extraData: {
              'direction': state == 0 ? '买入' : '卖出',
            }
          );
          doOrderPre();
        },
      ),
    );
  }

  /// 预创建订单
  // void _requestOrderCalc({
  //   String? orderAmount,
  //   String? valueInUsdt,
  //   String? tokenQuantity,
  // }) {
  //   MSXOnChainTracker.trackNormalEvent(
  //     'OnChain预创建订单',
  //     extraData: {
  //       'path': '/cedefi/private/api/ex/order/calc',
  //       'chain': widget.onChainDetailModel?.chain ?? '',
  //       'symbol': widget.onChainDetailModel?.symbol ?? '',
  //       'address': widget.onChainDetailModel?.contractAddress ?? '',
  //       'orderType': '市价',
  //       'direction': state == 0 ? '买入' : '卖出',
  //       'orderAmount': orderAmount?.doubleSubmit(),
  //       'valueInUsdt': valueInUsdt?.doubleSubmit(),
  //       'tokenQuantity': tokenQuantity?.doubleSubmit(),
  //     },
  //   );
  //   final direction = state == 0 ? 1 : 2;
  //   _onChainTradeRepository.requestOrderCalc(
  //     chain: widget.onChainDetailModel?.chain ?? '',
  //     symbol: widget.onChainDetailModel?.symbol ?? '',
  //     address: widget.onChainDetailModel?.contractAddress ?? '',
  //     orderType: 1,
  //     direction: direction,
  //     orderAmount: orderAmount?.doubleSubmit(),
  //     valueInUsdt: valueInUsdt?.doubleSubmit(),
  //     tokenQuantity: tokenQuantity?.doubleSubmit(),
  //   ).then((value) {
  //     if (value != null) {
  //       _startCalcTimer();
  //       setState(() {
  //         calcOrderModel = value;
  //         _estimatedFeeValue = calcOrderModel?.tradingFee;
  //         _totalOrderAmount = calcOrderModel?.orderTotalAmount;
  //         _appraisementValue = calcOrderModel?.valueInUsdt;
  //         if (state == 0) {
  //           if (orderAmount.isNotNullOrEmpty) {
  //             controllerEntryValue.text = calcOrderModel?.valueInUsdt ?? '';
  //             controllerEstimatedAcquisition.text =
  //                 calcOrderModel?.tokenQuantity ?? '';
  //           }
  //           if (valueInUsdt.isNotNullOrEmpty) {
  //             controllerAmount.text = calcOrderModel?.orderTotalAmount ?? '';
  //             controllerEstimatedAcquisition.text =
  //                 calcOrderModel?.tokenQuantity ?? '';
  //           }
  //           if (tokenQuantity.isNotNullOrEmpty) {
  //             controllerAmount.text = calcOrderModel?.orderTotalAmount ?? '';
  //             controllerEntryValue.text = calcOrderModel?.valueInUsdt ?? '';
  //           }
  //         } else {
  //           if (tokenQuantity.isNotNullOrEmpty) {
  //             controllerEstimatedAcquisition.text =
  //                 calcOrderModel?.orderAmount ?? '';
  //           }
  //           if (orderAmount.isNotNullOrEmpty) {
  //             controllerAmount.text = calcOrderModel?.tokenQuantity ?? '';
  //           }
  //         }
  //       });
  //     }
  //   }).onError((error, stackTrace) {
  //     _stopCalcTimer();
  //     // clearData();
  //   });
  // }

  /// 清空输入框
  void clearData() {
    setState(() {
      calcOrderModel = null;
      _estimatedFeeValue = null;
      _totalOrderAmount = null;
      _appraisementValue = null;
      controllerAmount.text = '';
      controllerEntryValue.text = '';
      controllerEstimatedAcquisition.text = '';
    });
    _stopCalcTimer();
  }

  // 让滑块置0
  void clearSlider() {
    _slisderStateKey.currentState?.updateValue(0);
  }

  ///下单前置操作，比如显示确认弹窗
  void doOrderPre() async {
    if (state == 0) {
      if ((_totalOrderAmount?.decimal ?? 0.decimal) >
          getAvailableAssets.decimal) {
        XCMToast.error(
            '${widget.onChainDetailModel?.chainCoinSymbol} ${context.l10n().insufficient_balance}');
        return;
      }
    } else {
      if (controllerAmount.text.decimal > getBalanceAssets.decimal) {
        XCMToast.error(
            '${widget.onChainDetailModel?.symbol} ${context.l10n().insufficient_balance}');
        return;
      }
      if ((_estimatedFeeValue?.decimal ?? 0.decimal) >
          getAvailableAssets.decimal) {
        XCMToast.error(
            '${widget.onChainDetailModel?.chainCoinSymbol} ${context.l10n().insufficient_balance}');
        return;
      }
    }

    FocusManager.instance.primaryFocus?.unfocus();

    MSXOnChainRiskType riskType = widget.onChainDetailModel?.riskType ?? MSXOnChainRiskType.none;
    bool isLowLiquidity = MSXOnChainRiskNoticeManager.isLowLiquidity(
      tickerModel: onChainTradeController.ticker,
      tokenDetail: onChainTradeController.tokenDetail.value,
    );
    bool higherRisk = MSXOnChainRiskNoticeManager.higherThanLowLiquidity(riskType);
    if (isLowLiquidity && !higherRisk) {
      riskType = MSXOnChainRiskType.lowLiquidity;
    }
    MSXOnChainTracker.trackNormalEvent(
      'OnChain下单前获取风险提醒项',
      extraData: {
        'riskType': riskType.shortDesc(context),
        'riskDetail': (widget.onChainDetailModel?.riskDetail ?? MSXOnChainRiskDetail.none).description(context),
      },
    );
    bool? result = await MSXOnChainRiskNoticeManager.showTradeRiskConfirmDialog(
      context: context,
      address: widget.onChainDetailModel?.contractAddress ?? "",
      riskType: riskType,
      riskDetail: widget.onChainDetailModel?.riskDetail ?? MSXOnChainRiskDetail.none,
    );
    if (result != true) {
      return;
    }

    MSXOnchainTradePrefs.getMarketOrderPopup().then((value) {
      showSurePopup(value);
    });
  }

  ///显示下单确认弹窗或者直接下单成功
  void showSurePopup(bool value) {
    if (value) {
      MSXOnChainTracker.trackPageView(
        'OnChain下单二次确认弹窗',
        isDialog: true,
      );
      showOnChainOrderConfirmationDialog(context,
              onChainDetailModel: widget.onChainDetailModel,
              symbol: widget.onChainDetailModel?.symbol,
              chain: widget.onChainDetailModel?.chain,
              chainCoinSymbol: widget.onChainDetailModel?.chainCoinSymbol,
              state: state,
              esFee: _estimatedFeeValue?.onChainPriceFormat(),
              amount: controllerAmount.text.onChainQuantityFormat(showK: false),
              totalOrderAmount:
                  _totalOrderAmount?.onChainQuantityFormat(showK: false),
              qty: controllerEstimatedAcquisition.text
                  .onChainQuantityFormat(showK: false),
              avaiable: getAvailableAssets.onChainQuantityFormat(showK: false),
              estimatedAcquisition: controllerEstimatedAcquisition.text
                  .onChainQuantityFormat(showK: false))
          .then((value) {
        if (value != null) {
          MSXOnChainTracker.trackButtonClick(
            'OnChain下单二次确认弹窗确定按钮点击',
            screenName: '交易页面',
            extraData: {
              'bCheck': value['isChecked'],
            },
          );
          if (value['isChecked']) {
            MSXOnchainTradePrefs.setMarketOrderPopup(false);
          }
          doOrder();
        }
      });
    } else {
      doOrder();
    }
  }

  ///下单的逻辑
  void doOrder() {
    MSXLoading.show();
    String? orderAmount;
    String? tokenQuantity;
    final direction = state == 0 ? 1 : 2;
    if (state == 0) {
      orderAmount = controllerAmount.text.doubleSubmit();
    } else {
      tokenQuantity = controllerAmount.text.doubleSubmit();
      // TODO: 参考web端，临时方案，先让用户可以卖完，后续单独需求优化精度
      final showQuantity = tokenQuantity.removeGroupingSeparator()?.decimal;
      final showBalance = getBalanceAssets.toDecimalString(scale: 8);
      final balanceAsset =
          showBalance?.removeGroupingSeparator()?.doubleSubmit().decimal;
      if (showQuantity == balanceAsset && getBalanceAssets.isNotNullOrEmpty) {
        tokenQuantity = getBalanceAssets;
      }
    }
    String? minAmountOut = _getMinAmountOut();
    // MSXOnChainTracker.trackNormalEvent(
    //   'OnChain创建订单',
    //   extraData: {
    //     'path': '/cedefi/private/api/ex/order/create',
    //     'chain': widget.onChainDetailModel?.chain ?? '',
    //     'symbol': widget.onChainDetailModel?.symbol ?? '',
    //     'address': widget.onChainDetailModel?.contractAddress ?? '',
    //     'orderType': '市价',
    //     'direction': state == 0 ? '买入' : '卖出',
    //     'orderAmount': orderAmount,
    //     'tokenQuantity': tokenQuantity,
    //     'minAmountOut': minAmountOut,
    //   },
    // );
    _onChainTradeRepository.requestOrderCreate(
      chain: widget.onChainDetailModel?.chain ?? '',
      symbol: widget.onChainDetailModel?.symbol ?? '',
      address: widget.onChainDetailModel?.contractAddress ?? '',
      orderType: 1,
      direction: direction,
      orderAmount: orderAmount,
      tokenQuantity: tokenQuantity,
      minAmountOut: minAmountOut,
    ).then((value) {
      MSXLoading.dismiss();
      clearData();
      clearSlider();
      XCMToast.success(context.l10n().delegated_successfully);
      widget.orderCreateCallBack?.call();
    }).onError((error, stackTrace) {
      if (error is MSXJCBizError) {
        XCMToast.error(error.message);
      } else {
        XCMToast.error(context.l10n().futures_entrust_failed);
      }
      MSXLoading.dismiss();
      clearData();
      clearSlider();
    });
  }

  /// 计算最小输出值，计算结果作为创建订单的 minAmountOut 入参字段
  String? _getMinAmountOut() {
    var slippage = onChainTradeController.tradeSettingModel?.slippageValue;
    MSXOnChainTracker.trackNormalEvent(
      'OnChain当前滑点值',
      extraData: {
        'slippage': slippage,
      },
    );
    final simulatedAmount = state == 0
        ? calcOrderModel?.tokenQuantity
        : calcOrderModel?.orderAmount;
    if (slippage.isNullOrEmpty) {
      slippage = MSXOnChainTradeSettingModel.defaultSlippageValue(
        chain: onChainTradeController.chain ?? '',
      );
      MSXOnChainTracker.trackNormalEvent(
        'OnChain当前滑点值未获取，使用默认值',
        extraData: {
          'default_slippage': slippage,
        },
      );
    }
    if (simulatedAmount.isNullOrEmpty) {
      return null;
    }
    final result = simulatedAmount!.decimal - (simulatedAmount.decimal * slippage!.decimal);
    return result.toString();
  }

  //交易费用
  Widget _estimatedFee() {
    return GetBuilder<MSXOnChainTradeController>(
        id: MSXOnChainTradeController.onChainTradeGasFeeUpdate,
        builder: (logic) {
          return Container(
            alignment: Alignment.center,
            child: Row(
              children: [
                Text(
                  context.l10n().on_chain_trade_order_trading_fee,
                  style: context.cvColors().textThird.s12W400,
                ),
                Expanded(
                  child: AutoSizeText(
                    "${_estimatedFeeValue?.onChainPriceFormat() ?? '--'} ${widget.onChainDetailModel?.chainCoinSymbol ?? ''}",
                    textAlign: TextAlign.end,
                    minFontSize: 8,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: context.cvColors().textFirst.s12W400,
                  ),
                ),
              ],
            ),
          );
        });
  }

  //订单总额
  Widget _orderAmountWdiget() {
    return Container(
      alignment: Alignment.center,
      child: Row(
        children: [
          Text(
            context.l10n().on_chain_trade_order_total_amount,
            style: context.cvColors().textThird.s12W400,
          ),
          Expanded(
            child: AutoSizeText(
              '${_totalOrderAmount?.onChainQuantityFormat(showK: false) ?? '--'} ${widget.onChainDetailModel?.chainCoinSymbol ?? ''}',
              textAlign: TextAlign.end,
              minFontSize: 8,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textFirst.s12W400,
            ),
          )
        ],
      ),
    );
  }

  /// 估值
  Widget _appraisementValueWidget() {
    return Container(
      margin: const EdgeInsets.only(top: MSXUIConstants.px_8),
      child: Row(
        children: [
          Text(context.l10n().wallet_margin_valuation, style: context.font13()),
          Expanded(
              child: Text(
            _appraisementValue?.onChainPriceFormat() ?? '--',
            textAlign: TextAlign.end,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: context
                .font13()
                .copyWith(color: context.cvColors().textFirst),
          )),
          const SizedBox(
            width: MSXUIConstants.px_2,
          ),
          Text(
            'USDT',
            style: context
                .font13()
                .copyWith(color: context.cvColors().textFirst),
          )
        ],
      ),
    );
  }

  // 可卖
  Widget _getSellWidget() {
    final unit = widget.onChainDetailModel?.symbol ?? '';
    return Container(
      height: 26,
      alignment: Alignment.center,
      child: Row(
        children: [
          Text(
            context.l10n().can_sell,
            style: context
                .font13()
                .copyWith(color: context.cvColors().textSecond),
          ),
          Expanded(
            child: Obx(() {
                // onChainAssetList改变需要跟随刷新
                return Text(
                  '${getBalanceAssets.onChainQuantityFormat(showK: false)} $unit',
                  textAlign: TextAlign.end,
                  style: context
                      .font13()
                      .copyWith(color: context.cvColors().textFirst, fontWeight: MSXFontWeightXT.w500),
                );
              }
            ),
          )
        ],
      ),
    );
  }

  //可用
  Widget _getAvailable() {
    final unit = widget.onChainDetailModel?.chainCoinSymbol ?? '';
    return InkWell(
      onTap: () {
        if (MSXUserInfoManager().isLogin()) {
          MSXOnChainTracker.trackButtonClick(
            'OnChain添加可用余额按钮点击',
            screenName: '交易页面'
          );
          showOnChainAddBalanceDialog(
            context,
            context.l10n().increase_available_balance,
            widget.onChainDetailModel?.chainCoinSymbol,
            bizType: widget.bizType,
            symbol: widget.onChainDetailModel?.symbol,
          );
        } else {
          pushToLogin();
        }
      },
      child: Container(
        alignment: Alignment.center,
        child: Row(
          children: [
            Text(
              context.l10n().available, //可用
              style: context.cvColors().textThird.s12W400,
            ),
            Expanded(
              child: Obx(() {
                  // spotAssetList改变需要跟随刷新
                  return AutoSizeText(
                    '${getAvailableAssets.onChainQuantityFormat(showK: false)} $unit',
                    minFontSize: 8,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: context.cvColors().textFirst.s12W400,
                  );
                }
              ),
            ),
            const SizedBox(width: MSXUIConstants.px_4),
            SvgPicture.asset(
              MsximageAsset.assetSvgMsxSpotAddAvailableIcon,
              width: MSXUIConstants.px_14,
              height: MSXUIConstants.px_14,
              colorFilter: ColorFilter.mode(
                context.cvColors().main,
                BlendMode.srcATop,
              ),
            )
          ],
        ),
      ),
    );
  }

  //数量输入框
  Widget _getAmountInput() {
    var unit = state == 0
        ? '${widget.onChainDetailModel?.chainCoinSymbol ?? ''}'
        : widget.onChainDetailModel?.symbol ?? '';
    return Container(
        margin: const EdgeInsets.only(top: MSXUIConstants.px_8),
        child: MSXChangeUnitEt(
          //价格精度：数量精度 SOL链9位，EVM链18位
          maxAccuracy:
              widget.onChainDetailModel?.chainCoinSymbol == 'SOL' ? 9 : 18,
          hintText: state == 0 ? context.l10n().amount : context.l10n().count,
          focusNode: focusNodeAmount,
          controller: controllerAmount,
          unitColor: context.cvColors().textFirst,
          unit: unit,
        ));
  }

  /// 价值输入框
  Widget _getValueTextFieldWidget() {
    return Container(
      child: MSXCommonTextfieldWidget(
        focusNode: focusNodeEntryValue,
        controller: controllerEntryValue,
        hintText: context.l10n().on_chain_kline_value,
        suffixText: 'USDT',
        suffixStyle: context.font14().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: FontWeight.w500,
            ),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          // 限制小数位数
          MSXNumberTextInputFormatter(
            decimalSeparator: MSXAppInfoManager().decimalSeparator(),
            groupSeparator: MSXAppInfoManager().groupSeparator(),
            decimalDigits: 4,
          ),
        ],
      ),
      margin: const EdgeInsets.only(bottom: 8),
    );
  }

  /// 预估获得
  Widget _getEstimatedAcquisitionInput() {
    return Container(
        margin: const EdgeInsets.only(top: MSXUIConstants.px_4),
        child: MSXCommonTextfieldWidget(
          focusNode: focusNodeEstimatedAcquisition,
          controller: controllerEstimatedAcquisition,
          // borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
          // enabled: !_isSelectedMarketPrice,
          // height: _inputViewHeight,
          suffixText: state == 0
              ? '${widget.onChainDetailModel?.symbol ?? ''}'
              : (widget.onChainDetailModel?.chainCoinSymbol ?? ''),
          hintText: state == 0
              ? context.l10n().on_chain_trade_est_amount
              : context.l10n().on_chain_trade_est_receive,
          suffixStyle: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w500,
              ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            // 限制小数位数
            MSXNumberTextInputFormatter(
              decimalSeparator: MSXAppInfoManager().decimalSeparator(),
              groupSeparator: MSXAppInfoManager().groupSeparator(),
              decimalDigits:
                  widget.onChainDetailModel?.chainCoinSymbol == 'SOL' ? 9 : 18,
            ),
          ],
        ));
  }

  //下单类型的组件
  Widget _getOrderType() {
    return Container(
      height: MSXUIConstants.px_24,
      padding: const EdgeInsets.only(left: 6, right: 10),
      margin: const EdgeInsets.only(top: MSXUIConstants.px_8),
      decoration: BoxDecoration(
          color: context.cvColors().bgThird,
          borderRadius: const BorderRadius.all(Radius.circular(MSXUIConstants.px_4))),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              showBasicDialog(
                  context: context,
                  title: _orderType.getTypeName(context),
                  content: _orderType.getCopyWriting(context),
                  positiveText: context.l10n().ok);
            },
            child: Container(
              height: double.infinity,
              padding: const EdgeInsets.only(left: MSXUIConstants.px_4, right: 6),
              child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxSpotEntrustTipIcon,
                      noDark: true),
                  width: MSXUIConstants.px_12,
                  height: MSXUIConstants.px_12),
            ),
          ),
          Expanded(
              child: Text(_orderType.getTypeName(context),
                  style: context.font14().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: MSXFontWeightXT.medium))),
          // SvgPicture.asset(
          //   context.asset(MsximageAsset.assetSvgMsxSpotArrowDropDown,
          //       noDark: true),
          //   width: 6,
          //   height: 4,
          //   colorFilter: ColorFilter.mode(
          //       context.cvColors().iconFillColor, BlendMode.srcATop),
          // )
        ],
      ),
    );
  }

  /// 买入卖出按钮
  Widget _getBuySellTypeWidget() {
    return CustomSlidingSegmentedControl<int>(
      height: 28,
      isStretch: true,
      initialValue: state,
      children: {
        0: AutoSizeText(context.l10n().flutter_buy,
            minFontSize: 8,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: context.font14().medium().copyWith(
                color: state == 0
                    ? context.cvColors().textWhite
                    : context.cvColors().textThird)),
        1: AutoSizeText(context.l10n().flutter_sell,
            minFontSize: 8,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: context.font14().medium().copyWith(
                color: state == 0
                    ? context.cvColors().textThird
                    : context.cvColors().textWhite)),
      },
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: context.cvColors().bgSecond,
      ),
      thumbDecoration: BoxDecoration(
        color: state == 0
            ? context.cvColors().positive
            : context.cvColors().negative,
        borderRadius: BorderRadius.circular(14),
      ),
      onValueChanged: (v) {
        if (state == 1) {
          MSXOnChainTracker.trackButtonClick(
            'OnChain切换到买入方向',
            screenName: '交易页面',
          );
          widget.onChanged.call(0);
          setState(() {
            state = 0;
          });
          clearData();
          clearSlider();
        } else {
          MSXOnChainTracker.trackButtonClick(
            'OnChain切换到卖出方向',
            screenName: '交易页面',
          );
          widget.onChanged.call(1);
          setState(() {
            state = 1;
          });
          clearData();
          clearSlider();
        }
      },
    );
  }

  // 滑块的计算
  void warehouseCalculation(int value) {
    String? orderAmount = '';
    String? tokenQuantity = '';

    /// 买入
    if (state == 0) {
      orderAmount = ((Decimal.parse(getAvailableAssets.doubleSubmit()) *
                  (Decimal.fromInt(value))) /
              (Decimal.parse('100')))
          .toDouble()
          .toString()
          .toDecimalString(
              scale: 8,
              isNeedGroupSeparator: false,
              mode: MSXRoundingMode.truncate);
    } else {
      tokenQuantity = ((Decimal.parse(getBalanceAssets.doubleSubmit()) *
                  (Decimal.fromInt(value))) /
              (Decimal.parse('100')))
          .toDouble()
          .toString()
          .toDecimalString(
              scale: 8,
              isNeedGroupSeparator: false,
              mode: MSXRoundingMode.truncate);
    }

    EasyDebounce.debounce(
        _debounceInputTextTag, const Duration(milliseconds: 300), () {
      if (state == 0) {
        if (orderAmount.isNullOrEmpty ||
            (orderAmount?.toDoubleOrNull() ?? 0) <= 0) {
          clearData();
          return;
        }
        controllerAmount.text = orderAmount ?? '';
        controllerAmount.selection = TextSelection(
            affinity: TextAffinity.downstream,
            extentOffset: controllerAmount.text.length,
            baseOffset: controllerAmount.text.length);
        //_requestOrderCalc(orderAmount: orderAmount);
      } else {
        if (tokenQuantity.isNullOrEmpty ||
            (tokenQuantity?.toDoubleOrNull() ?? 0) <= 0) {
          clearData();
          return;
        }
        controllerAmount.text = tokenQuantity ?? '';
        controllerAmount.selection = TextSelection(
            affinity: TextAffinity.downstream,
            extentOffset: controllerAmount.text.length,
            baseOffset: controllerAmount.text.length);
        //_requestOrderCalc(tokenQuantity: tokenQuantity);
      }
    });
  }

  @override
  void dispose() {
    _calcSubscription?.cancel();
    _stopCalcTimer();
    super.dispose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
      case LifecycleEvent.visible:
      case LifecycleEvent.active:
        _startCalcTimer();
        break;
      case LifecycleEvent.inactive:
      case LifecycleEvent.invisible:
      case LifecycleEvent.pop:
        _stopCalcTimer();
        break;
    }
  }

  /// 开启计算接口调用定时器
  void _startCalcTimer() {
    if (_timer != null) {
      return;
    }
    _timer = Timer.periodic(Duration(seconds: calcTimerInterval), (timer) {
      onChainTradeController.calcOrderEvent.add(null);
    });
  }

  /// 停止计算接口调用定时器
  void _stopCalcTimer() {
    if (_timer == null) {
      return;
    }
    _timer?.cancel();
    _timer = null;
  }
}
