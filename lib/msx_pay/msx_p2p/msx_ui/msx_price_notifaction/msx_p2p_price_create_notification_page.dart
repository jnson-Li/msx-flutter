import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_data_store.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_p2p_price_notification_controller.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_widget/msx_p2p_price_notification_dialog.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_c2c_crypto_list_dialog.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

enum MSXTradeType {
  buy, // 0
  sell, // 1
}

class MSXP2pPriceCreateNotificationPage extends StatefulWidget {
  const MSXP2pPriceCreateNotificationPage({super.key});

  @override
  State<MSXP2pPriceCreateNotificationPage> createState() =>
      MSX_P2pPriceCreateNotificationPageState();
}

class MSX_P2pPriceCreateNotificationPageState
    extends State<MSXP2pPriceCreateNotificationPage> {
  late MSXP2pPriceNotificationController controller;
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _controllerCrypto = TextEditingController();

  ///法币列表
  List<MSXPayFiatModel> fiatList = [];
  MSXPayFiatModel currentFiat = MSXPayFiatModel();

  ///支持的加密货币列
  List<MSXPayCryptosModel> cryptoList = [];
  MSXPayCryptosModel? currentCrypto;

  // String _currentFiat = 'cny';
  double _tipPrice = -999999;

  // 0 是买单 1 是卖单
  MSXTradeType _tradeType = MSXTradeType.buy;
  TextEditingController priceTextEditingController = TextEditingController();
  late final KeyboardVisibilityController _keyboardVisibilityController;
  late final StreamSubscription<bool>? _keyboardSubscription;

  final ScrollController _scrollController = ScrollController();
  bool _enableNextStep = false;
  bool _showPriceTip = false;
  String _priceTipString = '买入价格低于多少';
  String _priceValue = '';
  String _userEnterPrice = '';
  double _userEnterPriceDouble = 0.0;
  bool _isInitLoading = true;
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _priceController.dispose();
    _controllerCrypto.dispose();
    _keyboardSubscription?.cancel();
    _scrollController.dispose();

    _keyboardSubscription = null;
    super.dispose();
  }

  @override
  void initState() {
    try {
      controller = Get.find<MSXP2pPriceNotificationController>();
    } catch (e) {
      controller = Get.put<MSXP2pPriceNotificationController>(
          MSXP2pPriceNotificationController());
    }

    super.initState();
    // getList();
    _getPrice();

    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
      } else {}
      setState(() {}); // 触发刷新 UI
    });

    _keyboardVisibilityController = KeyboardVisibilityController();

    // 监听键盘弹出
    _keyboardSubscription =
        _keyboardVisibilityController.onChange.listen((visible) {
      if (visible) {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.offset + 40,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        });
      }
    });
  }

  Future _getPrice() async {
    if (_isInitLoading) {
      await controller.setupCreateNotificationPriceNeedData();
      _isInitLoading = false;
    }
    MSXLoading.show();
    _enableNextStep = false;
    final result = await controller.getMarketPriceCrypto2fiat(
        _tradeType.index,
        controller.selectCoinUnit.symbol ?? '',
        controller.currentFait ?? '', (error) {
      return _handleGetPriceError(error);
    });
    MSXLoading.dismiss();
    _enableNextStep = _userEnterPrice.isNotEmpty;
    _tipPrice = result?.price ?? 0.0;
    setState(() {});
    //计算
  }

  bool _handleGetPriceError(MSXJCBizError error) {
    setState(() {
      _isInitLoading = false;
      _tipPrice = 0.0;
      _enableNextStep = false;
    });
    return false;
  }

  bool _changeStatuByLimitPriceAndUserEntryPrice() {
    double? price;
    try {
      price = double.parse(_userEnterPrice);
    } catch (e) {
      price = null;
    }
    if (price == null) {
      _enableNextStep = false;
      setState(() {});
      return false;
    }
    _userEnterPriceDouble = price;
    if (_tradeType == MSXTradeType.buy && price >= _tipPrice) {
      _priceTipString = '${context.l10n().c2c_buy_must_below}${_tipPrice}';
      _showPriceTip = true;
    } else if (_tradeType == MSXTradeType.sell && price <= _tipPrice) {
      _priceTipString = '${context.l10n().c2c_sell_must_above}${_tipPrice}';
      _showPriceTip = true;
    } else {
      _showPriceTip = false;
    }
    _enableNextStep = !_showPriceTip && price > 0;
    setState(() {});
    return !_showPriceTip;
  }

  void _handleUserEnterPrice(String value) {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true, // 启用键盘避让
      appBar: MSXJCAppBar(title: context.l10n().c2c_create_alert),
      body: _isInitLoading
          ? const MSX_P2pCreatePriceNotifyShimmer()
          : GestureDetector(
              behavior: HitTestBehavior.translucent, // 确保点空白处也能响应
              onTap: () {
                FocusScope.of(context).unfocus(); // 失去焦点 → 收起键盘
              },
              child: _getBody()),
    );
  }

  Widget _getBody() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            // 添加滚动支持
            padding: EdgeInsets.fromLTRB(
                16, 12, 16, MediaQuery.of(context).viewInsets.bottom + 30),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // 货币选择
              Text(context.l10n().c2c_fiat_currency,
                  style: context.cvColors().textFirst.s14W400),
              const SizedBox(height: 8),

              InkWell(
                onTap: () {
                  showP2pNotificationSelectedFait(context,
                      selectedFait: controller.currentFait,
                      allCurrencyList: controller.allCurrencyList,
                      userCurrencyList: controller.userCurrencyList,
                      tapBack: (value) {
                    if (controller.currentFait != value?.enName) {
                      setState(() {
                        controller.currentFait = value?.enName;
                      });
                      controller.getFaitPage(fait: controller.currentFait);
                      controller.currentFait?.let((self) =>
                          SetLocalPriceNotificationP2pFait(fait: self));
                      _getPrice();
                    }
                  });
                },
                child: Container(
                  height: 48,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Text(controller.currentFait ?? '',
                          style: context.cvColors().textFirst.s14W500),
                      const Spacer(),
                      SizedBox(
                        height: 15.26,
                        width: 15.26,
                        child: SvgPicture.asset(
                          MsximageAsset.assetSvgMsxP2pCreatePriceNotifyDropDown,
                          width: 15.26,
                          height: 15.26,
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcIn,
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 市种选择
              Text(context.l10n().c2c_currency,
                  style: context.cvColors().textFirst.s14W400),
              const SizedBox(height: 8),

              InkWell(
                onTap: () {
                  showMarketCrpyto(context, controller.selectCoinUnit,
                      controller.coinUnit!, true, (model) {
                    if (controller.selectCoinUnit != model) {
                      setState(() {
                        controller.selectCoinUnit = model;
                        // _refreshPageController.toRefreshPageData(
                        //     mSymbol: selectCoinUnit.market);
                      });
                      _getPrice();
                    }
                  });
                },
                child: Container(
                  height: 48,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Text(
                          (controller.selectCoinUnit.symbol ?? '')
                              .toUpperCase(),
                          style: context.cvColors().textFirst.s14W500),
                      const Spacer(),
                      SizedBox(
                        height: 15.26,
                        width: 15.26,
                        child: SvgPicture.asset(
                          MsximageAsset.assetSvgMsxP2pCreatePriceNotifyDropDown,
                          width: 15.26,
                          height: 15.26,
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcIn,
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
              Text(context.l10n().c2c_alert_type,
                  style: context.cvColors().textFirst.s14W400),
              const SizedBox(height: 8),
              Row(
                children: [
                  // 买入
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _tradeType = MSXTradeType.buy;
                          _getPrice();
                        });
                      },
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        foregroundDecoration: BoxDecoration(
                          border: Border.all(
                            color: MSXTradeType.buy == _tradeType
                                ? context.cvColors().textFirst
                                : context.cvColors().divideFirstLine,
                            width: MSXTradeType.buy == _tradeType ? 1 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Text(
                              context.l10n().flutter_buy,
                              style: context.font16().copyWith(
                                    color: context.cvColors().textSuccess,
                                    fontWeight: MSXFontWeightXT.w500,
                                  ),
                            ),
                            const Spacer(),
                            Text(
                              context.l10n().c2c_buy_low,
                              style: context.cvColors().textFirst.s14W400,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // 卖出
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _tradeType = MSXTradeType.sell;
                          _getPrice();
                        });
                      },
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        foregroundDecoration: BoxDecoration(
                          border: Border.all(
                            color: MSXTradeType.sell == _tradeType
                                ? context.cvColors().textFirst
                                : context.cvColors().divideFirstLine,
                            width: MSXTradeType.sell == _tradeType ? 1 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Text(
                              context.l10n().flutter_sell,
                              style: context.font16().copyWith(
                                    color: context.cvColors().textError,
                                    fontWeight: MSXFontWeightXT.w500,
                                  ),
                            ),
                            const Spacer(),
                            Text(
                              context.l10n().c2c_sell_high,
                              style: context.cvColors().textFirst.s14W400,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 4),
              // 当前市场最低价
              Visibility(
                child: Row(
                  children: [
                    Text(
                        _tradeType == MSXTradeType.buy
                            ? context.l10n().c2c_market_min
                            : context.l10n().c2c_market_max,
                        style: context.cvColors().textThird.s12W400),
                    Text(' ${_tipPrice} ${controller.currentFait}',
                        style: context.cvColors().textFirst.s12W400),
                  ],
                ),
                visible: _tipPrice > 0,
              ),
              const SizedBox(height: 20),
              // 价格输入
              Text(context.l10n().price,
                  style: context.cvColors().textFirst.s14W400),

              const SizedBox(height: 8),
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _showPriceTip
                        ? context.cvColors().textError
                        : (_focusNode.hasFocus
                            ? context.cvColors().textFirst
                            : context.cvColors().bgSecond),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        focusNode: _focusNode,
                        controller: priceTextEditingController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          MSX_StrictDecimalTextInputFormatter(decimalRange: 8),
                        ],
                        style: context.cvColors().textFirst.s15W500,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          // hintText: '最低7.31',
                          // hintStyle: TextStyle(color: Colors.grey),
                        ),
                        onChanged: (value) {
                          _userEnterPrice = value;
                          _changeStatuByLimitPriceAndUserEntryPrice();
                        },
                      ),
                    ),
                    Visibility(
                      child: InkWell(
                          onTap: () {
                            priceTextEditingController.text = '';
                            setState(() {
                              _priceValue = '';
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 4),
                            child: SizedBox(
                              height: 20,
                              width: 20,
                              child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxIconsClearIcon,
                                colorFilter: ColorFilter.mode(
                                  context.cvColors().iconFillColor,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          )),
                      visible: _priceValue.length > 0,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      controller.currentFait ?? "",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: context.cvColors().textFirst,
                      ),
                    ),
                  ],
                ),
              ),
              Visibility(
                  visible: _showPriceTip,
                  child: Column(
                    children: [
                      const SizedBox(
                        height: 4,
                      ),
                      Text(_priceTipString,
                          style: context
                              .cvColors()
                              .textError
                              .s12W400
                              .copyWith(height: 16 / 12))
                    ],
                  )),
              const SizedBox(height: 8),
              // 提醒说明
              Text(context.l10n().c2c_alert_expire,
                  style: context
                      .cvColors()
                      .textThird
                      .s12W400
                      .copyWith(height: 16 / 12))
            ]),
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: InkWell(
              onTap: () async {
                _changeStatuByLimitPriceAndUserEntryPrice();
                if (_enableNextStep) {
                  // _showConfirmTransferAgain();
                  MSXLoading.show();
                  final reuslt = await controller.createPriceNotify(
                      crypto: controller.selectCoinUnit.symbol ?? '',
                      fiat: controller.currentFait ?? '',
                      tradeType: _tradeType.index,
                      price: _userEnterPriceDouble);
                  MSXLoading.dismiss();
                  if (reuslt) {
                    controller.isNeedRefershPriceNotificationPageWhenVisible =
                        true;
                    context.pop();
                  }
                }
              },
              child: Container(
                alignment: Alignment.center,
                height: 48,
                decoration: BoxDecoration(
                    color: _enableNextStep
                        ? context.cvColors().textFirst
                        : context.cvColors().divideFirstLine,
                    borderRadius: BorderRadius.circular(24)),
                child: Text(
                  context.l10n().c2c_create_alert,
                  style: context.font16().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textInverseMain),
                ),
              )),
        ),
        Platform.isIOS ? const SizedBox(height: 12) : const SizedBox(height: 0),

        // 创建提醒按钮
      ],
    );
  }
}

