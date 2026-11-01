import 'package:msx/msx_spot_trade/msx_controller/msx_spot_order_submission.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_pair_labels.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_available_balance.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_trade_controller.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_add_balance_option_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_select_spot_unit_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_spot_selected_order_type_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_trade_most_cb_dialog.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_change_unit_et.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';

import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_drop_list_view.dart';
import 'package:msx/msx_widgets/msx_measure_size.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_clear_input_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_click_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_order_type_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_state_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_math/msx_spot_limit_amount_math.dart';
import 'package:msx/msx_spot_trade/msx_math/msx_spot_trade_math.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_trade_submit_button.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_confirmation_dialog.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';
import 'package:msx/msx_widgets/msx_fee_deduction_info_sheet.dart';

///现货中间交易区域的左边下单区域组件
class MSXSpotTradeLeftWidget extends ConsumerStatefulWidget {
  const MSXSpotTradeLeftWidget(this.bizType,
      {super.key,
      this.product = MSXSpotProduct.spot,
      this.canPlaceSessionOrder,
      this.showSessionOrderRejection,
      this.state = 0,
      this.tradeController,
      this.orderType = MSXSpotDoOrderModel.limit,
      required this.keyOrderType,
      required this.onChanged,
      required this.orderTypeOnChanged,
      required this.depthClickController,
      required this.clearInputController,
      required this.precisionErrorBack,
      this.orderLayout,
      this.assets,
      this.spotTicker24h,
      this.convertUnit,
      this.currentSymbolConfig,
      this.stateChangeController,
      this.orderTypeChangeController,
      this.continuouslyPlacingOrders,
      this.nominalValueList,
      this.couponList,
      this.nftCurrencyId,
      required this.tickersChangeController,
      this.currentTickerSize,
      required this.symbolChangeController,
      required this.assetChangeController,
      required this.onRealHeightChange,
      this.doOrderComplete,
      this.tradeDeductionFeeModel,
      this.userVipInfoModel,
      this.vipModel});

  final MSXSpotTradeController? tradeController;

  final MSXSymbolChangeController symbolChangeController;
  final MSXAvailableChangeController assetChangeController;

  final String? orderLayout;

  final String? nftCurrencyId;

  final MSXBizType bizType;
  final MSXSpotProduct product;

  /// 读取页面当前时段状态；确认弹框返回后仍调用，避免使用打开时的旧状态。
  final bool Function(MSXSpotDoOrderModel type)? canPlaceSessionOrder;

  /// 休市时保留点击入口以提示原因，不代表允许提交订单。
  final bool Function()? showSessionOrderRejection;

  //折合价单位，ex:CNY
  final String? convertUnit;

  //买入状态:0 or 卖出状态:1
  final int state;

  //下单类型: 限价单、市价单、止盈止损、跟踪委托
  final MSXSpotDoOrderModel orderType;

  //买入卖出的按钮切换变化通知
  final ValueChanged<int> onChanged;

  //限价单，市价单的切换
  final ValueChanged<MSXSpotDoOrderModel> orderTypeOnChanged;

  /// 下单完成回调
  final VoidCallback? doOrderComplete;

  final GlobalKey keyOrderType;

  //可用资产
  final Map<String, MSXAvailable>? assets;

  //当前市场配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  ///当前市场的24h涨跌幅
  final MSXTickerModel? spotTicker24h;

  final MSXDepthClickController depthClickController;
  final MSXClearInputController clearInputController;

  final VoidCallback precisionErrorBack;

  final MSXStateChangeController? stateChangeController;
  final MSXOrderTypeChangeController? orderTypeChangeController;

  ///连续下单
  final bool? continuouslyPlacingOrders;

  final List<String>? nominalValueList;

  ///nft的券列表
  final List<MSXCouponModel>? couponList;

  final MSXTickersChangeController tickersChangeController;

  final double? currentTickerSize; //步进

  final VoidCallbackType<double> onRealHeightChange;

  final MSXTradeDeductionFeeModel? tradeDeductionFeeModel;
  final MSXUserVipInfoModel? userVipInfoModel;
  final MSXVipModel? vipModel;

  @override
  ConsumerState<MSXSpotTradeLeftWidget> createState() {
    return MSXSpotTradeLeftWidgetState();
  }
}

