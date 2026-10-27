import 'package:auto_size_text/auto_size_text.dart';
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_clear_input_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_click_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_order_type_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_state_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_spot_selected_order_type_dialog.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_trade_submit_button.dart';
import 'package:msx/msx_stocks/msx_api/msx_stock_trade_repository.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_state_controller.dart';
import 'package:msx/msx_stocks/msx_data/msx_stock_trade_prefs.dart';
import 'package:msx/msx_stocks/msx_dialog/msx_stock_add_balance_dialog.dart';
import 'package:msx/msx_stocks/msx_dialog/msx_stock_order_confirmation_dialog.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar_with_logo.dart';
import 'package:msx/msx_widgets/msx_measure_size.dart';

import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';

/// 股票交易区域的左边下单区域组件
class MSXStockTradeLeftWidget extends ConsumerStatefulWidget {
  const MSXStockTradeLeftWidget(this.bizType,
      {super.key,
      this.state = 0,
      this.orderType = MSXSpotDoOrderModel.limit,
      required this.onChanged,
      required this.orderTypeOnChanged,
      required this.depthClickController,
      required this.clearInputController,
      required this.precisionErrorBack,
      this.orderLayout,
      this.assets,
      this.stockTicker24h,
      this.currentSymbolConfig,
      this.stateChangeController,
      this.orderTypeChangeController,
      this.continuouslyPlacingOrders,
      required this.tickersChangeController,
      // this.currentTickerSize,
      this.stockStateModel,
      required this.symbolChangeController,
      required this.assetChangeController,
      required this.checkKYCController,
      required this.onRealHeightChange,
      this.countryInfoModel,
      this.stockTransferLimit});

  final MSXSymbolChangeController symbolChangeController;
  final MSXAvailableChangeController assetChangeController;
  final MSXStockCheckKYCController checkKYCController;

  final String? orderLayout;

  /// 股票白名单
  final MSXStockTransferLimit? stockTransferLimit;

  final MSXBizType bizType;

  //买入状态:0 or 卖出状态:1
  final int state;

  //下单类型: 限价单、市价单、止盈止损、跟踪委托
  final MSXSpotDoOrderModel orderType;

  //买入卖出的按钮切换变化通知
  final ValueChanged<int> onChanged;

  //限价单，市价单的切换
  final ValueChanged<MSXSpotDoOrderModel> orderTypeOnChanged;

  //可用资产
  final Map<String, MSXAvailable>? assets;

  //当前市场配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  ///当前市场的24h涨跌幅
  final MSXTickerModel? stockTicker24h;

  final MSXStockStateModel? stockStateModel;

  final MSXDepthClickController depthClickController;
  final MSXClearInputController clearInputController;

  final VoidCallback precisionErrorBack;

  final MSXStateChangeController? stateChangeController;
  final MSXOrderTypeChangeController? orderTypeChangeController;

  ///连续下单
  final bool? continuouslyPlacingOrders;

  final MSXTickersChangeController tickersChangeController;

  // final double? currentTickerSize; //步进

  final VoidCallbackType<double> onRealHeightChange;

  /// 国家
  final MSXCountryInfoModel? countryInfoModel;

  @override
  ConsumerState<MSXStockTradeLeftWidget> createState() {
    return MSXStockTradeLeftWidgetState();
  }
}