//MARK -- Text control input
class MSX_StrictDecimalTextInputFormatter extends TextInputFormatter {
  final int decimalRange;

  MSX_StrictDecimalTextInputFormatter({required this.decimalRange});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;

    // 1. 空值允许
    if (text.isEmpty) return newValue;

    // 2. 不允许非法字符（只允许数字和 .）
    if (!RegExp(r'^\d*\.?\d*$').hasMatch(text)) return oldValue;

    // 3. 不能是单独一个点
    if (text == '.') return oldValue;

    // 4. 不允许点开头（如 ".1"）
    if (text.startsWith('.')) return oldValue;

    // 5. 不允许前导0（除了 0.）
    if (text.length > 1 && text.startsWith('0') && !text.startsWith('0.')) {
      return oldValue;
    }

    // 6. 只能有一个小数点
    if (text.indexOf('.') != text.lastIndexOf('.')) return oldValue;

    // 7. 限制小数位数
    if (text.contains('.')) {
      final parts = text.split('.');
      if (parts.length > 1 && parts[1].length > decimalRange) {
        return oldValue;
      }
    }

    return newValue;
  }
}

class MSX_P2pCreatePriceNotifyShimmer extends StatelessWidget {
  const MSX_P2pCreatePriceNotifyShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 货币选择
                const SizedBox(width: 60, height: 14).intoShimmer(context),
                const SizedBox(height: 8),
                const SizedBox(
                  height: 48,
                  width: 300,
                ).intoShimmer(context),
                const SizedBox(height: 20),

                // 币种选择
                const SizedBox(width: 60, height: 14).intoShimmer(context),
                const SizedBox(height: 8),
                const SizedBox(height: 48, width: 300).intoShimmer(context),
                const SizedBox(height: 20),

                // 提醒类型
                const SizedBox(width: 60, height: 14).intoShimmer(context),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: const SizedBox(height: 44).intoShimmer(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: const SizedBox(height: 44).intoShimmer(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 当前市场价格提示
                const SizedBox(width: 160, height: 12).intoShimmer(context),
                const SizedBox(height: 20),

                // 价格输入
                const SizedBox(width: 60, height: 14).intoShimmer(context),
                const SizedBox(height: 8),
                const SizedBox(
                  height: 48,
                  width: 300,
                ).intoShimmer(context),
                const SizedBox(height: 8),
                const SizedBox(width: 200, height: 12).intoShimmer(context),
              ],
            ),
          ),
        ),

        // 创建按钮骨架
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: const SizedBox(height: 48).intoShimmer(context),
        ),
      ],
    );
  }
}