class MSXSpotTradeLeftWidgetState
    extends ConsumerState<MSXSpotTradeLeftWidget>
    with TickerProviderStateMixin {
  late int state; //是否是买入的状态，0：买入按钮点击状态，1：卖出按钮点击状态
  late MSXSpotDoOrderModel _orderType; //限价单 or 市价单，止盈止损，跟踪委托

  late final _spotTradeRepository = MSXSpotTradeRepository(product: widget.product);
  // 普通现货和 RWA 共用请求状态；页面退出时释放 loading，晚到的回调不再重复关闭。
  final _orderSubmission = MSXSpotOrderSubmission(
    showLoading: () => MSXLoading.show(dismissOnTap: false),
    dismissLoading: () => MSXLoading.dismiss(),
  );

  final focusNodePrice = FocusNode();
  final focusNodeAmount = FocusNode();
  final focusNodeVol = FocusNode();
  final focusNodeTrigger = FocusNode();
  final focusNodeAmplitude = FocusNode(); //回调幅度百分比
  final focusNodeAmplitudeValue = FocusNode(); //回调幅度
  final focusNodeActivationPrice = FocusNode(); //激活价格

  final controllerPrice = TextEditingController();
  final controllerAmount = TextEditingController();
  final controllerVol = TextEditingController();
  final controllerTrigger = TextEditingController();
  final controllerAmplitude = TextEditingController();
  final controllerAmplitudeValue = TextEditingController();
  final controllerActivationPrice = TextEditingController();

  // final btcsnAmountGlobalKey = GlobalKey();

  //输入框的折合价
  String? convertPrice;

  //是否已经给价格输入框塞最新价了
  bool isSetPriceInput = false;

  final GlobalKey<MSXJCDiamondNodeSlisderState> _slisderStateKey = GlobalKey();

  late AnimationController _priceAnimationController;
  late AnimationController _amountAnimationController;
  late AnimationController _triggerAnimationController;

  //nft
  String totalFee = '0';
  String totalAddFee = '0';

  //已选择的coupon 的nftId
  String? haveChooseNftId;

  bool _tickerSizeConform = true; //数量输入框输入内容是否满足条件

  String? _autoAdjustAmount; //自动调整的数值

  String? _estimatedFeeValue; //预估手续费

  bool isSliding = false; // 滑块正在滑动中

  late MSXSpotTradeController spotTradeController;

  ///跟踪委托相关
  MSXJCFuturesTrackType _trackType = MSXJCFuturesTrackType.ratio; //比例还是价距

  void setSymbolLastPrice(String? lastPrice, String? symbol) {
    if (symbol == widget.currentSymbolConfig?.symbol) {
      isSetPriceInput = true;
      lastPrice?.let((self) {
        controllerPrice.text =
            self.doubleSubmit().toDecimalString(isNeedGroupSeparator: false)!;
        controllerPrice.selection = TextSelection(
            affinity: TextAffinity.downstream,
            extentOffset: controllerPrice.text.length,
            baseOffset: controllerPrice.text.length);
        _canBuyOrCanSell();
      });
    }
  }

  ///获取可用，现货或者当前币种的可用资产，杠杆获取当前市场的可用资产
  MSXAvailable? getAvailableAssets({String? coin}) {
    if (widget.bizType == MSXBizType.spot) {
      return widget.assets?[coin];
    }
    return widget.assets?[widget.currentSymbolConfig?.symbol];
  }

  /// 记录下单校验上下文，定位资产未加载、币种不匹配和金额换算异常。
  /// 仅记录当前订单所需的诊断数值，不输出 token 或完整账户数据。
  void _logOrderBalanceCheck({
    required String stage,
    required String assetKey,
    required String? available,
    required String orderValue,
  }) {
    logger.i(
      '[spot-order-balance] stage=$stage '
      'symbol=${widget.currentSymbolConfig?.symbol} '
      'base=${widget.currentSymbolConfig?.baseCurrency} '
      'quote=${widget.currentSymbolConfig?.quoteCurrency} '
      'bizType=${widget.bizType.value} '
      'side=${state == 0 ? 'BUY' : 'SELL'} '
      'orderType=$_orderType amountIndex=$amountIndex '
      'assetKey=$assetKey available=$available orderValue=$orderValue '
      'assetFound=${widget.assets?.containsKey(assetKey) == true}',
    );
  }

  //设置数量输入框里的值
  void setSymbolAmount(String? amount, String? symbol) {
    if (amount.isNullOrEmpty) {
      controllerAmount.text = '';
      _mathEstimatedFee();
    }
    if (((_orderType == MSXSpotDoOrderModel.market ||
                _orderType == MSXSpotDoOrderModel.tracking) &&
            amountIndex == 1) ||
        symbol != widget.currentSymbolConfig?.symbol ||
        amount.isNullOrEmpty) {
      return;
    }
    var number = amount;
    if (state == 0) {
      if (Decimal.parse(amount!) > Decimal.parse(canBuy ?? '0')) {
        number = canBuy;
      } else {
        number = amount;
      }
    } else {
      var aviAmount =
          getAvailableAssets(coin: widget.currentSymbolConfig?.baseCurrency)
              ?.baseAvailable;
      if (Decimal.parse(amount!) > Decimal.parse(aviAmount ?? '0')) {
        number = aviAmount;
      } else {
        number = amount;
      }
    }
    number?.let((self) {
      String readyAmount = self;
      var boolTickerSizeConform = _spotTradeRepository.tickerSizeConform(
          input: readyAmount, tickerSize: widget.currentTickerSize);
      if (!boolTickerSizeConform) {
        _spotTradeRepository
            .autoAdjustAmount(
                input: readyAmount, tickerSize: widget.currentTickerSize)
            ?.let((self2) {
          readyAmount = self2;
        });
      }

      controllerAmount.text = readyAmount.toDouble() == 0
          ? ''
          : readyAmount.doubleSubmit().toDecimalString(
              scale: widget.currentSymbolConfig?.quantityPrecision ?? 8,
              mode: MSXRoundingMode.floor,
              isNeedGroupSeparator: false)!;
      _mathEstimatedFee();
      controllerAmount.selection = TextSelection(
          affinity: TextAffinity.downstream,
          extentOffset: controllerAmount.text.length,
          baseOffset: controllerAmount.text.length);
      totalTransactionAmount().then((value) {
        value?.let((self) {
          controllerVol.text = self;
          controllerVol.selection = TextSelection(
              affinity: TextAffinity.downstream,
              extentOffset: controllerVol.text.length,
              baseOffset: controllerVol.text.length);
        });
      });
    });
  }

  @override
  void initState() {
    super.initState();
    spotTradeController = widget.tradeController ?? Get.find<MSXSpotTradeController>();
    // controllerActivationPrice.addListener(() {
    //   if (controllerActivationPrice.text.isNotEmpty) {
    //     if (controllerActivationPrice.text.toDouble() > 1000000) {
    //       controllerActivationPrice.text = '1000000';
    //     }
    //   }
    // });
    isSetPriceInput = false;
    focusNodePrice.addListener(() {
      setState(() {});
    });
    widget.assetChangeController.addListener(() {
      _canBuyOrCanSell();
    });
    focusNodeActivationPrice.addListener(() {
      if (!focusNodeActivationPrice.hasFocus) {
        if (controllerActivationPrice.text.isNotEmpty) {
          if (widget.currentSymbolConfig?.pricePrecision != null) {
            var result = (Decimal.parse('1') /
                    Decimal.parse('10')
                        .pow(widget.currentSymbolConfig?.pricePrecision ?? 0)
                        .toDecimal() *
                    Decimal.parse('10').pow(0))
                .toDecimal()
                .toDouble();
            if (controllerActivationPrice.text.toDouble() < result) {
              controllerActivationPrice.text = result.toString();
            }
          }
        }
      }
    });
    controllerAmplitude.addListener(() {
      if (controllerAmplitude.text.isNotEmpty) {
        if (controllerAmplitude.text.toDouble() > 99.9) {
          controllerAmplitude.text = '99.9';
        }
      }
    });
    focusNodeAmplitude.addListener(() {
      if (!focusNodeAmplitude.hasFocus) {
        if (controllerAmplitude.text.isNotEmpty) {
          if (controllerAmplitude.text.toDouble() < 0.1) {
            controllerAmplitude.text = '0.1';
          }
        }
      }
    });
    controllerAmplitudeValue.addListener(() {
      if (controllerAmplitudeValue.text.isNotEmpty) {
        var close = widget.spotTicker24h?.close;
        if (close.isNotNullOrEmpty == true) {
          if (controllerAmplitudeValue.text.toDouble() > close!.toDouble()) {
            controllerAmplitudeValue.text = close;
          }
        }
      }
    });
    focusNodeAmplitudeValue.addListener(() {
      if (!focusNodeAmplitudeValue.hasFocus) {
        if (controllerAmplitudeValue.text.isNotEmpty) {
          var result = (Decimal.parse('1') /
                  Decimal.parse('10')
                      .pow(widget.currentSymbolConfig?.pricePrecision ?? 16)
                      .toDecimal())
              .toDecimal();
          if (controllerAmplitudeValue.text.toDouble() < result.toDouble()) {
            controllerAmplitudeValue.text = result.toDouble().toString();
          }
        }
      }
    });
    // focusNodeAmplitudeValue.addListener(() {
    //   if (!focusNodeAmplitudeValue.hasFocus) {
    //     if (controllerAmplitudeValue.text.isNotEmpty) {
    //       var min = widget.currentSymbolConfig?.pricePrecision ?? 16;
    //       if (controllerAmplitudeValue.text.toDouble() < min) {
    //         var result =
    //             (Decimal.parse('1') / Decimal.parse('10').pow(min).toDecimal())
    //                 .toDecimal();
    //         result
    //             .toDouble()
    //             .toDecimalString(scale: min)
    //             ?.doubleSubmit()
    //             .let((self) {
    //           controllerAmplitudeValue.text = self;
    //         });
    //       }
    //     }
    //   }
    // });
    widget.symbolChangeController.addListener(() {
      if (widget.symbolChangeController.bizType == MSXBizType.onChain) {
        return;
      }
      _autoAdjustAmount = null;
      _estimatedFeeValue = null;
      controllerTrigger.text = '';
      controllerActivationPrice.text = '';
    });
    _priceAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100), // 动画持续时间
    );
    _triggerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100), // 动画持续时间
    );
    _amountAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100), // 动画持续时间
    );
    state = widget.state;
    _orderType = widget.orderType;

    widget.clearInputController.addListener(() {
      controllerPrice.text = '';
      controllerAmount.text = '';
      controllerVol.text = '';
      isSetPriceInput = false;
      controllerAmplitude.clear();
      controllerAmplitudeValue.clear();
      clearSlider();
      _mathEstimatedFee();
    });
    widget.stateChangeController?.addListener(() {
      setState(() {
        state = widget.stateChangeController?.side == 'SELL' ? 1 : 0;
      });
    });
    widget.orderTypeChangeController?.addListener(() {
      setState(() {
        _orderType = widget.orderTypeChangeController?.orderType ??
            MSXSpotDoOrderModel.limit;
      });
    });
    widget.depthClickController.addListener(() {
      var price = widget.depthClickController.mLastPrice;
      var symbol = widget.depthClickController.mSymbol;
      var amount = widget.depthClickController.mAmount;
      bool isUserClick = widget.depthClickController.mIsUserClick ?? false;
      if (symbol == widget.currentSymbolConfig?.symbol) {
        if (price.isNotNullOrEmpty) {
          setSymbolLastPrice(price, symbol);
          if (isUserClick) {
            _priceAnimationController.forward();
            // 触发点击按钮的振动反馈
            HapticFeedback.lightImpact();
          }
        }
        if (amount.isNotNullOrEmpty) {
          _onlyCanBuyOrCanSell();
          setSymbolAmount(amount, symbol);
          _amountAnimationController.forward();
        }
        if (amount == '0') {
          Decimal aviAmount;
          if (state == 0) {
            aviAmount = Decimal.parse(getAvailableAssets(
                        coin: widget.currentSymbolConfig?.quoteCurrency)
                    ?.quoteAvailable ??
                '0');
          } else {
            aviAmount = Decimal.parse(getAvailableAssets(
                        coin: widget.currentSymbolConfig?.baseCurrency)
                    ?.baseAvailable ??
                '0');
          }
          var amountTemp = aviAmount / Decimal.parse(price ?? '1');
          amountTemp
              .toDouble()
              .toDecimalString(
                  scale: widget.currentSymbolConfig?.quantityPrecision ?? 8,
                  mode: MSXRoundingMode.floor,
                  isNeedGroupSeparator: false)
              ?.let((self) {
            setSymbolAmount(self, symbol);
          });
        }
      }
    });
    //价格输入框的监听
    controllerPrice.addListener(() {
      if (_orderType == MSXSpotDoOrderModel.limit ||
          _orderType == MSXSpotDoOrderModel.profitLoss) {
        setState(() {
          convertPrice = _spotTradeRepository.coinConvertAmount(
              widget.currentSymbolConfig?.quoteCurrency,
              controllerPrice.text.isNullOrEmpty
                  ? '0'
                  : controllerPrice.text.doubleSubmit());
        });
      }
      if (state == 1) {
        _mathEstimatedFee();
      }
      totalTransactionAmount().then((value) {
        value?.let((self) {
          controllerVol.text = self;
          controllerVol.selection = TextSelection(
              affinity: TextAffinity.downstream,
              extentOffset: controllerVol.text.length,
              baseOffset: controllerVol.text.length);
        });
      });
      _canBuyOrCanSell();
    });
    //数量输入框的监听
    controllerAmount.addListener(() {
      if (focusNodeAmount.hasFocus) {
        _mathEstimatedFee();
        clearSlider();
        totalTransactionAmount().then((value) {
          value?.let((self) {
            controllerVol.text = self;
            controllerVol.selection = TextSelection(
                affinity: TextAffinity.downstream,
                extentOffset: controllerVol.text.length,
                baseOffset: controllerVol.text.length);
          });
        });
      }
      if (((_orderType == MSXSpotDoOrderModel.market ||
                  _orderType == MSXSpotDoOrderModel.tracking) &&
              amountIndex == 1) ||
          isSliding) {
        return;
      }
      setState(() {
        _tickerSizeConform = _spotTradeRepository.tickerSizeConform(
            input: controllerAmount.text.toString().doubleSubmit(),
            tickerSize: widget.currentTickerSize);
        if (!_tickerSizeConform) {
          _autoAdjustAmount = _spotTradeRepository.autoAdjustAmount(
              input: controllerAmount.text.toString().doubleSubmit(),
              tickerSize: widget.currentTickerSize);
        } else {
          _autoAdjustAmount = null;
        }
      });
    });
    focusNodeAmount.addListener(() {
      if ((_orderType == MSXSpotDoOrderModel.market ||
              _orderType == MSXSpotDoOrderModel.tracking) &&
          amountIndex == 1) {
        return;
      }
      if (controllerAmount.text.isEmpty) {
        return;
      }
      if (focusNodeAmount.hasFocus) {
      } else {
        setState(() {
          _tickerSizeConform = true;
        });
        if (_autoAdjustAmount == null) {
          return;
        }
        controllerAmount.text = _autoAdjustAmount!;
        _mathEstimatedFee();
        totalTransactionAmount().then((value) {
          value?.let((self) {
            controllerVol.text = self;
            controllerVol.selection = TextSelection(
                affinity: TextAffinity.downstream,
                extentOffset: controllerVol.text.length,
                baseOffset: controllerVol.text.length);
          });
        });
      }
    });
    focusNodeVol.addListener(() {
      if (controllerVol.text.isEmpty) {
        return;
      }
      if (focusNodeAmount.hasFocus) {
      } else {
        setState(() {
          _tickerSizeConform = true;
        });
        if (_autoAdjustAmount == null) {
          return;
        }
        controllerAmount.text = _autoAdjustAmount!;
        _mathEstimatedFee();
        totalTransactionAmount().then((value) {
          value?.let((self) {
            controllerVol.text = self;
            controllerVol.selection = TextSelection(
                affinity: TextAffinity.downstream,
                extentOffset: controllerVol.text.length,
                baseOffset: controllerVol.text.length);
          });
        });
      }
    });
    //成交额输入框的监听
    controllerVol.addListener(() {
      if (focusNodeVol.hasFocus) {
        clearSlider();
        totalTransactionQuantity().then((value) {
          value?.let((self) {
            controllerAmount.text = self;
            _mathEstimatedFee();
          });
        });
      }
    });
  }

  // 让滑块置0
  void clearSlider() {
    _slisderStateKey.currentState?.updateValue(0);
  }

  /// 成交额小数位：价格精度 + 数量精度。配置缺失时沿用原来的兜底位数。
  int _turnoverDecimalDigits({int fallback = 18}) {
    return widget.currentSymbolConfig
            ?.turnoverDecimalDigits(fallback: fallback) ??
        fallback;
  }

  //计算交易额（根据输入的数量计算） = 价格 * 数量 (进位保留精度)
  Future<String?> totalTransactionAmount() async {
    Decimal? price = Decimal.tryParse(controllerPrice.text.doubleSubmit());
    Decimal? num = Decimal.tryParse(controllerAmount.text.doubleSubmit());
    Decimal total = (price ?? Decimal.zero) * (num ?? Decimal.zero);
    if (total == Decimal.zero && (num == null || price == null)) {
      return '';
    }
    if (total == Decimal.zero) {
      return '0';
    }
    return total.toString().toDecimalString(
        scale: _turnoverDecimalDigits(),
        mode: state == 0 ? MSXRoundingMode.ceil : MSXRoundingMode.floor,
        isNeedGroupSeparator: false);
  }

  // 成交额反算数量时向上对齐数量步进，输入成交额保持不变。
  Future<String?> totalTransactionQuantity() async {
    return MSXSpotLimitAmountMath.quantityFromQuote(
      quoteAmount: controllerVol.text.doubleSubmit(),
      price: controllerPrice.text.doubleSubmit(),
      quantityScale: widget.currentSymbolConfig?.quantityPrecision ?? 18,
      tickerSize: widget.currentTickerSize,
    );
  }

  @override
  Widget build(BuildContext context) {
    // if (widget.assets != null) {
    //   _canBuyOrCanSell();
    // }
    return _getLeftBody();
  }

  Widget _getLeftBody() {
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
            // mainAxisAlignment: MainAxisAlignment.,
            children: [
              _getBuySellTypeWidget(),
              _getOrderType(),
              // _getTrackTypeWidget(),
              // _getAmplitudeWidget(),
              // _getTriggerInput(),
              _getPriceInput(),
              // _getEquivalent(),
              _getAmountInput(),
              _errorTip(),
              _customSlider(),
              _getVolumeInout(),
              // _getActivationPriceWidget(),
              Visibility(
                  visible: MSXUserInfoManager().isLogin(),
                  child: _feeDiscount()),
              _getCanBuyOrSell(),
              _getAvailable(),
              // Visibility(visible: state == 0, child: _nftFeeTotalLayout()),
              _getBtn()
            ],
          ),
        ),
      ],
    );
  }

  bool _activationPriceCb = false; //是否打开激活价格的输入框

  //激活价格的widget
  Widget _getActivationPriceWidget() {
    return Visibility(
      visible: _orderType == MSXSpotDoOrderModel.tracking,
      child: Container(
        margin: EdgeInsets.only(bottom: _activationPriceCb ? 10 : 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                MSXCheckboxView(
                  value: _activationPriceCb,
                  title: context.l10n().futures_activate_price,
                  textStyle: context.h4().copyWith(
                      height: 1,
                      color: context.cvColors().blackWhiteA60,
                      fontWeight: FontWeight.w400),
                  onChanged: (value) {
                    setState(() {
                      _activationPriceCb = !_activationPriceCb;
                    });
                  },
                ),
                InkWell(
                  onTap: () {
                    showBasicDialog(
                        context: context,
                        title: context.l10n().futures_activate_price,
                        content: context.l10n().futures_activate_price_tips,
                        positiveText: context.l10n().i_know);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(left: 3),
                    child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxSpotInfoIcon),
                        width: 14,
                        height: 14),
                  ),
                ),
              ],
            ),
            Visibility(
              visible: _activationPriceCb,
              child: const SizedBox(
                height: 12,
              ),
            ),
            Visibility(
              visible: _activationPriceCb,
              child: MSXChangeUnitEt(
                maxAccuracy: widget.currentSymbolConfig?.pricePrecision ?? 16,
                hintText: context.l10n().futures_activate_price,
                focusNode: focusNodeActivationPrice,
                controller: controllerActivationPrice,
                unit: '',
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _errorTip() {
    return Offstage(
        offstage: _tickerSizeConform,
        child: Container(
          margin: const EdgeInsets.only(top: 2),
          child: Text(
            context.l10n().integer_multiple_error_tip.format([
              _autoAdjustAmount?.toDecimalString() ?? '',
              widget.currentTickerSize.toString().toDecimalString() ?? ''
            ]),
            style: context.h6().copyWith(color: context.cvColors().red),
          ),
        ));
  }

  ///nft 显示的手续费率和总额组件
  Widget _nftFeeTotalLayout() {
    String showFee = '${(widget.vipModel?.takerFeeRate ?? 0) * 100}%';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().trading_fee.format([showFee]),
                style: context.h5(),
              ),
              Text(
                '${totalFee.toDecimalString(
                    // minDigits: pricePrecision,
                    // scale: pricePrecision,
                    mode: MSXRoundingMode.ceil)} ${widget.currentSymbolConfig?.quoteCurrency?.toUpperCase()}',
                style: context
                    .h5()
                    .copyWith(color: context.cvColors().textFirst),
              )
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().btcsn_total,
                style: context.h5(),
              ),
              Text(
                '${totalAddFee.toDecimalString(
                    // minDigits: pricePrecision,
                    // scale: pricePrecision,
                    mode: MSXRoundingMode.ceil)} ${widget.currentSymbolConfig?.quoteCurrency?.toUpperCase()}',
                style: context
                    .h5()
                    .copyWith(color: context.cvColors().textFirst),
              )
            ],
          )
        ],
      ),
    );
  }

  //滑块
  Widget _customSlider() {
    var screenWidth = (MediaQuery.of(context).size.width - 32) * 99 / 176;
    var sliderWidth = screenWidth.toDecimalString(
            minDigits: 0, scale: 0, isNeedGroupSeparator: false) ??
        '0';
    return Container(
      height: 50,
      color: context.cvColors().bgFirst,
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
          if (value != 0) {
            warehouseCalculation(value);
          } else {
            controllerAmount.text = '';
            _mathEstimatedFee();
          }
          if (_orderType == MSXSpotDoOrderModel.limit ||
              _orderType == MSXSpotDoOrderModel.profitLoss) {
            totalTransactionAmount().then((value) => value?.let((self) {
                  controllerVol.text = self;
                  controllerVol.selection = TextSelection(
                      affinity: TextAffinity.downstream,
                      extentOffset: controllerVol.text.length,
                      baseOffset: controllerVol.text.length);
                }));
          }
          if ((_orderType == MSXSpotDoOrderModel.market ||
                  _orderType == MSXSpotDoOrderModel.tracking) &&
              amountIndex == 1) {
            return;
          }
          _tickerSizeConform = _spotTradeRepository.tickerSizeConform(
              input: controllerAmount.text.toString().doubleSubmit(),
              tickerSize: widget.currentTickerSize);
          if (!_tickerSizeConform) {
            _autoAdjustAmount = _spotTradeRepository.autoAdjustAmount(
                input: controllerAmount.text.toString().doubleSubmit(),
                tickerSize: widget.currentTickerSize);
          } else {
            _autoAdjustAmount = null;
          }
        },
      ),
    );
  }

  bool canOnClickNft() {
    if (controllerPrice.text.isEmpty) {
      XCMToast.warning(context.l10n().input_price); //请输入委托价
      return false;
    }
    if (controllerAmount.text.isEmpty ||
        controllerAmount.text.doubleSubmit().toDouble() == 0) {
      XCMToast.warning(context.l10n().input_number);
      return false;
    }
    if (state == 0) {
      Decimal canUse = Decimal.parse(
          getAvailableAssets(coin: widget.currentSymbolConfig?.quoteCurrency)
                  ?.quoteAvailable ??
              '0');
      if (Decimal.parse(totalAddFee) > canUse) {
        popOrderFail(context);
        return false;
      }
    }
    return true;
  }

  //判断资产可足的方法，子组件调用父组件的方法
  bool canOnclick() {
    if (!_checkSessionOrder()) return false;
    // 检查集合竞价是否可下单
    if (_isListingUnEnbleOrder()) {
      XCMToast.warning(context.l10n().trade_listing_wait_open); // 等待开盘
      return false;
    }
    
    if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
      showBasicDialog(
          context: context,
          title: context.l10n().tips,
          content: context.l10n().creat_password_tips,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().go_create,
          positiveOnPressed: () {
            context.popHybrid();
            MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
          });
      return false;
    }
    if ((_orderType == MSXSpotDoOrderModel.limit ||
            _orderType == MSXSpotDoOrderModel.profitLoss) &&
        controllerPrice.text.isEmpty) {
      XCMToast.warning(context.l10n().input_price); //请输入委托价
      return false;
    }
    if (_orderType == MSXSpotDoOrderModel.profitLoss &&
        controllerTrigger.text.isEmpty) {
      XCMToast.warning(context.l10n().jc_enter_trigger_price); //请输入触发价
      return false;
    }
    if (!_tickerSizeConform && _autoAdjustAmount != null) {
      _autoAdjustAmount?.let((self) {
        controllerAmount.text = self;
        _mathEstimatedFee();
      });

      String? vol;
      Decimal? price = Decimal.tryParse(controllerPrice.text.doubleSubmit());
      Decimal? num = Decimal.tryParse(controllerAmount.text.doubleSubmit());
      Decimal total = (price ?? Decimal.zero) * (num ?? Decimal.zero);
      if (total == Decimal.zero && (num == null || price == null)) {
        vol = '';
      }
      if (total == Decimal.zero) {
        vol = '0';
      }
      vol = total.toString().toDecimalString(
          scale: _turnoverDecimalDigits(),
          mode: state == 0 ? MSXRoundingMode.ceil : MSXRoundingMode.floor,
          isNeedGroupSeparator: false);
      vol?.let((self) {
        controllerVol.text = self;
        controllerVol.selection = TextSelection(
            affinity: TextAffinity.downstream,
            extentOffset: controllerVol.text.length,
            baseOffset: controllerVol.text.length);
      });
    }

    if (_orderType == MSXSpotDoOrderModel.tracking) {
      if (_trackType == MSXJCFuturesTrackType.ratio) {
        if (controllerAmplitude.text.isEmpty) {
          XCMToast.warning(context.l10n().futures_tracking_ratio_tips);
          return false;
        }
      } else {
        if (controllerAmplitudeValue.text.isEmpty) {
          XCMToast.warning(context.l10n().futures_tracking_distance_tips);
          return false;
        }
      }
      if (_activationPriceCb && controllerActivationPrice.text.isEmpty) {
        XCMToast.warning(context.l10n().futures_activation_price_tips);
        return false;
      }
    }
    if (controllerAmount.text.isEmpty ||
        controllerAmount.text.doubleSubmit().toDouble() == 0) {
      if (_orderType == MSXSpotDoOrderModel.market ||
          _orderType == MSXSpotDoOrderModel.tracking) {
        if (amountIndex == 0) {
          XCMToast.warning(context.l10n().input_number);
        } else {
          XCMToast.warning(context.l10n().input_money); //请输入金额
        }
      } else {
        XCMToast.warning(context.l10n().input_number); //请输入委托量
      }
      return false;
    }

    logger.i(
      '[spot-order-input] symbol=${widget.currentSymbolConfig?.symbol} '
      'base=${widget.currentSymbolConfig?.baseCurrency} '
      'quote=${widget.currentSymbolConfig?.quoteCurrency} '
      'side=${state == 0 ? 'BUY' : 'SELL'} bizType=${widget.bizType.value} '
      'orderType=$_orderType amountIndex=$amountIndex '
      'amount=${controllerAmount.text.doubleSubmit()} '
      'price=${controllerPrice.text.doubleSubmit()} '
      'volume=${controllerVol.text.doubleSubmit()} '
      'assetKeys=${widget.assets?.keys.toList() ?? const <String>[]}',
    );

    if (_orderType != MSXSpotDoOrderModel.market &&
        _orderType != MSXSpotDoOrderModel.tracking) {
      //限价
      Decimal? num = Decimal.tryParse(controllerAmount.text.doubleSubmit());
      if (state == 0) {
        // 买入按实际提交的价格和数量校验余额，但不覆盖用户输入的成交额。
        final price =
            Decimal.tryParse(controllerPrice.text.doubleSubmit()) ?? Decimal.zero;
        final total = price * (num ?? Decimal.zero);
        Decimal canUse = Decimal.parse(
            getAvailableAssets(coin: widget.currentSymbolConfig?.quoteCurrency)
                    ?.quoteAvailable ??
                '0');
        _logOrderBalanceCheck(
          stage: 'limit-buy',
          assetKey: widget.currentSymbolConfig?.quoteCurrency ?? '',
          available: getAvailableAssets(
            coin: widget.currentSymbolConfig?.quoteCurrency,
          )?.quoteAvailable,
          orderValue: total.toString(),
        );
        if (total > canUse) {
          popOrderFail(context);
          return false;
        }
      } else {
        //卖出
        Decimal canUse = Decimal.parse(
            getAvailableAssets(coin: widget.currentSymbolConfig?.baseCurrency)
                    ?.baseAvailable ??
                '0');
        _logOrderBalanceCheck(
          stage: 'limit-sell',
          assetKey: widget.currentSymbolConfig?.baseCurrency ?? '',
          available: getAvailableAssets(
            coin: widget.currentSymbolConfig?.baseCurrency,
          )?.baseAvailable,
          orderValue: (num ?? Decimal.zero).toString(),
        );
        if ((num ?? Decimal.zero) > canUse) {
          popOrderFail(context);
          return false;
        }
      }
    } else {
      //市价
      Decimal value = Decimal.tryParse(controllerAmount.text.doubleSubmit()) ??
          Decimal.zero;
      if (state == 0) {
        Decimal canUseBuy = Decimal.parse(
            getAvailableAssets(coin: widget.currentSymbolConfig?.quoteCurrency)
                    ?.quoteAvailable ??
                '0');
        if (amountIndex == 0) {
          //输入的是数量
          Decimal lastPrice = Decimal.parse(widget.spotTicker24h?.close ?? '0');
          Decimal volume = value * lastPrice;
          _logOrderBalanceCheck(
            stage: 'market-buy-by-quantity',
            assetKey: widget.currentSymbolConfig?.quoteCurrency ?? '',
            available: getAvailableAssets(
              coin: widget.currentSymbolConfig?.quoteCurrency,
            )?.quoteAvailable,
            orderValue: volume.toString(),
          );
          if (volume > canUseBuy) {
            popOrderFail(context);
            return false;
          }
        }
        if (amountIndex == 1) {
          //输入的是成交额
          _logOrderBalanceCheck(
            stage: 'market-buy-by-quote-amount',
            assetKey: widget.currentSymbolConfig?.quoteCurrency ?? '',
            available: getAvailableAssets(
              coin: widget.currentSymbolConfig?.quoteCurrency,
            )?.quoteAvailable,
            orderValue: value.toString(),
          );
          if (value > canUseBuy) {
            popOrderFail(context);
            return false;
          }
        }
      } else {
        Decimal canUseSell = Decimal.parse(
            getAvailableAssets(coin: widget.currentSymbolConfig?.baseCurrency)
                    ?.baseAvailable ??
                '0');
        if (amountIndex == 0) {
          _logOrderBalanceCheck(
            stage: 'market-sell-by-quantity',
            assetKey: widget.currentSymbolConfig?.baseCurrency ?? '',
            available: getAvailableAssets(
              coin: widget.currentSymbolConfig?.baseCurrency,
            )?.baseAvailable,
            orderValue: value.toString(),
          );
          if (value > canUseSell) {
            popOrderFail(context);
            return false;
          }
        }
        if (amountIndex == 1) {
          Decimal lastPrice = Decimal.parse(widget.spotTicker24h?.close ?? '0');
          var amount = value / lastPrice;
          var digit = widget.currentSymbolConfig?.baseCurrencyPrecision ?? 18;
          var amountValue = amount.toDouble().toString().toDecimalString(
                  minDigits: digit,
                  scale: digit,
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.ceil) ??
              '0';
          _logOrderBalanceCheck(
            stage: 'market-sell-by-quote-amount',
            assetKey: widget.currentSymbolConfig?.baseCurrency ?? '',
            available: getAvailableAssets(
              coin: widget.currentSymbolConfig?.baseCurrency,
            )?.baseAvailable,
            orderValue: amountValue,
          );
          if (Decimal.parse(amountValue.doubleSubmit()) > canUseSell) {
            popOrderFail(context);
            return false;
          }
        }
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
            ? widget.currentSymbolConfig?.quoteCurrency
            : widget.currentSymbolConfig?.baseCurrency,
        bizType: widget.bizType,
        product: widget.product,
        symbol: widget.currentSymbolConfig?.symbol);
  }

  /// 检查是否集合竞价可下单
  /// 返回 true 表示禁止下单
  /// 返回 false 表示允许下单
  bool _isListingUnEnbleOrder() {
    final config = widget.currentSymbolConfig;
    
    // 非集合竞价状态，允许下单
    if (config?.isListing != 1) return false;
    
    final currentTime = DateTime.now().millisecondsSinceEpoch;
    final listingStartTime = config?.listingStartTime ?? 0;
    final listingEndTime = config?.listingEndTime ?? 0;
    
    // 集合竞价开始前（currentTime < listingStartTime）：禁止下单，返回 true
    if (currentTime < listingStartTime) {
      return true;
    }
    
    // 集合竞价期间（listingStartTime <= currentTime <= listingEndTime）：允许下单，返回 false
    if (listingStartTime <= currentTime && currentTime <= listingEndTime) {
      return false;
    }
    
    // 集合竞价结束后（currentTime > listingEndTime）：禁止下单，返回 true
    return true;
  }

  bool _tradeMostTipCb = false;

  ///限价下单的风险提示
  Future<bool> tradeMostTip({required VoidCallback mostBack}) async {
    if (spotTradeController.isListing.value) {
      return true;
    }
    if (_orderType == MSXSpotDoOrderModel.limit ||
        _orderType == MSXSpotDoOrderModel.profitLoss) {
      Decimal price =
          Decimal.tryParse(controllerPrice.text.doubleSubmit()) ?? Decimal.zero;
      Decimal lastPrice = Decimal.parse(widget.spotTicker24h?.close ?? '1');
      var coefficient = ((price - lastPrice) / lastPrice).toDouble();
      if ((coefficient > 0.05 && state == 0) ||
          (coefficient < -0.05 && state == 1)) {
        int? mostTime = await MSXSpotTradePrefs.getMostTime(
            bizType: widget.bizType,
            mostTrade: state == 0 ? MSXMostTrade.most : MSXMostTrade.less);
        if (mostTime != null) {
          if (DateTime.now().millisecondsSinceEpoch - mostTime >
              (MSXAppInfoManager().isTestPackage()
                  ? 5 * 60 * 1000
                  : 60 * 60 * 1000)) {
            mostBack.call();
            return false;
          } else {
            return true;
          }
        } else {
          mostBack.call();
          return false;
        }
      } else {
        return true;
      }
    } else {
      return true;
    }
  }

  bool get _sessionAllowsOrder => widget.canPlaceSessionOrder?.call(_orderType) ?? true;

  // 休市市价单通过点击解释原因；确认期间状态变化也必须提示并拦截。
  bool _checkSessionOrder() {
    if (_sessionAllowsOrder) return true;
    if (widget.showSessionOrderRejection?.call() == true) {
      XCMToast.message(context.l10n().rwa_spot_closed_market_order_tip);
    }
    return false;
  }

  // 登录/买卖按钮只监听提交状态；实际请求期间旋转并禁用重复点击，不刷新盘口。
  Widget _getBtn() {
    return Container(
      margin: const EdgeInsets.only(top: MSXUIConstants.px_16),
      child: ValueListenableBuilder<bool>(
        valueListenable: _orderSubmission,
        builder: (context, submitting, child) => MSXTradeSubmitButton(
          isSubmitting: submitting,
          state: state,
          isPause: (!_sessionAllowsOrder && widget.showSessionOrderRejection?.call() != true) || widget.currentSymbolConfig?.tradingEnabled == false || _isListingUnEnbleOrder(),
          currentSymbolConfig: widget.currentSymbolConfig,
          canOnClick: canOnclick,
          // coinList: widget.coinList,
          callBack: () {
            FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Begin_Checkout);
            tradeMostTip(mostBack: () {
              showBasicDialog(
                  context: context,
                  customContent: MSXTradeMostCbDialog(
                      onChanged: (value) {
                        _tradeMostTipCb = value;
                      },
                      state: state),
                  positiveText: context.l10n().confirm,
                  negativeText: context.l10n().cancel,
                  positiveOnPressed: () {
                    Navigator.of(context).pop();
                    if (_tradeMostTipCb) {
                      MSXSpotTradePrefs.setMostTime(
                          bizType: widget.bizType,
                          mostTrade: state == 0 ? MSXMostTrade.most : MSXMostTrade.less,
                          time: DateTime.now().millisecondsSinceEpoch);
                    }
                    doOrderPre();
                  });
            }).then((value) {
              if (value) {
                doOrderPre();
              }
            });
          },
        ),
      ),
    );
  }

  ///下单前置操作，比如显示确认弹窗
  void doOrderPre() {
    if (!mounted || _orderSubmission.value || !_checkSessionOrder()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_tickerSizeConform && _autoAdjustAmount != null) {
      _autoAdjustAmount?.let((self) {
        controllerAmount.text = self;
        _mathEstimatedFee();
      });
      totalTransactionAmount().then((value) {
        value?.let((self) {
          controllerVol.text = self;
          controllerVol.selection = TextSelection(
              affinity: TextAffinity.downstream,
              extentOffset: controllerVol.text.length,
              baseOffset: controllerVol.text.length);
          showLimitOrderPopup();
        });
      });
    } else {
      showLimitOrderPopup();
    }
  }

  void showLimitOrderPopup() {
    MSXEventsTrackUtil.track(eventCoinPlaceOrderClick, properties: {
      'tradepair_name': widget.currentSymbolConfig?.symbol,
      'trade_direction': state == 0 ? '买入' : '卖出',
      'order_type': '现货',
      'trade_rate': _slisderStateKey.currentState?.value,
      'commission_price': controllerPrice.text.doubleSubmit().toDecimalString(),
      'commission_number':
          controllerAmount.text.doubleSubmit().toDecimalString(),
      'commission_value': controllerVol.text.doubleSubmit().toDecimalString(),
      'commission_value_u': controllerVol.text.doubleSubmit().toDecimalString(),
      'trade_mode': _orderType.getEventTypeName(),
      'trigger_price':
          _activationPriceCb && _orderType == MSXSpotDoOrderModel.tracking
              ? controllerActivationPrice.text.toDecimalString()
              : null,
    });
    if (_orderType == MSXSpotDoOrderModel.limit) {
      MSXSpotTradePrefs.getLimitOrderPopup().then((value) {
        showSurePopup(value);
      });
    } else if (_orderType == MSXSpotDoOrderModel.market) {
      MSXSpotTradePrefs.getMarketOrderPopup().then((value) {
        showSurePopup(value);
      });
    } else if (_orderType == MSXSpotDoOrderModel.profitLoss) {
      if (meetProfitLossPriceDifferenceRatio()) {
        showBasicDialog(
            context: context,
            title: context.l10n().tips,
            content: context.l10n().profit_loss_price_difference_tips,
            positiveText: context.l10n().jc_sure);
      } else {
        MSXSpotTradePrefs.getProfitOrderPopup().then((value) {
          showSurePopup(value);
        });
      }
    } else if (_orderType == MSXSpotDoOrderModel.tracking) {
      MSXSpotTradePrefs.getTrackOrderPopup().then((value) {
        showSurePopup(value);
      });
    }
  }

  ///止盈止损：判断委托价与止盈止损价的价差比例
  bool meetProfitLossPriceDifferenceRatio() {
    var entrustPrice = controllerPrice.text.doubleSubmit().toDouble();
    var triggerPrice = controllerTrigger.text.doubleSubmit().toDouble();
    bool exceed = (entrustPrice - triggerPrice).abs() / triggerPrice > 0.05;
    return exceed;
  }

  /// 确认阶段不展示 loading；用户确认后由实际下单请求持有 loading。
  void showSurePopup(bool value) {
    if (!mounted || _orderSubmission.value) return;
    if (value) {
      var maxPrecision = MSXCurrencyConfigRepository()
              .getCurrencyConfig(
                  currency: widget.currentSymbolConfig?.quoteCurrency ?? '')
              ?.maxPrecision ??
          18;
      showOrderConfirmationDialog(context,
              symbol: widget.currentSymbolConfig?.symbol,
              symbolConfig: widget.currentSymbolConfig,
              state: state,
              serialId: haveChooseNftId,
              orderType: _orderType,
              esFee: _estimatedFeeValue,
              tradeDeductionFeeModel: widget.tradeDeductionFeeModel,
              triggerPrice:
                  controllerTrigger.text.doubleSubmit().toDecimalString(),
              price: controllerPrice.text.doubleSubmit().toDecimalString(),
              amount: controllerAmount.text.doubleSubmit().toDecimalString(),
              volume: controllerVol.text.doubleSubmit().toDecimalString(),
              fee: totalFee.toDecimalString(
                  minDigits: maxPrecision,
                  scale: maxPrecision,
                  mode: MSXRoundingMode.ceil),
              total: totalAddFee.toDecimalString(
                  minDigits: maxPrecision,
                  scale: maxPrecision,
                  mode: MSXRoundingMode.ceil),
              amountIndex: amountIndex,
              trackType: _trackType,
              activationPrice: _activationPriceCb &&
                      _orderType == MSXSpotDoOrderModel.tracking
                  ? controllerActivationPrice.text.toDecimalString()
                  : null,
              trackTypeValue: _trackType == MSXJCFuturesTrackType.ratio
                  ? controllerAmplitude.text.toDecimalString()
                  : controllerAmplitudeValue.text.toDecimalString())
          .then((value) {
        if (mounted && value != null && !_orderSubmission.value) {
          doOrder();

          /// 现货首页下单按钮点击
          MSXUserBehaviorTracker().trackButtonClick('jc_order_confirmation',
              screenName: 'spotTradeMain');
          if (value['isChecked']) {
            if (_orderType == MSXSpotDoOrderModel.limit) {
              MSXSpotTradePrefs.setLimitOrderPopup(false);
            } else if (_orderType == MSXSpotDoOrderModel.market) {
              MSXSpotTradePrefs.setMarketOrderPopup(false);
            } else if (_orderType == MSXSpotDoOrderModel.profitLoss) {
              MSXSpotTradePrefs.setProfitOrderPopup(false);
            } else if (_orderType == MSXSpotDoOrderModel.tracking) {
              MSXSpotTradePrefs.setTrackOrderPopup(false);
            }
          }
        }
      });
    } else {
      /// 现货首页下单按钮点击
      MSXUserBehaviorTracker().trackButtonClick('jc_order_confirmation',
          screenName: 'spotTradeMain');
      doOrder();
    }
  }

  ///下单的逻辑
  void doOrder() {
    // 二次确认或风险提示期间可能跨越交易时段，发请求前重新读取最新状态。
    if (!mounted || _orderSubmission.value || !_checkSessionOrder()) return;
    String? quantity; //数量 (市价买不需要传此字段)
    if (_orderType == MSXSpotDoOrderModel.limit ||
        _orderType == MSXSpotDoOrderModel.profitLoss) {
      //限价
      quantity = controllerAmount.text.doubleSubmit();
    } else {
      //市价
      if (state == 1) {
        //市价卖
        if (amountIndex == 0) {
          //数量
          quantity = controllerAmount.text.doubleSubmit();
        }
        if (amountIndex == 1) {
          //成交额
          Decimal volume = Decimal.parse(controllerAmount.text.doubleSubmit());
          Decimal lastPrice = Decimal.parse(widget.spotTicker24h?.close ?? '0');
          int digits = widget.currentSymbolConfig?.quantityPrecision ?? 18;
          quantity = (volume / lastPrice).toDouble().toString().toDecimalString(
              minDigits: digits,
              scale: digits,
              isNeedGroupSeparator: false,
              mode: MSXRoundingMode.floor);
        }
      }
    }

    String? quoteQty;
    if (state == 0 &&
        (_orderType == MSXSpotDoOrderModel.market ||
            _orderType == MSXSpotDoOrderModel.tracking)) {
      if (amountIndex == 0) {
        Decimal amount = Decimal.parse(controllerAmount.text.doubleSubmit());
        Decimal lastPrice = Decimal.parse(widget.spotTicker24h?.close ?? '0');
        int digits = _turnoverDecimalDigits();
        quoteQty = (amount * lastPrice).toString().toDecimalString(
            minDigits: digits,
            scale: digits,
            isNeedGroupSeparator: false,
            mode: MSXRoundingMode.ceil);
      }
      if (amountIndex == 1) {
        quoteQty = controllerAmount.text.doubleSubmit();
      }
    }
    //adjust 下单
    MSXAdjustManager().setAdjustEvent(MSXAdjustCode().trade, MSXAdEventType.Other);
    // 请求的同步求参与异步结果统一纳入 finally；完成后才更新订单反馈和表单。
    _orderSubmission.run(() => _spotTradeRepository.doOrder(
      widget.currentSymbolConfig,
      state: state,
      orderType: _orderType,
      bizType: widget.bizType,
      triggerPrice: _orderType == MSXSpotDoOrderModel.profitLoss
          ? controllerTrigger.text.doubleSubmit()
          : null,
      price: _orderType == MSXSpotDoOrderModel.limit ||
              _orderType == MSXSpotDoOrderModel.profitLoss
          ? controllerPrice.text.doubleSubmit()
          : null,
      quantity: quantity,
      quoteQty: quoteQty,
      activePrice: _orderType == MSXSpotDoOrderModel.tracking
          ? _activationPriceCb
              ? controllerActivationPrice.text.doubleSubmit()
              : null
          : null,
      turnRate: _orderType == MSXSpotDoOrderModel.tracking
          ? _trackType == MSXJCFuturesTrackType.ratio
              ? controllerAmplitude.text.doubleSubmit()
              : null
          : null,
      priceDiff: _orderType == MSXSpotDoOrderModel.tracking
          ? _trackType == MSXJCFuturesTrackType.ratio
              ? null
              : controllerAmplitudeValue.text.doubleSubmit()
          : null,
    ))
        .then((value) {
      // Repository 的空结果也代表未成功，保留输入；页面退出后不再更新界面。
      if (!mounted || value == null) return;
      XCMToast.success(context.l10n().delegated_successfully);
      FocusManager.instance.primaryFocus?.unfocus();
      widget.doOrderComplete?.call();
      if (widget.continuouslyPlacingOrders != true) {
        controllerAmount.text = '';
        controllerVol.text = '';
        controllerTrigger.text = '';
        controllerAmplitude.text = '';
        controllerAmplitudeValue.text = '';
        controllerActivationPrice.text = '';
        setState(() {
          _activationPriceCb = false;
        });
        clearSlider();
        _mathEstimatedFee();
      }
    }).onError((error, stackTrace) {
      if (!mounted) return;
      logger.e('现货下单失败，异常类型: ${error.runtimeType}');
      if (error is MSXJCBizError) {
        if (error.mc == 'ORDER_008') {
          showBasicDialog(
              context: context,
              barrierDismissible: false,
              title: context.l10n().hint,
              content: context.l10n().order008,
              positiveOnPressed: () {
                controllerPrice.text = '';
                controllerAmount.text = '';
                controllerVol.text = '';
                _mathEstimatedFee();
                widget.precisionErrorBack.call();
                Navigator.of(context).pop();
              },
              positiveText: context.l10n().refresh_limit);
        }
      }
    });
  }

  /// 手续费折扣：标题与折扣标签完整展示，窄面板时整体缩小，开关控制是否启用抵扣
  Widget _feeDiscount() {
    final colors = context.cvColors();
    final rate = widget.tradeDeductionFeeModel?.discountRate?.toDouble();
    String? tagText;
    if (rate != null && rate > 0) {
      final percent = rate <= 1 ? (rate * 100).round() : rate.round();
      tagText = context.l10n().spot_fee_discount_tag.format(['$percent%']);
    }
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Text(
                      context.l10n().spot_fee_deduction,
                      style: colors.textSecond.s12W400,
                    ),
                    if (tagText != null) ...[
                      const SizedBox(width: 4),
                      Container(
                        height: 16,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(
                          tagText,
                          style: colors.colorBlack.s10W500.copyWith(height: 1.3),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          MSXJCSwitch(
            value: widget.tradeDeductionFeeModel?.deductEnable == true,
            enabled: widget.tradeDeductionFeeModel != null,
            size: MSXSwitchSize.s16,
            onToggle: (value) async {
              // 费率弹窗确认后再切换；关闭弹窗时保留原状态，不访问真实设置接口。
              final confirmed = await MSXFeeDeductionInfoSheet.show(
                context,
                requestedEnabled: value,
                symbol: widget.currentSymbolConfig?.symbol ?? '',
              );
              if (!mounted || confirmed == null) return;
              setState(() {
                widget.tradeDeductionFeeModel?.deductEnable = confirmed;
              });
              _mathEstimatedFee();
            },
          ),
        ],
      ),
    );
  }

  ///计算预估手续费
  void _mathEstimatedFee() {
    setState(() {
      _estimatedFeeValue = MSXSpotTradeMath(
              tradeDeductionFeeModel: widget.tradeDeductionFeeModel,
              userVipInfoModel: widget.userVipInfoModel,
              vipModel: widget.vipModel,
              spotMarketConfig: widget.currentSymbolConfig)
          .getEstimatedFee(
              spotDoOrderModel: _orderType,
              isSellState: state == 1,
              amount: controllerAmount.text.doubleSubmit(),
              price: controllerPrice.text.doubleSubmit(),
              lastPrice: widget.spotTicker24h?.close ?? '0',
              volume: amountIndex == 1
                  ? controllerAmount.text.isEmpty
                      ? null
                      : controllerAmount.text.doubleSubmit()
                  : null);
    });
  }

  //可买/可卖
  Widget _getCanBuyOrSell() {
    var baseCurrency = MSXCurrencyConfigRepository().getCurrencyConfig(
        currency: widget.currentSymbolConfig?.baseCurrency ?? '');
    var quoteCurrency = MSXCurrencyConfigRepository().getCurrencyConfig(
        currency: widget.currentSymbolConfig?.quoteCurrency ?? '');

    // 可买数量以基础币计量，可卖金额以计价币计量；RWA 缓存缺失时用交易对标签。
    final labels = MSXSpotPairLabels(config: widget.currentSymbolConfig);
    final unit = state == 0
        ? labels.availableBaseUnit(baseCurrency?.displayName)
        : labels.availableQuoteUnit(quoteCurrency?.displayName);
    return Container(
      margin: const EdgeInsets.only(top: MSXUIConstants.px_6),
      child: Row(
        children: [
          Text(
            state == 0 ? context.l10n().can_buy : context.l10n().can_sell,
            style: context.cvColors().textSecond.s12W400,
          ),
          Expanded(
              child: Text(
            '${state == 0 ? canBuy?.toDecimalString() ?? '0' : canSell?.toDecimalString() ?? '0'} $unit',
            textAlign: TextAlign.end,
            style: context.cvColors().textFirst.s12W400,
          ))
        ],
      ),
    );
  }

  String? canBuy;
  String? canSell;

  //计算可买，可卖
  void _canBuyOrCanSell() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onlyCanBuyOrCanSell();
    });
  }

  void _onlyCanBuyOrCanSell() {
    var inputPrice = controllerPrice.text.doubleSubmit();
    var quoteCurrencyPrecision =
        widget.currentSymbolConfig?.quoteCurrencyPrecision ?? 18;
    var quantityPrecision = widget.currentSymbolConfig?.quantityPrecision ?? 18;
    if (state == 0) {
      if (_orderType == MSXSpotDoOrderModel.limit ||
          _orderType == MSXSpotDoOrderModel.profitLoss) {
        if (inputPrice.isEmpty || inputPrice.toDouble() == 0.0) {
          setState(() {
            canBuy = '0'
                .toDecimalString(
                    minDigits: quantityPrecision,
                    scale: quantityPrecision,
                    isNeedGroupSeparator: false)
                ?.doubleSubmit();
          });
          return;
        }

        var valueAmount = Decimal.parse(getAvailableAssets(
                        coin: widget.currentSymbolConfig?.quoteCurrency)
                    ?.quoteAvailable
                    ?.doubleSubmit() ??
                '0') /
            (Decimal.parse(inputPrice));
        setState(() {
          canBuy = valueAmount
              .toDouble()
              .toDecimalString(
                  minDigits: quantityPrecision,
                  scale: quantityPrecision,
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.doubleSubmit();
        });
      } else {
        //市价买入
        var valueAmount = Decimal.parse(getAvailableAssets(
                        coin: widget.currentSymbolConfig?.quoteCurrency)
                    ?.quoteAvailable
                    ?.doubleSubmit() ??
                '0') /
            (Decimal.parse(widget.spotTicker24h?.close ?? '1'));
        setState(() {
          canBuy = valueAmount
              .toDouble()
              .toDecimalString(
                  minDigits: quantityPrecision,
                  scale: quantityPrecision,
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.doubleSubmit();
        });
      }
    } else {
      if (_orderType == MSXSpotDoOrderModel.limit ||
          _orderType == MSXSpotDoOrderModel.profitLoss) {
        if (inputPrice.isEmpty) {
          setState(() {
            canSell = '0'
                .toDecimalString(
                    scale: quoteCurrencyPrecision, isNeedGroupSeparator: false)
                ?.doubleSubmit();
          });
          return;
        }

        var valueAmount = Decimal.parse(getAvailableAssets(
                        coin: widget.currentSymbolConfig?.baseCurrency)
                    ?.baseAvailable
                    ?.doubleSubmit() ??
                '0') *
            (Decimal.parse(inputPrice));
        setState(() {
          canSell = valueAmount
              .toDouble()
              .toDecimalString(
                  scale: quoteCurrencyPrecision,
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.doubleSubmit();
        });
      } else {
        //市价卖出
        var valueAmount = Decimal.parse(getAvailableAssets(
                        coin: widget.currentSymbolConfig?.baseCurrency)
                    ?.baseAvailable
                    ?.doubleSubmit() ??
                '0') *
            (Decimal.parse(widget.spotTicker24h?.close ?? '0'));
        setState(() {
          canSell = valueAmount
              .toDouble()
              .toDecimalString(
                  scale: quoteCurrencyPrecision,
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.doubleSubmit();
        });
      }
    }
  }

  //可用
  Widget _getAvailable() {
    // RWA 已加载但未持有的币种显示零；单位仍从缓存或交易对配置获取。
    final cachedName = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: widget.currentSymbolConfig?.baseCurrency ?? '')
        ?.displayName;
    final baseCurrency = MSXSpotPairLabels(config: widget.currentSymbolConfig)
        .availableBaseUnit(cachedName);

    final amountText = msxSpotAvailableAmountText(
      assets: widget.assets,
      product: widget.product,
      bizType: widget.bizType,
      currency: state == 0
          ? widget.currentSymbolConfig?.quoteCurrency
          : widget.currentSymbolConfig?.baseCurrency,
      symbol: widget.currentSymbolConfig?.symbol,
      isBuy: state == 0,
    );
    final unit = state == 0
        ? widget.currentSymbolConfig?.quoteCurrency?.toUpperCase() ?? ''
        : baseCurrency;
    final availableText = '$amountText $unit';
    return InkWell(
      onTap: () {
        if (MSXUserInfoManager().isLogin()) {
          showAddBalanceDialog(
              context,
              context.l10n().increase_available_balance,
              state == 0
                  ? widget.currentSymbolConfig?.quoteCurrency
                  : widget.currentSymbolConfig?.baseCurrency,
              bizType: widget.bizType,
              product: widget.product,
              symbol: widget.currentSymbolConfig?.symbol);
        } else {
          pushToLogin();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Text(
              context.l10n().available, //可用
              style: context.cvColors().textSecond.s12W400,
            ),
            Expanded(
                child: Text(
              availableText,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: context.cvColors().textFirst.s12W400,
            )),
            const SizedBox(
              width: MSXUIConstants.px_4,
            ),
            SvgPicture.asset(
              MsximageAsset.assetSvgMsxSpotAddBalanceIcon,
              width: MSXUIConstants.px_14,
              height: MSXUIConstants.px_14,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
            )
          ],
        ),
      ),
    );
  }

  //折合
  Widget _getEquivalent() {
    return Offstage(
      offstage: _orderType == MSXSpotDoOrderModel.market ||
          _orderType == MSXSpotDoOrderModel.tracking,
      child: Container(
        margin: const EdgeInsets.only(top: 8, left: 2, right: 2),
        child: Row(
          children: [
            Text(
              '≈', //折合
              style: context.h5(),
            ),
            const SizedBox(width: 2),
            Text(
              '${convertPrice ?? '0'} ${widget.convertUnit ?? ''}',
              textAlign: TextAlign.end,
              style:
                  context.h5().copyWith(color: context.cvColors().textFirst),
            )
          ],
        ),
      ),
    );
  }

  //成交额输入框
  Widget _getVolumeInout() {
    return Offstage(
      offstage: _orderType == MSXSpotDoOrderModel.market ||
          _orderType == MSXSpotDoOrderModel.tracking,
      child: Container(
        // margin: EdgeInsets.only(top: MSXUIConstants.px_8),
        // child: MSXChangeUnitEt(
        //   maxAccuracy: widget.currentSymbolConfig?.quoteCurrencyPrecision ?? 16,
        //   //价格精度
        //   hintText: context.l10n().spot_entrust_amount_title,
        //   enableInput: true,
        //   unit: widget.currentSymbolConfig?.quoteCurrency?.toUpperCase() ?? '',
        //   unitColor: context.cvColors().textFirst,
        //   focusNode: focusNodeVol,
        //   controller: controllerVol,
        // ),
        child: MSXCommonTradeTextfieldWidget(
          maxAccuracy: _turnoverDecimalDigits(fallback: 16),
          height: 36,
          textSize: 12,
          rightTextSize: 12,
          hintText: context.l10n().spot_entrust_amount_title,
          topText:
              '${context.l10n().spot_entrust_amount_title}(${widget.currentSymbolConfig?.quoteCurrency?.toUpperCase()})',
          rightText:
              widget.currentSymbolConfig?.quoteCurrency?.toUpperCase() ?? '',
          focusNode: focusNodeVol,
          controller: controllerVol,
        ),
      ),
    );
  }

  //0:数量，1:成交额,(市价的输入框里的单位切换)
  int amountIndex = 1;

  //数量输入框
  Widget _getAmountInput() {
    var baseCurrency = MSXCurrencyConfigRepository().getCurrencyConfig(
        currency: widget.currentSymbolConfig?.baseCurrency ?? '');
    var quoteCurrency = MSXCurrencyConfigRepository().getCurrencyConfig(
        currency: widget.currentSymbolConfig?.quoteCurrency ?? '');

    // 输入框和单位弹窗共用可买/可卖的标签规则，保留 RWA 后缀并保证选中项一致。
    final labels = MSXSpotPairLabels(config: widget.currentSymbolConfig);
    final baseUnit = labels.availableBaseUnit(baseCurrency?.displayName);
    final quoteUnit = labels.availableQuoteUnit(quoteCurrency?.displayName);
    final unit = _orderType == MSXSpotDoOrderModel.limit ||
            _orderType == MSXSpotDoOrderModel.profitLoss ||
            amountIndex == 0
        ? baseUnit
        : quoteUnit;
    return Container(
        margin: const EdgeInsets.only(top: MSXUIConstants.px_8),
        child: MSXCommonTradeTextfieldWidget(
          height: 36,
          textSize: 12,
          rightTextSize: 12,
          maxAccuracy: _orderType == MSXSpotDoOrderModel.limit ||
                  _orderType == MSXSpotDoOrderModel.profitLoss ||
                  amountIndex == 0
              ? (widget.currentSymbolConfig?.quantityInputDecimalDigits(
                      tickerSize: widget.currentTickerSize) ??
                  16)
              : _turnoverDecimalDigits(fallback: 16),
          hintText: _orderType == MSXSpotDoOrderModel.limit ||
                  _orderType == MSXSpotDoOrderModel.profitLoss ||
                  amountIndex == 0
              ? context.l10n().count
              : context.l10n().spot_entrust_amount_title,

          topText:
              '${_orderType == MSXSpotDoOrderModel.limit || _orderType == MSXSpotDoOrderModel.profitLoss || amountIndex == 0 ? context.l10n().count : context.l10n().spot_entrust_amount_title}($unit)',
          rightText: unit,
          isRightCanClick: _orderType == MSXSpotDoOrderModel.limit ? false : true,
          rightClickCallBack: () {
            showUnitSelectDialog(
              context,
              initUnit: unit,
              unit1: quoteUnit,
              unit2: baseUnit,
              onClick: (value) {
                var index = value;
                clearSlider();
                controllerAmount.text = '';
                _estimatedFeeValue = null;
                setState(() {
                  amountIndex = index;
                });
                _canBuyOrCanSell();
                _mathEstimatedFee();
              },
            );
          },
          enableInput: true,
          focusNode: focusNodeAmount,
          controller: controllerAmount,
          // bounceAnimationController: _amountAnimationController,
        ));
  }

  //触发价输入框
  // Widget _getTriggerInput() {
  //   return Offstage(
  //     offstage: _orderType != MSXSpotDoOrderModel.profitLoss,
  //     child: Container(
  //         margin: EdgeInsets.only(top: MSXUIConstants.px_10),
  //         child: MSXAmountTradeEt(
  //             maxAccuracy: widget.currentSymbolConfig?.pricePrecision ?? 16,
  //             hintText:
  //                 '${context.l10n().futures_trigger_price}(${widget.currentSymbolConfig?.quoteCurrency?.toUpperCase() ?? ''})',
  //             focusNode: focusNodeTrigger,
  //             controller: controllerTrigger,
  //             animationController: _triggerAnimationController)),
  //   );
  // }

  //价格输入框
  Widget _getPriceInput() {
    return Offstage(
      offstage: _orderType == MSXSpotDoOrderModel.tracking,
      child: Container(
          margin: const EdgeInsets.only(top: MSXUIConstants.px_8),
          child: MSXCommonTradeTextfieldWidget(
            height: 36,
            textSize: 12,
            rightTextSize: 12,
            maxAccuracy: widget.currentSymbolConfig?.pricePrecision ?? 16,
            hintText: _orderType == MSXSpotDoOrderModel.market
                ? context.l10n().market_price
                : context.l10n().price,
            topText:
                '${context.l10n().price}(${widget.currentSymbolConfig?.quoteCurrency?.toUpperCase() ?? ''})',
            rightText:
                widget.currentSymbolConfig?.quoteCurrency?.toUpperCase() ?? '',
            enableInput: _orderType != MSXSpotDoOrderModel.market &&
                _orderType != MSXSpotDoOrderModel.tracking,
            focusNode: focusNodePrice,
            controller: controllerPrice,
            bounceAnimationController: _priceAnimationController,
          )),
    );
  }

  //下单类型的组件
  Widget _getOrderType() {
    return InkWell(
      onTap: () {
        if (spotTradeController.isListing.value) {
          return;
        }
        showSpotSelectOrderTypeDialog(
          context: context,
          selectedOrderType: _orderType,
          onClick: (value) {
            controllerAmount.text = '';
            clearSlider();
            widget.orderTypeOnChanged.call(value);
            setState(() {
              _orderType = value;
              _tickerSizeConform = true;
              _autoAdjustAmount = null;
              _estimatedFeeValue = null;
            });
            if (_orderType == MSXSpotDoOrderModel.limit ||
                _orderType == MSXSpotDoOrderModel.profitLoss) {
              if (widget.spotTicker24h?.close != null) {
                controllerPrice.text = widget.spotTicker24h?.close ?? '';
              } else {
                controllerPrice.text = '';
              }
            }
            _mathEstimatedFee();
          },
        );
      },
      child: Container(
        height: MSXUIConstants.px_28,
        padding: const EdgeInsets.only(left: 8, right: 8),
        margin: const EdgeInsets.only(top: MSXUIConstants.px_10),
        decoration: BoxDecoration(
            color: context.cvColors().bgInput,
            borderRadius:
                const BorderRadius.all(Radius.circular(MSXUIConstants.px_6))),
        child: Row(
          children: [
            Obx(() => Text(
                spotTradeController.isListing.value
                    ? context.l10n().trade_listing_title
                    : _orderType.getTypeName(context),
                style: context.cvColors().textFirst.s14W500)),
            Obx(() => Visibility(
                  visible: !spotTradeController.isListing.value,
                  child: InkWell(
                    onTap: () {
                      showCommonTipsBottomSheetDialog(
                        context,
                        title: _orderType.getTypeName(context),
                        content: _orderType.getCopyWriting(context),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 4),
                      child: SvgPicture.asset(
                        context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonTips),
                        width: 12,
                        height: 12,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textThird, BlendMode.srcATop),
                      ),
                    ),
                  ),
                )),
            const Spacer(),
            Obx(() => Visibility(
                  visible: !spotTradeController.isListing.value,
                  child: context.walletDropDownImage()
                ))
          ],
        ),
      ),
    );
  }

  //比例、价距 选择弹窗
  Widget _getTrackTypeWidget() {
    return Visibility(
      visible: _orderType == MSXSpotDoOrderModel.tracking,
      child: Container(
        height: MSXUIConstants.px_36,
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: const BorderRadius.all(Radius.circular(4)),
        ),
        child: MSXJCDropListView(
          index: _trackType.value,
          textStyle: orderInputStyle(context),
          values: [
            MSXJCDropListModel(title: MSXJCFuturesTrackType.ratio.title(context)),
            MSXJCDropListModel(title: MSXJCFuturesTrackType.distance.title(context)),
          ],
          onChanged: (index) {
            // 比例、价距
            MSXJCFuturesTrackType thisTrackType =
                MSXJCFuturesTrackType.fromInt(index) ?? MSXJCFuturesTrackType.ratio;
            if (_trackType != thisTrackType) {
              setState(() {
                _trackType = thisTrackType;
              });
              controllerAmplitude.clear();
              controllerAmplitudeValue.clear();
            }
          },
        ),
      ),
    );
  }

  /// 回调幅度
  Widget _getAmplitudeWidget() {
    return Visibility(
      visible: _orderType == MSXSpotDoOrderModel.tracking,
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        // padding: const EdgeInsets.symmetric(horizontal: 2),
        child: _trackType == MSXJCFuturesTrackType.ratio
            ? SizedBox(
                height: 36,
                child: Row(
                  children: [
                    Expanded(
                      child: MSXChangeUnitEt(
                        maxAccuracy: 1,
                        hintText: context.l10n().futures_callback_amplitude,
                        focusNode: focusNodeAmplitude,
                        controller: controllerAmplitude,
                        unit: '%',
                      ),
                    ),
                    const SizedBox(
                      width: 8,
                    ),
                    _percentWidget(value: '5'),
                    const SizedBox(
                      width: 6,
                    ),
                    _percentWidget(value: '10'),
                  ],
                ),
              )
            : MSXChangeUnitEt(
                //价格精度
                maxAccuracy: widget.currentSymbolConfig?.pricePrecision ?? 16,
                hintText: context.l10n().futures_callback_amplitude,
                unit:
                    widget.currentSymbolConfig?.quoteCurrency?.toUpperCase() ??
                        '',
                focusNode: focusNodeAmplitudeValue,
                controller: controllerAmplitudeValue,
              ),
      ),
    );
  }

  Widget _percentWidget({required String value}) {
    return InkWell(
      onTap: () {
        controllerAmplitude.text = value;
      },
      child: Container(
        height: 36,
        width: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: context.cvColors().bgIconBg,
            borderRadius: BorderRadius.circular(4)),
        child: Text('$value%',
            style: context
                .font14()
                .copyWith(color: context.cvColors().textFirst)),
      ),
    );
  }

  /// 买入卖出按钮
  Widget _getBuySellTypeWidget() {
    final colors = context.cvColors();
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
            style: (state == 0 ? colors.textFirst : colors.textSecond).s14W500),
        1: AutoSizeText(context.l10n().flutter_sell,
            minFontSize: 8,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: (state == 1 ? colors.textFirst : colors.textSecond).s14W500),
      },
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: colors.container,
      ),
      thumbDecoration: BoxDecoration(
        color: colors.layerActive,
        borderRadius: BorderRadius.circular(4),
      ),
      onValueChanged: (v) {
        if (state == 1) {
          widget.onChanged.call(0);
          setState(() {
            state = 0;
            if (_orderType == MSXSpotDoOrderModel.market ||
                _orderType == MSXSpotDoOrderModel.tracking) {
              amountIndex = 1;
            }
          });
          clearSlider();
          controllerAmount.text = '';
          controllerVol.text = '';
          _canBuyOrCanSell();
          _mathEstimatedFee();
          _tickerSizeConform = true;
          _estimatedFeeValue = null;
        } else {
          widget.onChanged.call(1);
          setState(() {
            state = 1;
            if (_orderType == MSXSpotDoOrderModel.market ||
                _orderType == MSXSpotDoOrderModel.tracking) {
              amountIndex = 0;
            }
          });
          clearSlider();
          controllerAmount.text = '';
          controllerVol.text = '';
          _canBuyOrCanSell();
          _mathEstimatedFee();
          _tickerSizeConform = true;
          _estimatedFeeValue = null;
        }
      },
    );
  }

  //滑块的计算
  void warehouseCalculation(int value) {
    //市价
    if (_orderType == MSXSpotDoOrderModel.market ||
        _orderType == MSXSpotDoOrderModel.tracking) {
      //买入
      if (state == 0) {
        if (amountIndex == 0) {
          //单位是数量
          Decimal lastPrice =
              Decimal.parse(widget.spotTicker24h?.close?.doubleSubmit() ?? '0');
          var percentValue = (Decimal.parse(getAvailableAssets(
                              coin: widget.currentSymbolConfig?.quoteCurrency)
                          ?.quoteAvailable
                          ?.doubleSubmit() ??
                      '0') *
                  (Decimal.fromInt(value))) /
              (Decimal.parse('100') * lastPrice);
          percentValue
              .toDouble()
              .toString()
              .toDecimalString(
                  // minDigits:
                  // widget.currentSymbolConfig?.quantityPrecision ?? 18,
                  scale: widget.currentSymbolConfig?.quantityPrecision ?? 18,
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.let((self) {
            controllerAmount.text = self;
            _mathEstimatedFee();
            controllerAmount.selection = TextSelection(
                affinity: TextAffinity.downstream,
                extentOffset: controllerAmount.text.length,
                baseOffset: controllerAmount.text.length);
          });
        }
        if (amountIndex == 1) {
          //单位是成交额
          var percentValue = Decimal.parse(getAvailableAssets(
                          coin: widget.currentSymbolConfig?.quoteCurrency)
                      ?.quoteAvailable
                      ?.doubleSubmit() ??
                  '0') *
              (Decimal.fromInt(value)) /
              Decimal.parse('100');
          percentValue
              .toDouble()
              .toString()
              .toDecimalString(
                  scale: _turnoverDecimalDigits(),
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.let((self) {
            controllerAmount.text = self;
            _mathEstimatedFee();
            controllerAmount.selection = TextSelection(
                affinity: TextAffinity.downstream,
                extentOffset: controllerAmount.text.length,
                baseOffset: controllerAmount.text.length);
          });
        }
      }
      //卖出
      if (state == 1) {
        if (amountIndex == 0) {
          //单位是数量
          var percentValue = Decimal.parse(getAvailableAssets(
                          coin: widget.currentSymbolConfig?.baseCurrency)
                      ?.baseAvailable
                      ?.doubleSubmit() ??
                  '0') *
              (Decimal.fromInt(value)) /
              Decimal.parse('100');
          percentValue
              .toDouble()
              .toString()
              .toDecimalString(
                  // minDigits:
                  // widget.currentSymbolConfig?.quantityPrecision ?? 18,
                  scale: widget.currentSymbolConfig?.quantityPrecision ?? 18,
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.let((self) {
            controllerAmount.text = self;
            _mathEstimatedFee();
            controllerAmount.selection = TextSelection(
                affinity: TextAffinity.downstream,
                extentOffset: controllerAmount.text.length,
                baseOffset: controllerAmount.text.length);
          });
        }
        if (amountIndex == 1) {
          var availableAsset = Decimal.parse(
              getAvailableAssets(coin: widget.currentSymbolConfig?.baseCurrency)
                      ?.baseAvailable
                      ?.doubleSubmit() ??
                  '0');

          var quantityPrecision =
              widget.currentSymbolConfig?.quantityPrecision ?? 18;
          var result = (Decimal.fromInt(1) /
                  Decimal.fromInt(10).pow(quantityPrecision).toDecimal())
              .toDecimal();
          if (availableAsset < result) {
            controllerAmount.text = '0';
            _mathEstimatedFee();
            return;
          }

          Decimal lastPrice =
              Decimal.parse(widget.spotTicker24h?.close?.doubleSubmit() ?? '0');
          //最大成交额
          var maxAmount = availableAsset * lastPrice;
          //百分比的值
          var percentValueAmount =
              maxAmount * (Decimal.fromInt(value)) / Decimal.parse('100');

          percentValueAmount
              .toDouble()
              .toString()
              .toDecimalString(
                  scale: _turnoverDecimalDigits(),
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.let((self) {
            controllerAmount.text = self;
            _mathEstimatedFee();
          });
          controllerAmount.selection = TextSelection(
              affinity: TextAffinity.downstream,
              extentOffset: controllerAmount.text.length,
              baseOffset: controllerAmount.text.length);
        }
      }
    }
    //限价  可用/价格 * (value / 100)
    if (_orderType == MSXSpotDoOrderModel.limit ||
        _orderType == MSXSpotDoOrderModel.profitLoss) {
      if (state == 0) {
        var inputPrice = controllerPrice.text.doubleSubmit();
        if (inputPrice.isNotEmpty) {
          var percentValue = (Decimal.parse(getAvailableAssets(
                              coin: widget.currentSymbolConfig?.quoteCurrency)
                          ?.quoteAvailable
                          ?.doubleSubmit() ??
                      '0') *
                  Decimal.fromInt(value)) /
              (Decimal.parse(inputPrice) * (Decimal.parse('100')));
          percentValue
              .toDouble()
              .toString()
              .toDecimalString(
                  // minDigits:
                  //     widget.currentSymbolConfig?.quantityPrecision ?? 18,
                  scale: widget.currentSymbolConfig?.quantityPrecision ?? 18,
                  isNeedGroupSeparator: false,
                  mode: MSXRoundingMode.floor)
              ?.let((self) {
            controllerAmount.text = self;
            _mathEstimatedFee();
            controllerAmount.selection = TextSelection(
                affinity: TextAffinity.downstream,
                extentOffset: controllerAmount.text.length,
                baseOffset: controllerAmount.text.length);
          });
        }
      }
      if (state == 1) {
        var percentValue = Decimal.parse(getAvailableAssets(
                        coin: widget.currentSymbolConfig?.baseCurrency)
                    ?.baseAvailable
                    ?.doubleSubmit() ??
                '0') *
            (Decimal.fromInt(value)) /
            Decimal.parse('100');
        percentValue
            .toDouble()
            .toString()
            .toDecimalString(
                scale: widget.currentSymbolConfig?.quantityPrecision ?? 18,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.floor)
            ?.let((self) {
          controllerAmount.text = self;
          _mathEstimatedFee();
          controllerAmount.selection = TextSelection(
              affinity: TextAffinity.downstream,
              extentOffset: controllerAmount.text.length,
              baseOffset: controllerAmount.text.length);
        });
      }
    }
  }

  @override
  void dispose() {
    _orderSubmission.dispose();
    _priceAnimationController.dispose();
    _amountAnimationController.dispose();
    super.dispose();
  }
}