class MSXStockTradeLeftWidgetState
    extends ConsumerState<MSXStockTradeLeftWidget>
    with TickerProviderStateMixin {
  late int state; //是否是买入的状态，0：买入按钮点击状态，1：卖出按钮点击状态
  late MSXSpotDoOrderModel _orderType; //限价单 or 市价单，止盈止损，跟踪委托

  final _stockTradeRepository = MSXbitStockTradeRepository();

  final focusNodePrice = FocusNode();
  final focusNodeAmount = FocusNode();
  final focusNodeVol = FocusNode();

  final controllerPrice = TextEditingController();
  final controllerAmount = TextEditingController();
  final controllerVol = TextEditingController();

  //输入框的折合价
  String? convertPrice;

  //是否已经给价格输入框塞最新价了
  bool isSetPriceInput = false;

  final GlobalKey<MSXJCDiamondNodeSlisderState> _slisderStateKey = GlobalKey();

  late AnimationController _priceAnimationController;

  late MSXStockStateController stateController;

  String? _autoAdjustPrice; //自动调整的价格数值

  bool isSliding = false; // 滑块正在滑动中

  void setSymbolLastPrice(String? lastPrice, String? symbol) {
    if (symbol == widget.currentSymbolConfig?.symbol) {
      isSetPriceInput = true;
      lastPrice?.let((self) {
        _autoAdjustPrice = _stockTradeRepository.autoAdjustPrice(
            input: self.doubleSubmit(), symbolState: widget.stockStateModel);
        controllerPrice.text = _autoAdjustPrice ?? '';
        controllerPrice.selection = TextSelection(
            affinity: TextAffinity.downstream,
            extentOffset: controllerPrice.text.length,
            baseOffset: controllerPrice.text.length);
      });
    }
  }

  ///获取可用，现货或者当前币种的可用资产，杠杆获取当前市场的可用资产
  MSXAvailable? _getAvailableAssets({String? coin}) {
    return widget.assets?[coin];
  }

  @override
  void initState() {
    super.initState();
    stateController = Get.find<MSXStockStateController>(tag: 'stockTradePageTag');
    isSetPriceInput = false;
    focusNodePrice.addListener(() {
      if (controllerPrice.text.isEmpty) {
        return;
      }
      if (!focusNodePrice.hasFocus) {
        _autoAdjustPrice = _stockTradeRepository.autoAdjustPrice(
            input: controllerPrice.text.toString().doubleSubmit(),
            symbolState: widget.stockStateModel);

        if (controllerPrice.text != _autoAdjustPrice) {
          final tickSize = _stockTradeRepository.getTickerSize(
              input: controllerPrice.text.toString().doubleSubmit(),
              symbolState: widget.stockStateModel);
          XCMToast.warning(
              context.l10n().stock_price_input_tips.format(['$tickSize']));
        }
        controllerPrice.text = _autoAdjustPrice ?? '';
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

    widget.symbolChangeController.addListener(() {
      if (widget.symbolChangeController.bizType == MSXBizType.onChain) {
        return;
      }
      _autoAdjustPrice = null;
    });
    _priceAnimationController = AnimationController(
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
      clearSlider();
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
      }
    });
    //价格输入框的监听
    controllerPrice.addListener(() {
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
    //数量输入框的监听
    controllerAmount.addListener(() {
      if (focusNodeAmount.hasFocus) {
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
    });
    focusNodeAmount.addListener(() {
      if (controllerAmount.text.isEmpty) {
        return;
      }
      if (!focusNodeAmount.hasFocus) {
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
      if (!focusNodeAmount.hasFocus) {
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
          });
        });
      }
    });
  }

  // 让滑块置0
  void clearSlider() {
    _slisderStateKey.currentState?.updateValue(0);
  }

  //计算交易额（根据输入的数量计算） = 价格 * 数量 (进位保留精度)
  Future<String?> totalTransactionAmount() async {
    Decimal lotSize = (stateController.symbolState?.lotSize ?? 1).decimal;
    Decimal? price = Decimal.tryParse(controllerPrice.text.doubleSubmit());
    Decimal? num = Decimal.tryParse(controllerAmount.text.doubleSubmit());
    Decimal lotSizeNumber = (num ?? Decimal.zero) * lotSize;
    Decimal total = (price ?? Decimal.zero) * (lotSizeNumber);
    if (total == Decimal.zero && (num == null || price == null)) {
      return '';
    }
    if (total == Decimal.zero) {
      return '0';
    }
    return total.toString().toDecimalString(
        // minDigits: widget.currentSymbolConfig?.quoteCurrencyPrecision ?? 18,
        scale: widget.currentSymbolConfig?.quoteCurrencyPrecision ?? 18,
        mode: state == 0 ? MSXRoundingMode.ceil : MSXRoundingMode.floor,
        isNeedGroupSeparator: false);
  }

  //计算数量(根据输入交易额计算) = 交易额 / 价格（去位保留精度）
  Future<String?> totalTransactionQuantity() async {
    Decimal? price = Decimal.tryParse(controllerPrice.text.doubleSubmit());
    Decimal? vol = Decimal.tryParse(controllerVol.text.doubleSubmit());
    Decimal lotSize = (stateController.symbolState?.lotSize ?? 1).decimal;
    Decimal volNumber = ((vol ?? Decimal.zero) / (lotSize)).toDecimal(
        scaleOnInfinitePrecision:
            widget.currentSymbolConfig?.quoteCurrencyPrecision ?? 4);
    double quantity;
    if (price == null || price == Decimal.zero) {
      quantity = 0;
    } else {
      quantity = ((volNumber) / (price)).toDouble();
    }
    if (quantity == 0) {
      return '';
    }
    return quantity.toString().toDecimalString(
        // minDigits: widget.currentSymbolConfig?.quantityPrecision ?? 18,
        scale: widget.currentSymbolConfig?.quantityPrecision ?? 18,
        mode: state == 0 ? MSXRoundingMode.floor : MSXRoundingMode.ceil,
        isNeedGroupSeparator: false);
  }

  @override
  Widget build(BuildContext context) {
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
            children: [
              _getBuySellTypeWidget(),
              _getOrderType(),
              _getPriceInput(),
              _getAmountInput(),
              _customSlider(),
              _getVolumeInout(),
              _getAvailable(),
              _getBtn()
            ],
          ),
        ),
      ],
    );
  }

  //滑块
  Widget _customSlider() {
    var screenWidth = (MediaQuery.of(context).size.width - 32) * 99 / 176;
    if (widget.currentSymbolConfig?.stockMarketType == MSXStockMarketType.hk) {
      screenWidth = (MediaQuery.of(context).size.width - 32) * 99 / 176;
    } else {
      screenWidth = (MediaQuery.of(context).size.width - 32);
    }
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
        },
      ),
    );
  }

  //判断资产可足的方法，子组件调用父组件的方法
  bool canOnclick() {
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
    if ((_orderType == MSXSpotDoOrderModel.limit) &&
        (Decimal.tryParse(controllerPrice.text.doubleSubmit()) ??
                Decimal.zero) <=
            Decimal.zero) {
      XCMToast.warning(context.l10n().input_price); //请输入委托价
      return false;
    }

    if (controllerAmount.text.isEmpty ||
        controllerAmount.text.doubleSubmit().toDouble() == 0) {
      XCMToast.warning(context.l10n().input_number); //请输入委托量
      return false;
    }

    Decimal lotSize = (stateController.symbolState?.lotSize ?? 1).decimal;
    Decimal num =
        Decimal.tryParse(controllerAmount.text.doubleSubmit()) ?? Decimal.zero;
    Decimal price = Decimal.zero;
    if (_orderType == MSXSpotDoOrderModel.limit) {
      price =
          Decimal.tryParse(controllerPrice.text.doubleSubmit()) ?? Decimal.zero;
    } else {
      price = Decimal.parse(widget.stockTicker24h?.close ?? '0');
    }
    if (state == 0) {
      //买入
      Decimal? total = lotSize * num * price;
      Decimal canUse = Decimal.parse(
          _getAvailableAssets(coin: widget.currentSymbolConfig?.quoteCurrency)
                  ?.quoteAvailable ??
              '0');
      if (total > canUse) {
        popOrderFail(context);
        return false;
      }
    } else {
      //卖出
      Decimal canUse = Decimal.parse(
          _getAvailableAssets(coin: widget.currentSymbolConfig?.baseCurrency)
                  ?.baseAvailable ??
              '0');

      Decimal totalNum = num * lotSize;
      if ((totalNum) > canUse) {
        popOrderFail(context);
        return false;
      }
    }
    return true;
  }

  //持有余额不足，下单失败。请调整您的下单或充值资产。
  void popOrderFail(BuildContext context) {
    showsStockAddBalanceDialog(context, context.l10n().insufficient_balance,
        widget.currentSymbolConfig?.quoteCurrency,
        bizType: widget.bizType, symbol: widget.currentSymbolConfig?.symbol);
  }

  //登录，买入，卖出按钮
  Widget _getBtn() {
    return GetBuilder<MSXStockStateController>(
      tag: 'stockTradePageTag',
      id: MSXStockStateController.stockStateUpdateId,
      builder: (controller) {
        return Container(
          margin: const EdgeInsets.only(top: MSXUIConstants.px_20),
          child: MSXTradeSubmitButton(
            state: state,
            isStock: true,
            isPause: ((widget.currentSymbolConfig?.tradingEnabled == false) ||
                    (controller.symbolState?.equityStatus !=
                        MSXEquityStatus.TRADING.code) ||
                    // (widget.stockTransferLimit?.isNonWhiteListUsers ?? false) ||
                    widget.countryInfoModel?.ipCountryCode == '1') &&
                MSXUserInfoManager().isLogin(),
            currentSymbolConfig: widget.currentSymbolConfig,
            canOnClick: canOnclick,
            callBack: () {
              doOrderPre();
            },
          ),
        );
      },
    );
  }

  ///下单前置操作，比如显示确认弹窗
  void doOrderPre() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_autoAdjustPrice != null) {
      _autoAdjustPrice?.let((self) {
        controllerPrice.text = self;
      });
      showLimitOrderPopup();
    } else {
      showLimitOrderPopup();
    }
  }

  void showLimitOrderPopup() {
    if (_orderType == MSXSpotDoOrderModel.limit) {

      final value = MSXStockTradePrefs.getLimitOrderPopup();
      showSurePopup(value);
    } else if (_orderType == MSXSpotDoOrderModel.market) {

      final value = MSXStockTradePrefs.getMarketOrderPopup();
      showSurePopup(value);
    }
  }

  ///显示下单确认弹窗或者直接下单成功
  void showSurePopup(bool value) {
    MSXLoading.show();
    Future.delayed(const Duration(milliseconds: 200), () {
      MSXLoading.dismiss();
      if (value) {
        if (mounted) {
          showStockOrderConfirmationDialog(context,
                  symbol: widget.currentSymbolConfig?.symbol,
                  symbolConfig: widget.currentSymbolConfig,
                  state: state,
                  orderType: _orderType,
                  price: controllerPrice.text.doubleSubmit().toDecimalString(),
                  amount:
                      controllerAmount.text.doubleSubmit().toDecimalString(),
                  volume: controllerVol.text.doubleSubmit().toDecimalString())
              .then((value) {
            if (value != null) {
              doOrder();
              if (value['isChecked']) {
                if (_orderType == MSXSpotDoOrderModel.limit) {
                  MSXStockTradePrefs.setLimitOrderPopup(false);
                } else if (_orderType == MSXSpotDoOrderModel.market) {
                  MSXStockTradePrefs.setMarketOrderPopup(false);
                }
              }
            }
          });
        }
      } else {
        doOrder();
      }
    });
  }

  /// 股票下单的逻辑
  void doOrder() {
    Decimal lotSize = (stateController.symbolState?.lotSize ?? 1).decimal;
    Decimal? num = Decimal.tryParse(controllerAmount.text.doubleSubmit());
    String quantity = ((num ?? Decimal.zero) * lotSize).toString();

    String? quoteQty;
    if (_orderType == MSXSpotDoOrderModel.market && state == 0) {
      Decimal lastPrice = Decimal.parse(widget.stockTicker24h?.close ?? '0');
      int digits = widget.currentSymbolConfig?.quoteCurrencyPrecision ?? 18;
      quoteQty = (quantity.decimal * lastPrice).toString().toDecimalString(
          minDigits: digits,
          scale: digits,
          isNeedGroupSeparator: false,
          mode: MSXRoundingMode.ceil);
    }
    _stockTradeRepository
        .doOrder(widget.currentSymbolConfig,
            state: state,
            orderType: _orderType,
            bizType: widget.bizType,
            price: _orderType == MSXSpotDoOrderModel.limit
                ? controllerPrice.text.doubleSubmit()
                : null,
            quantity: quantity,
            quoteQty: quoteQty,
            lotSize: stateController.symbolState?.lotSize,
            platform: stateController.symbolState?.platform)
        .then((value) {
      if (mounted) {
        XCMToast.success(context.l10n().delegated_successfully);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      if (widget.continuouslyPlacingOrders != true) {
        controllerAmount.text = '';
        controllerVol.text = '';
        clearSlider();
      }
    }).onError((error, stackTrace) {
      // if (error is MSXJCBizError) {
      //   if (error.mc == 'ORDER_008') {
      //     showBasicDialog(
      //         context: context,
      //         barrierDismissible: false,
      //         title: context.l10n().hint,
      //         content: context.l10n().order008,
      //         positiveOnPressed: () {
      //           controllerPrice.text = '';
      //           controllerAmount.text = '';
      //           controllerVol.text = '';

      //           widget.precisionErrorBack.call();
      //           Navigator.of(context).pop();
      //         },
      //         positiveText: context.l10n().refresh_limit);
      //   }
      // }
    });
  }

  //可用
  Widget _getAvailable() {
    String availableText = state == 0
        ? '${_getAvailableAssets(coin: widget.currentSymbolConfig?.quoteCurrency)?.quoteAvailable?.toDecimalString() ?? '-'} ${widget.currentSymbolConfig?.quoteCurrency?.toUpperCase() ?? ''}'
        : '${_getAvailableAssets(coin: widget.currentSymbolConfig?.baseCurrency)?.baseAvailable?.toDecimalString() ?? '-'} ${context.l10n().stock_unit_shares}';

    return InkWell(
      onTap: () async {
        if (state == 1) {
          return;
        }

        if (MSXUserInfoManager().isLogin()) {
          if (await widget.checkKYCController.checkKYC(context)) {
            showsStockAddBalanceDialog(
                context,
                context.l10n().increase_available_balance,
                widget.currentSymbolConfig?.quoteCurrency,
                bizType: widget.bizType,
                symbol: widget.currentSymbolConfig?.symbol);
          }
        } else {
          pushToLogin();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        child: Row(
          children: [
            Text(
              context.l10n().available, //可用
              style: context.cvColors().textThird.s12W400,
            ),
            Expanded(
                child: Text(
              availableText,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: context.cvColors().textFirst.s12W400,
            )),
            Visibility(
              // visible: state == 0 &&
              //     !(widget.stockTransferLimit?.isNonWhiteListUsers ?? false),
              visible: state == 0,
              child: Padding(
                padding: const EdgeInsetsGeometry.only(left: 4),
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxSpotAddBalanceIcon,
                  width: MSXUIConstants.px_14,
                  height: MSXUIConstants.px_14,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  //成交额输入框
  Widget _getVolumeInout() {
    return Offstage(
      offstage: _orderType == MSXSpotDoOrderModel.market,
      child: MSXCommonTradeTextfieldWidget(
        maxAccuracy: widget.currentSymbolConfig?.quoteCurrencyPrecision ?? 16,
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
    );
  }

  //数量输入框
  Widget _getAmountInput() {
    var unit = widget.currentSymbolConfig?.stockMarketType == MSXStockMarketType.hk
        ? context.l10n().stock_unit_lots
        : context.l10n().stock_unit_shares;
    var topText =
        widget.currentSymbolConfig?.stockMarketType == MSXStockMarketType.hk
            ? context
                .l10n()
                .stock_trade_amount_tip
                .format(['${stateController.symbolState?.lotSize ?? '--'}'])
            : context.l10n().stock_unit_shares;
    return Container(
        margin: const EdgeInsets.only(top: MSXUIConstants.px_8),
        child: MSXCommonTradeTextfieldWidget(
          height: 36,
          textSize: 12,
          rightTextSize: 12,
          maxAccuracy: 0,
          //价格精度：数量精度
          hintText: context.l10n().count,
          topText: topText,
          rightText: unit,
          isRightCanClick: false,
          enableInput: true,
          focusNode: focusNodeAmount,
          controller: controllerAmount,
        ));
  }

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
        showSpotSelectOrderTypeDialog(
          context: context,
          selectedOrderType: _orderType,
          onClick: (value) {
            controllerAmount.text = '';
            clearSlider();
            widget.orderTypeOnChanged.call(value);
            setState(() {
              _orderType = value;
            });
            // if (_orderType == MSXSpotDoOrderModel.limit) {
            //   if (widget.stockTicker24h?.close != null) {
            //     if (widget.currentTickerSize == null) {
            //       controllerPrice.text = widget.stockTicker24h?.close ?? '';
            //     } else {
            //       _autoAdjustPrice = _stockTradeRepository.autoAdjustPrice(
            //           input: widget.stockTicker24h?.close?.doubleSubmit() ?? '',
            //           tickerSize: widget.currentTickerSize);
            //       controllerPrice.text = _autoAdjustPrice ?? '';
            //     }
            //   } else {
            //     controllerPrice.text = '';
            //   }
            // }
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
                const BorderRadius.all(Radius.circular(MSXUIConstants.px_4))),
        child: Row(
          children: [
            Text(_orderType.getTypeName(context),
                style: context.cvColors().textFirst.s12W500),
            InkWell(
              onTap: () {
                showCommonTipsBottomSheetDialog(
                  context,
                  title: _orderType.getTypeName(context),
                  content: _orderType.getCopyWriting(context),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonTips),
                  width: 12,
                  height: 12,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcATop),
                ),
              ),
            ),
            const Spacer(),
            context.walletDropDownImage()
          ],
        ),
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
          widget.onChanged.call(0);
          setState(() {
            state = 0;
          });
          clearSlider();
          controllerAmount.text = '';
          controllerVol.text = '';
        } else {
          widget.onChanged.call(1);
          setState(() {
            state = 1;
          });
          clearSlider();
          controllerAmount.text = '';
          controllerVol.text = '';
        }
      },
    );
  }

  //滑块的计算
  void warehouseCalculation(int value) {
    //市价
    if (_orderType == MSXSpotDoOrderModel.market) {
      //买入
      if (state == 0) {
        //单位是数量
        Decimal lastPrice =
            Decimal.parse(widget.stockTicker24h?.close?.doubleSubmit() ?? '0');
        var amountDecimal =
            getAmountStr(coin: widget.currentSymbolConfig?.quoteCurrency);
        var percentValue = amountDecimal *
            (Decimal.fromInt(value)) /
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
          controllerAmount.selection = TextSelection(
              affinity: TextAffinity.downstream,
              extentOffset: controllerAmount.text.length,
              baseOffset: controllerAmount.text.length);
        });
      }
      //卖出
      if (state == 1) {
        //单位是数量
        var amountDecimal =
            getAmountStr(coin: widget.currentSymbolConfig?.baseCurrency);
        var percentValue =
            amountDecimal * (Decimal.fromInt(value)) / Decimal.parse('100');
        percentValue
            .toDouble()
            .toString()
            .toDecimalString(
                scale: widget.currentSymbolConfig?.quantityPrecision ?? 18,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.floor)
            ?.let((self) {
          controllerAmount.text = self;
          controllerAmount.selection = TextSelection(
              affinity: TextAffinity.downstream,
              extentOffset: controllerAmount.text.length,
              baseOffset: controllerAmount.text.length);
        });
      }
    }
    //限价  可用/价格 * (value / 100)
    if (_orderType == MSXSpotDoOrderModel.limit) {
      if (state == 0) {
        var inputPrice = controllerPrice.text.doubleSubmit();

        if (inputPrice.isNotEmpty) {
          var amountDecimal =
              getAmountStr(coin: widget.currentSymbolConfig?.quoteCurrency);
          var percentValue = (amountDecimal * Decimal.fromInt(value)) /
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

            controllerAmount.selection = TextSelection(
                affinity: TextAffinity.downstream,
                extentOffset: controllerAmount.text.length,
                baseOffset: controllerAmount.text.length);
          });
        }
      }
      if (state == 1) {
        var amountDecimal =
            getAmountStr(coin: widget.currentSymbolConfig?.baseCurrency);
        var percentValue =
            amountDecimal * (Decimal.fromInt(value)) / Decimal.parse('100');
        percentValue
            .toDouble()
            .toString()
            .toDecimalString(
                scale: widget.currentSymbolConfig?.quantityPrecision ?? 18,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.floor)
            ?.let((self) {
          controllerAmount.text = self;
          controllerAmount.selection = TextSelection(
              affinity: TextAffinity.downstream,
              extentOffset: controllerAmount.text.length,
              baseOffset: controllerAmount.text.length);
        });
      }
    }
  }

  Decimal getAmountStr({String? coin}) {
    int lotSize = stateController.symbolState?.lotSize ?? 1;
    var amountDecimal = (Decimal.parse(_getAvailableAssets(coin: coin)
                    ?.quoteAvailable
                    ?.doubleSubmit() ??
                '0') /
            lotSize.decimal)
        .toDecimal(
            scaleOnInfinitePrecision:
                widget.currentSymbolConfig?.quantityPrecision ?? 4);
    return amountDecimal;
  }

  @override
  void dispose() {
    _priceAnimationController.dispose();
    super.dispose();
  }
}
