import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_manage/msx_p2p_publish_adv_issue_page.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXAdvPublishIssueWidget extends StatefulWidget {
  const MSXAdvPublishIssueWidget(
      {super.key,
      required this.side,
      required this.updateAdvModelNotifier,
      required this.fromSide,
      this.id});

  final MSXP2pSide side;

  final MSXUpdateAdvModelNotifier updateAdvModelNotifier;

  final String? id;

  final MSXP2pSide fromSide;

  @override
  State<MSXAdvPublishIssueWidget> createState() => MSX_AdvPublishIssueWidgetState();
}

class MSX_AdvPublishIssueWidgetState extends State<MSXAdvPublishIssueWidget> {
  final _p2pRepository = MSXP2pRepository();
  final _financeRepository = MSXFinanceRepository();

  MSXP2pMarketConfigModel? _p2pMarketConfigModel;
  double? _availableAmount; //当前市场的可用资产

  final _amountController = TextEditingController(); //购买，出售数量
  final _minTradeController = TextEditingController(); //单笔最小购买，出售数量
  final _maxTradeController = TextEditingController(); //单笔最大购买，出售数量
  final _priceController = TextEditingController(); //购买，出售价格
  final _floatRateController = TextEditingController(); //浮动比例
  final _floatMoneyController = TextEditingController(); //浮动金额
  final _hidePriceController = TextEditingController(); //隐藏价格
  final _memoTextEditingController = TextEditingController(); //备注

  String? _feeValue;

  //参考价格集合
  Map<String, dynamic> _prices = {};

  //当前市场的参考价格
  String? _priceModel;

  //定价方式
  MSXP2pPricingMethod _p2pPricingMethod = MSXP2pPricingMethod.float;

  //浮动方式
  MSXP2pFloatingMode _p2pFloatingMode = MSXP2pFloatingMode.ratio;

  //用户的支付方式
  List<MSXP2pPayMethodModel> _payList = [];

  MSXInputAdvInfo? _inputAdvInfo;

  //比例和金额计算出的价格
  String? _calculatePrice;

  MSXAdvModel? _advModel;

  @override
  void initState() {
    super.initState();
    widget.updateAdvModelNotifier.addListener(() {
      if (widget.updateAdvModelNotifier.side == widget.side) {
        _advModel = widget.updateAdvModelNotifier.advModel;
        _getCurrencyP2pMarket(isNewPublish: _advModel == null);
      }
    });
    if (widget.id == null || widget.side != widget.fromSide) {
      _getCurrencyP2pMarket(isNewPublish: true);
    }
    _getPayList();
    _amountController.addListener(() {
      setState(() {
        _feeValue = _calculateFees();
      });
      var mAmount = _p2pMarketConfigModel?.maxAmount;
      if (mAmount.isNotNullOrEmpty == true) {
        if (_amountController.text.toDouble() > mAmount!.toDouble()) {
          _amountController.text = mAmount;
        }
      }
    });
    _maxTradeController.addListener(() {
      var mAmount = _p2pMarketConfigModel?.maxTradeAmount;
      if (mAmount.isNotNullOrEmpty == true) {
        if (_maxTradeController.text.toDouble() > mAmount!.toDouble()) {
          _maxTradeController.text = mAmount;
        }
      }
    });
    _floatRateController.addListener(() {
      if (_floatRateController.text.isEmpty) {
        setState(() {
          _calculatePrice = null;
        });
      }
      if (_floatRateController.text == '-') {
        return;
      }
      if (_floatRateController.text.doubleSubmit().toDouble() > 50) {
        _floatRateController.text = '50';
      }
      if (_floatRateController.text.doubleSubmit().toDouble() < -50) {
        _floatRateController.text = '-50';
      }
      //计算购买价格
      _rateToCalculate();
    });
    _floatMoneyController.addListener(() {
      if (_floatMoneyController.text.isEmpty) {
        setState(() {
          _calculatePrice = null;
        });
      }
      if (_floatMoneyController.text == '-') {
        return;
      }
      //计算购买价格
      _moneyToCalculate();
    });
    _memoTextEditingController.addListener(() {
      setState(() {});
    });
  }

  //输入比例去计算价格
  void _rateToCalculate() {
    if (_priceModel != null && _floatRateController.text.isNotEmpty) {
      var value = (Decimal.parse(_priceModel!) *
              Decimal.parse(_floatRateController.text.doubleSubmit())) /
          Decimal.fromInt(100);
      setState(() {
        _calculatePrice =
            (Decimal.parse(_priceModel!) + value.toDecimal()).toString();
      });
    }
  }

  //输入金额去计算价格
  void _moneyToCalculate() {
    if (_priceModel != null && _floatMoneyController.text.isNotEmpty) {
      var value = (Decimal.parse(_priceModel!) +
          Decimal.parse(_floatMoneyController.text.doubleSubmit()));
      setState(() {
        if (value > Decimal.zero) {
          _calculatePrice = value.toString();
        } else {
          _calculatePrice = null;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
        index: widget.side == MSXP2pSide.buy ? 0 : 1,
        wantKeepAlive: true,
        onLifecycleEvent: _onLifecycleEvent,
        child: _getBody());
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _getCoinAmount();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  void _getPayList() {
    _p2pRepository.getUserPayList().then((value) {
      value?.let((self) {
        setState(() {
          _payList = _fillingPayList(originPayList: self);
        });
      });
    });
  }

  List<MSXP2pPayMethodModel> _fillingPayList(
      {List<MSXP2pPayMethodModel>? originPayList}) {
    if (originPayList != null) {
      if (_advModel?.pays != null) {
        for (var element in originPayList) {
          element.select = _advModel?.pays
                  ?.firstWhereOrNull((e) => e.payId == element.payId) !=
              null;
        }
      }
      return originPayList;
    }
    return [];
  }

  void _getPrices() {
    _p2pRepository.getPrices().then((value) {
      _prices = value;
      if (_p2pMarketConfigModel != null) {
        setState(() {
          _priceModel = _prices[_p2pMarketConfigModel?.market]?.toString();
        });
        _rateToCalculate();
        _moneyToCalculate();
      }
    });
  }

  void _getCurrencyP2pMarket({bool? isNewPublish}) {
    if (isNewPublish == true) {
      _p2pRepository.getUserCurrencyList().then((value) {
        var configList = MSXP2pMarketConfigRepository().getAllMarketConfig();

        var list = configList
            .filter((mConfig) =>
                value?.firstWhereOrNull((element) =>
                        element.enName?.toLowerCase() ==
                        mConfig.currency?.toLowerCase()) !=
                    null &&
                mConfig.merchantEnabled == true)
            .toList();

        if (list.isNotEmpty) {
          setState(() {
            _p2pMarketConfigModel = list[0];
          });
          _getCoinAmount();
          _getPrices();
        } else {
          XCMToast.warning(context.l10n().no_adv_public);
        }
      });
    } else {
      // 要获取是用户传递过来的市场，
      setState(() {
        _p2pMarketConfigModel = MSXP2pMarketConfigRepository()
            .getP2pMarketConfig(market: _advModel?.market ?? '');
      });
      _getPrices();
      // 填充数据，计算手续费等
      setPageData();
      _getCoinAmount();
    }
  }

  void setPageData() {
    if (_advModel != null) {
      _advModel?.amount?.let((self) {
        _amountController.text = self;
        _feeValue = _calculateFees();
      });
      _advModel?.minTradeAmount?.let((self) {
        self
            .toDecimalString(isNeedGroupSeparator: false)
            ?.let((self2) => _minTradeController.text = self2);
      });
      _advModel?.maxTradeAmount?.let((self) {
        self
            .toDecimalString(isNeedGroupSeparator: false)
            ?.let((self2) => _maxTradeController.text = self2);
      });
      if (_p2pMarketConfigModel?.isAcceptFloatPrice == 1) {
        if (_advModel?.acceptModel == 1 && _advModel?.floatModel == 0) {
          _p2pPricingMethod = MSXP2pPricingMethod.fixed;
        } else if (_advModel?.acceptModel == 0) {
          _p2pPricingMethod = MSXP2pPricingMethod.fixed;
        } else {
          _p2pPricingMethod = MSXP2pPricingMethod.float;
        }
      } else {
        _p2pPricingMethod = MSXP2pPricingMethod.fixed;
      }

      _p2pFloatingMode = _advModel?.priceAdjustmentRange == null
          ? MSXP2pFloatingMode.ratio
          : MSXP2pFloatingMode.amount;

      if (_p2pFloatingMode == MSXP2pFloatingMode.ratio) {
        _advModel?.floatRate?.let((self) {
          self.toDecimalString(isNeedGroupSeparator: false)?.let((self2) {
            _floatRateController.text = self2;
            _rateToCalculate();
          });
        });
      } else {
        _advModel?.priceAdjustmentRange?.let((self) {
          self.toDecimalString(isNeedGroupSeparator: false)?.let((self2) {
            _floatMoneyController.text = self2;
            _moneyToCalculate();
          });
        });
      }

      _advModel?.limitPrice?.let((self) {
        self
            .toDecimalString(isNeedGroupSeparator: false)
            ?.let((self2) => _hidePriceController.text = self2);
      });

      _payList = _fillingPayList(originPayList: _payList);
      _advModel?.memo?.let((self) {
        _memoTextEditingController.text = self;
      });

      if (_p2pPricingMethod == MSXP2pPricingMethod.fixed) {
        _advModel?.price?.let((self) {
          self
              .toDecimalString(isNeedGroupSeparator: false)
              ?.let((self2) => _priceController.text = self2);
        });
      }
    }
    setState(() {});
  }

  //获取当前市场的可用资产
  void _getCoinAmount() {
    if (widget.side == MSXP2pSide.buy || _p2pMarketConfigModel?.symbol == null) {
      return;
    }
    _financeRepository.getCoinAmount(
        coinName: [_p2pMarketConfigModel?.symbol ?? '']).then((value) {
      var amount = value?.assets?.firstWhereOrNull(
          (element) => element.currency == _p2pMarketConfigModel?.symbol);
      if (amount != null) {
        setState(() {
          _availableAmount = (Decimal.parse(amount.availableAmount ?? '0') /
                  (Decimal.parse(_p2pMarketConfigModel?.makerSellFee ?? '0') +
                      Decimal.fromInt(1)))
              .toDouble();
        });
      } else {
        setState(() {
          _availableAmount = 0;
        });
      }
    });
  }

  Widget _getBody() {
    bool feeLayoutShow = (widget.side == MSXP2pSide.buy &&
            _p2pMarketConfigModel?.makerBuyFee != null &&
            (_p2pMarketConfigModel?.makerBuyFee ?? '0').toDouble() > 0) ||
        (widget.side == MSXP2pSide.sell &&
            _p2pMarketConfigModel?.makerSellFee != null &&
            (_p2pMarketConfigModel?.makerSellFee ?? '0').toDouble() > 0);
    String unit = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: _p2pMarketConfigModel?.symbol ?? '')
            ?.displayName ??
        '';
    return Column(
      children: [
        Expanded(
            child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _getLine(),
              _getTitleWidget(
                  title: context.l10n().basic_set,
                  rightWidget: widget.side == MSXP2pSide.sell
                      ? _getBasicRightWidget()
                      : null),
              _getItemContentWidget(
                  title: context.l10n().otc_issue_market,
                  issueItem: MSXIssueItem.jump,
                  rightValue: _p2pMarketConfigModel?.market
                          ?.toUpperCase()
                          .replaceAll('_', '/') ??
                      '',
                  itemCanTap: _advModel == null,
                  onTap: () {
                    if (_advModel != null) {
                      return;
                    }
                    //选择交易市场页面
                    MSXP2pRouters()
                        .goChooseTradingMarketsPage(context)
                        .then((value) {
                      if (value is MSXP2pMarketConfigModel) {
                        clearInputContent();
                        setState(() {
                          _p2pMarketConfigModel = value;
                          _p2pPricingMethod =
                              _p2pMarketConfigModel?.isAcceptFloatPrice == 1
                                  ? MSXP2pPricingMethod.float
                                  : MSXP2pPricingMethod.fixed;
                          _priceModel = _prices[_p2pMarketConfigModel?.market]
                              ?.toString();
                          setState(() {});
                          _getCoinAmount();
                        });
                      }
                    });
                  }),
              _getItemContentWidget(
                  title: widget.side == MSXP2pSide.buy
                      ? context.l10n().buy_amount
                      : context.l10n().sell_quantity,
                  issueItem: MSXIssueItem.input,
                  textEditingController: _amountController,
                  rightValue:
                      _p2pMarketConfigModel?.symbol?.toUpperCase() ?? '',
                  decimalDigits: _p2pMarketConfigModel?.coinDecimal,
                  hintText: context.l10n().p2p_limit_number.format([
                    _p2pMarketConfigModel?.minAmount?.toDecimalString() ?? '',
                    _p2pMarketConfigModel?.maxAmount?.toDecimalString() ?? ''
                  ])),
              Visibility(
                visible: feeLayoutShow,
                child: Column(
                  children: [
                    _getItemContentWidget(
                        issueItem: MSXIssueItem.text,
                        title: '${context.l10n().registration_fee}（$unit）',
                        hintIconTap: () {
                          var feeValue = (widget.side == MSXP2pSide.buy
                                  ? _p2pMarketConfigModel?.makerBuyFee
                                  : _p2pMarketConfigModel?.makerSellFee) ??
                              '0';
                          var value =
                              '${(Decimal.parse(feeValue) * Decimal.fromInt(100)).toString().toDecimalString()}%';
                          String content = (widget.side == MSXP2pSide.buy
                                  ? context.l10n().fee_note
                                  : context.l10n().fee_sell_note_tips)
                              .format([value]);
                          showBasicDialog(
                              context: context,
                              title: context.l10n().registration_fee,
                              content: content,
                              positiveText: context.l10n().jc_i_know);
                        },
                        rightValue: _feeValue,
                        decimalDigits: _p2pMarketConfigModel?.coinDecimal,
                        rightValue2: unit),
                    _getLine(),
                  ],
                ),
              ),
              _getItemContentWidget(
                  issueItem: MSXIssueItem.input,
                  title: widget.side == MSXP2pSide.buy
                      ? context.l10n().min_per_sale_buy
                      : context.l10n().min_per_sale_sell,
                  textEditingController: _minTradeController,
                  decimalDigits: _p2pMarketConfigModel?.coinDecimal,
                  hintText:
                      '${context.l10n().min_amount} ${_p2pMarketConfigModel?.minTradeAmount?.toDecimalString() ?? ''}',
                  rightValue: unit),
              _getItemContentWidget(
                  issueItem: MSXIssueItem.input,
                  title: widget.side == MSXP2pSide.buy
                      ? context.l10n().max_per_sale_buy
                      : context.l10n().max_per_sale_sell,
                  textEditingController: _maxTradeController,
                  decimalDigits: _p2pMarketConfigModel?.coinDecimal,
                  hintText:
                      '${context.l10n().maximum} ${_p2pMarketConfigModel?.maxTradeAmount?.toDecimalString() ?? ''}',
                  rightValue: unit),
              _getLine(),
              _getTitleWidget(
                  title: context.l10n().price_set,
                  rightWidget: Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: EasyRichText(
                          '${context.l10n().reference_price} ${_priceModel ?? ''} ${_p2pMarketConfigModel?.currency?.toUpperCase() ?? ''}',
                          patternList: [
                            EasyRichTextPattern(
                                targetString: context.l10n().reference_price,
                                style: context.font14().copyWith(
                                    color: context
                                        .cvColors()
                                        .textDisable))
                          ],
                          defaultStyle: context.font14()),
                    ),
                  )),
              _getItemContentWidget(
                  issueItem: MSXIssueItem.jump,
                  title: context.l10n().pricing,
                  rightValue: _p2pPricingMethod.getMethodName(context),
                  itemCanTap: _p2pMarketConfigModel?.isAcceptFloatPrice == 1,
                  onTap: () {
                    if (_p2pMarketConfigModel?.isAcceptFloatPrice == 1) {
                      showItemChooseDialog(context,
                              list: [
                                MSXP2pPricingMethod.fixed.getMethodName(context),
                                MSXP2pPricingMethod.float.getMethodName(context)
                              ],
                              selectedIndex:
                                  _p2pPricingMethod == MSXP2pPricingMethod.fixed
                                      ? 0
                                      : 1)
                          .then((value) {
                        _calculatePrice = null;
                        _floatRateController.clear();
                        _floatMoneyController.clear();
                        _priceController.clear();
                        setState(() {
                          switch (value["index"]) {
                            case 1:
                              _p2pPricingMethod = MSXP2pPricingMethod.float;
                              break;
                            default:
                              _p2pPricingMethod = MSXP2pPricingMethod.fixed;
                          }
                        });
                      });
                    }
                  }),
              Visibility(
                visible: _p2pPricingMethod == MSXP2pPricingMethod.fixed,
                child: _getItemContentWidget(
                    issueItem: MSXIssueItem.input,
                    title: widget.side == MSXP2pSide.buy
                        ? context.l10n().buy_price
                        : context.l10n().otc_sell_price,
                    textEditingController: _priceController,
                    hintText: widget.side == MSXP2pSide.buy
                        ? context.l10n().input_buy_price
                        : context.l10n().input_sell_price,
                    rightValue:
                        _p2pMarketConfigModel?.currency?.toUpperCase() ?? ''),
              ),
              Visibility(
                  visible: _p2pPricingMethod == MSXP2pPricingMethod.float,
                  child: _getItemContentWidget(
                      issueItem: MSXIssueItem.jump,
                      title: context.l10n().floating_type,
                      rightValue: _p2pFloatingMode.getMethodName(context),
                      onTap: () {
                        showItemChooseDialog(context,
                                list: [
                                  MSXP2pFloatingMode.ratio.getMethodName(context),
                                  MSXP2pFloatingMode.amount.getMethodName(context)
                                ],
                                selectedIndex:
                                    _p2pFloatingMode == MSXP2pFloatingMode.ratio
                                        ? 0
                                        : 1)
                            .then((value) {
                          _calculatePrice = null;
                          _floatRateController.clear();
                          _floatMoneyController.clear();
                          _priceController.clear();
                          setState(() {
                            switch (value["index"]) {
                              case 1:
                                _p2pFloatingMode = MSXP2pFloatingMode.amount;
                                break;
                              default:
                                _p2pFloatingMode = MSXP2pFloatingMode.ratio;
                            }
                          });
                        });
                      })),
              Visibility(
                  visible: _p2pPricingMethod == MSXP2pPricingMethod.float &&
                      _p2pFloatingMode == MSXP2pFloatingMode.ratio,
                  child: _getItemContentWidget(
                    issueItem: MSXIssueItem.input,
                    title: MSXP2pFloatingMode.ratio.getMethodName(context),
                    decimalDigits: 2,
                    rightValue: '%',
                    formatList: <TextInputFormatter>[
                      MSXNumberTextInputFormatter(
                          decimalDigits: 2,
                          allowNegative: true,
                          decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                          groupSeparator: MSXAppInfoManager().groupSeparator()),
                    ],
                    textEditingController: _floatRateController,
                    signed: true,
                    hintIconTap: () {
                      showBasicDialog(
                          context: context,
                          title: context.l10n().set_floating_rate_title,
                          content: context.l10n().set_floating_rate_content,
                          positiveText: context.l10n().jc_i_know);
                    },
                    hintText: context.l10n().input_floating_rate,
                  )),
              Visibility(
                  visible: _p2pPricingMethod == MSXP2pPricingMethod.float &&
                      _p2pFloatingMode == MSXP2pFloatingMode.amount,
                  child: _getItemContentWidget(
                      issueItem: MSXIssueItem.input,
                      decimalDigits: _p2pMarketConfigModel?.moneyDecimal,
                      hintIconTap: () {
                        showBasicDialog(
                            context: context,
                            title: context.l10n().set_floating_price_title,
                            content: context
                                .l10n()
                                .set_floating_price_content
                                .format([
                              _p2pMarketConfigModel?.currency?.toUpperCase() ??
                                  ''
                            ]),
                            positiveText: context.l10n().jc_i_know);
                      },
                      formatList: <TextInputFormatter>[
                        MSXNumberTextInputFormatter(
                            decimalDigits:
                                _p2pMarketConfigModel?.moneyDecimal ?? 8,
                            allowNegative: true,
                            decimalSeparator:
                                MSXAppInfoManager().decimalSeparator(),
                            groupSeparator: MSXAppInfoManager().groupSeparator()),
                      ],
                      signed: true,
                      hintText: context.l10n().input_floating_price,
                      textEditingController: _floatMoneyController,
                      rightValue:
                          _p2pMarketConfigModel?.currency?.toUpperCase() ?? '',
                      title: MSXP2pFloatingMode.amount.getMethodName(context))),
              Visibility(
                visible: _p2pPricingMethod == MSXP2pPricingMethod.float,
                child: _getItemContentWidget(
                    issueItem: MSXIssueItem.text,
                    title: widget.side == MSXP2pSide.buy
                        ? context.l10n().buy_price
                        : context.l10n().otc_sell_price,
                    hintIconTap: () {
                      showBasicDialog(
                          context: context,
                          title: context.l10n().tips,
                          content: context.l10n().buy_sell_price_content,
                          positiveText: context.l10n().jc_i_know);
                    },
                    hintText: context.l10n().auto_price,
                    rightValue: _calculatePrice?.toDecimalString(),
                    rightValue2:
                        _p2pMarketConfigModel?.currency?.toUpperCase() ?? ''),
              ),
              Visibility(
                  visible: _p2pPricingMethod == MSXP2pPricingMethod.float,
                  child: _getItemContentWidget(
                      issueItem: MSXIssueItem.input,
                      title: context.l10n().hidden_price,
                      textEditingController: _hidePriceController,
                      hintIconTap: () {
                        showBasicDialog(
                            context: context,
                            title: context.l10n().tips,
                            content: context.l10n().buy_hidden_price_content,
                            positiveText: context.l10n().jc_i_know);
                      },
                      hintText: context.l10n().input_hidden_price,
                      rightValue:
                          _p2pMarketConfigModel?.currency?.toUpperCase() ??
                              '')),
              _getLine(),
              _getTitleWidget(title: context.l10n().otc_payment_method),
              ListView.builder(
                itemBuilder: _itemBuilder,
                itemCount: _payList.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
              ),
              _getLine(),
              _getTitleWidget(title: context.l10n().trade_show),
              Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Text(context.l10n().partner_jc_apply_remark,
                            style: context.font14()),
                        Expanded(
                          child: Text(''), // 中间用Expanded控件
                        ),
                        Text(
                          '${_memoTextEditingController.text.length}/500',
                          style: context.font14().copyWith(
                              color: context.cvColors().textDisable),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    height: 100,
                    decoration: BoxDecoration(
                        color: context.cvColors().bgInputBoxBg,
                        borderRadius: BorderRadius.circular(8)),
                    child: Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _memoTextEditingController,
                          maxLength: 500,
                          textInputAction: TextInputAction.newline,
                          style: context.font16(),
                          focusNode: null,
                          textAlign: TextAlign.start,
                          cursorColor: context.cvColors().main,
                          decoration: InputDecoration(
                              hintText: context
                                  .l10n()
                                  .deposite_more_address_input_mark,
                              isCollapsed: true,
                              constraints: const BoxConstraints(minHeight: 100),
                              border: InputBorder.none,
                              counterText: '',
                              hintStyle: context.font16().copyWith(
                                  color: context
                                      .cvColors()
                                      .textDisable)),
                        ),
                      ),
                    ]),
                  ),
                  Container(
                    height: 100,
                  ),
                ],
              )
            ],
          ),
        )),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, Platform.isIOS ? 30 : 14),
          child: MSXCommonButton(
            context.l10n().copytrade_next_step,
            onTap: () {
              if (_infoSuccess()) {
                setInputAdvInfo();
                MSXP2pRouters.goAdvDetailPage(context, inputAdvInfo: _inputAdvInfo,
                    callBack: (bool value) {
                  if (value) {
                    context.popHybrid(value);
                  }
                });
              }
            })
        )
      ],
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    MSXP2pPayMethodModel model = _payList[index];
    return InkWell(
      onTap: () {
        bool isSelect = !(model.select ?? false);
        setState(() {
          _payList[index].select = isSelect;
        });
      },
      child: Container(
        height: 50,
        padding: const EdgeInsets.only(left: 16),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                      child: Row(
                    children: [
                      SizedBox(
                          width: 15,
                          height: 15,
                          child: MSXJCNetWorkImage(model.icon ?? '')),
                      const SizedBox(
                        width: 15,
                      ),
                      Text(
                        model.payName ?? '',
                        style: context
                            .font16()
                            .copyWith(fontWeight: MSXFontWeightXT.medium2),
                      ),
                    ],
                  )),
                  SvgPicture.asset(model.select == true
                      ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                      : MsximageAsset.assetSvgMsxQuotaUnselectIcon),
                  const SizedBox(
                    width: 16,
                  )
                ],
              ),
            ),
            Visibility(
              visible: index != _payList.length - 1,
              child: Container(
                color: context.cvColors().bgStrokePrimaryLine,
                height: 1,
                width: double.infinity,
              ),
            )
          ],
        ),
      ),
    );
  }

  Decoration getDecoration() {
    return BoxDecoration(color: context.cvColors().bgFirst, boxShadow: [
      BoxShadow(
        color: context.cvColors().blackWhiteA8,
        blurRadius: 2, //阴影模糊程度
        spreadRadius: 2, //阴影扩散程度
      )
    ]);
  }

  Widget _getBasicRightWidget() {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
              '${context.l10n().quantity_available_sale} ${_availableAmount.toString().toDecimalString(scale: _p2pMarketConfigModel?.coinDecimal ?? 2, mode: MSXRoundingMode.floor) ?? ''} ${_p2pMarketConfigModel?.symbol?.toUpperCase() ?? ''}',
              style: context.font14()),
          const SizedBox(
            width: 8,
          ),

          ///todo 暂时无划转
          // InkWell(
          //   onTap: () {
          //     pushToTransfer(
          //         from: 'FUTURES_U',
          //         to: 'SPOT',
          //         currency: _p2pMarketConfigModel?.symbol);
          //   },
          //   child: Container(
          //     decoration: BoxDecoration(
          //       border: Border(
          //           bottom:
          //               BorderSide(color: context.cvColors().main, width: 1.0)),
          //     ),
          //     child: Text(context.l10n().transfer,
          //         style: context
          //             .font14()
          //             .copyWith(color: context.cvColors().main)),
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget _getTitleWidget({required String title, Widget? rightWidget}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Text(title,
              style:
                  context.font18().copyWith(fontWeight: MSXFontWeightXT.medium)),
          rightWidget ?? Container(),
        ],
      ),
    );
  }

  Widget _getItemContentWidget(
      {String? title,
      required MSXIssueItem issueItem,
      String? rightValue,
      String? rightValue2,
      int? decimalDigits,
      String? hintText,
      bool? itemCanTap = true,
      VoidCallback? hintIconTap,
      TextEditingController? textEditingController,
      List<TextInputFormatter>? formatList,
      bool signed = false,
      VoidCallback? onTap}) {
    Widget rightWidget;
    switch (issueItem) {
      case MSXIssueItem.jump:
        rightWidget = Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
              color: context.cvColors().bgInputBoxBg,
              borderRadius: BorderRadius.circular(8)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                  child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    rightValue ?? '',
                    style: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                        ),
                  ),
                ],
              )),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWalletsWithddrawTriDown, noDark: true),
                width: 12,
                height: 6,
                cacheColorFilter: false,
              ),
            ],
          ),
        );
        break;
      case MSXIssueItem.input:
        rightWidget = Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
              color: context.cvColors().bgInputBoxBg,
              borderRadius: BorderRadius.circular(8)),
          child: Row(
            children: [
              Expanded(
                  child: TextField(
                      controller: textEditingController,
                      keyboardType: TextInputType.numberWithOptions(
                          decimal: true, signed: signed),
                      style: context.font16(),
                      inputFormatters: formatList ??
                          [
                            MSXNumberTextInputFormatter(
                                decimalDigits: decimalDigits ?? 8,
                                decimalSeparator:
                                    MSXAppInfoManager().decimalSeparator(),
                                groupSeparator:
                                    MSXAppInfoManager().groupSeparator()),
                          ],
                      decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: hintText,
                          hintStyle: context.font16().copyWith(
                              color:
                                  context.cvColors().textDisable)))),
              const SizedBox(
                width: 5,
              ),
              Text(
                rightValue ?? '',
                style:
                    context.font16().copyWith(fontWeight: MSXFontWeightXT.medium),
              )
            ],
          ),
        );
        break;
      case MSXIssueItem.text:
        rightWidget = Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
              color: context.cvColors().bgInputBoxBg,
              borderRadius: BorderRadius.circular(8)),
          child: Row(
            children: [
              Visibility(
                visible: rightValue.isNotNullOrEmpty,
                child: Text(
                  rightValue ?? '',
                  style: context.font16(),
                ),
              ),
              Visibility(
                  visible:
                      hintText.isNotNullOrEmpty && rightValue.isNullOrEmpty,
                  child: Expanded(
                    child: Text(
                      hintText ?? '',
                      style: context.font16().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                  )),
              const SizedBox(
                width: 5,
              ),
              Text(
                rightValue2 ?? '',
                style: context.font16(),
              ),
            ],
          ),
        );
        break;
      default:
        rightWidget = Container();
    }
    return InkWell(
      onTap: () {
        onTap?.call();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Visibility(
                visible: hintIconTap != null,
                child: InkWell(
                  child: Container(
                    decoration: BoxDecoration(
                        border: RDottedLineBorder(
                      dottedLength: 1,
                      dottedSpace: 2,
                      bottom: BorderSide(
                        color: context.cvColors().textSecond,
                      ),
                    )),
                    child: Text(
                      title ?? '',
                      style: context.font14().copyWith(
                          color: context.cvColors().textFirst),
                    ),
                  ),
                  onTap: () {
                    hintIconTap?.call();
                  },
                ),
              ),
              Visibility(
                visible: hintIconTap == null,
                child: Text(
                  title ?? '',
                  style: context.font14().copyWith(
                      color: context.cvColors().textFirst),
                ),
              ),
              const SizedBox(
                height: 10,
              ),
              rightWidget
            ]),
      ),
    );
  }

  Widget _getLine() {
    return Container(
      color: context.cvColors().divideFirstLine,
      height: 1,
      width: double.infinity,
    );
  }

  //计算手续费
  String _calculateFees() {
    var fee = (widget.side == MSXP2pSide.buy
            ? _p2pMarketConfigModel?.makerBuyFee
            : _p2pMarketConfigModel?.makerSellFee) ??
        '0';
    var input =
        _amountController.text.isNotEmpty ? _amountController.text : '0';
    return (Decimal.parse(input) * Decimal.parse(fee))
            .toString()
            .toDecimalString(
                scale: _p2pMarketConfigModel?.coinDecimal ?? 2,
                mode: widget.side == MSXP2pSide.buy
                    ? MSXRoundingMode.floor
                    : MSXRoundingMode.ceil) ??
        '0';
  }

  bool _infoSuccess() {
    var mAmount = _p2pMarketConfigModel?.minAmount;
    if (mAmount.isNotNullOrEmpty == true) {
      if (_amountController.text.isEmpty) {
        XCMToast.warning(widget.side == MSXP2pSide.buy
            ? context.l10n().input_buy_number
            : context.l10n().input_sell_number);
        return false;
      } else {
        if (_amountController.text.toDouble() < mAmount!.toDouble()) {
          XCMToast.warning(widget.side == MSXP2pSide.buy
              ? context
                  .l10n()
                  .buy_number_min
                  .format([mAmount.toDecimalString() ?? ''])
              : '${context.l10n().sell_number_min} ${mAmount.toDecimalString() ?? ''}');
          return false;
        }
      }
    }
    if (_minTradeController.text.isEmpty) {
      XCMToast.warning(widget.side == MSXP2pSide.buy
          ? context.l10n().input_buy_amount_min
          : context.l10n().input_sell_amount_min);
      return false;
    } else {
      var mMinAmount = _p2pMarketConfigModel?.minTradeAmount;
      if (mMinAmount.isNotNullOrEmpty == true) {
        if (_minTradeController.text.toDouble() < mMinAmount!.toDouble()) {
          XCMToast.warning(widget.side == MSXP2pSide.buy
              ? context
                  .l10n()
                  .one_order_min_buy
                  .format([mMinAmount.toDecimalString() ?? ''])
              : context
                  .l10n()
                  .one_order_min_sell
                  .format([mMinAmount.toDecimalString() ?? '']));
          return false;
        }
      }
    }
    if (_maxTradeController.text.isEmpty) {
      XCMToast.warning(widget.side == MSXP2pSide.buy
          ? context.l10n().input_one_order_max_buy_number
          : context.l10n().input_one_order_max_sell_number);
      return false;
    }
    if (_minTradeController.text.isNotEmpty &&
        _maxTradeController.text.isNotEmpty) {
      if (_minTradeController.text.toDouble() >=
          _maxTradeController.text.toDouble()) {
        XCMToast.warning(widget.side == MSXP2pSide.buy
            ? context.l10n().min_max_buy_tip
            : context.l10n().min_max_sell_tip);
        return false;
      }
    }
    if (_p2pPricingMethod == MSXP2pPricingMethod.fixed) {
      if (_priceController.text.isEmpty) {
        XCMToast.warning(context.l10n().input_buy_price);
        return false;
      }
    }
    if (_p2pPricingMethod == MSXP2pPricingMethod.float) {
      if (_p2pFloatingMode == MSXP2pFloatingMode.ratio) {
        if (_floatRateController.text.isEmpty) {
          XCMToast.warning(context.l10n().input_floating_rate);
          return false;
        }
      } else {
        if (_floatMoneyController.text.isEmpty) {
          XCMToast.warning(context.l10n().input_floating_price);
          return false;
        } else {
          if (_calculatePrice == null) {
            XCMToast.warning(context.l10n().right_floating_price);
            return false;
          }
        }
      }
    }
    if (!_payList.any((element) => element.select == true)) {
      XCMToast.warning(context.l10n().select_one_pay_method);
      return false;
    }
    return true;
  }

  void setInputAdvInfo() {
    var feeValue = (widget.side == MSXP2pSide.buy
            ? _p2pMarketConfigModel?.makerBuyFee
            : _p2pMarketConfigModel?.makerSellFee) ??
        '0';
    var value = (Decimal.parse(feeValue) * Decimal.fromInt(100)).toString();
    _inputAdvInfo = MSXInputAdvInfo(
        id: _advModel?.id,
        p2pMarketConfigModel: _p2pMarketConfigModel,
        side: widget.side,
        amount: _amountController.text.doubleSubmit(),
        fee: _feeValue,
        feeRate: value,
        minTradeAmount: _minTradeController.text.doubleSubmit(),
        maxTradeAmount: _maxTradeController.text.doubleSubmit(),
        pricingMethod: _p2pPricingMethod,
        price: _p2pPricingMethod == MSXP2pPricingMethod.fixed
            ? _priceController.text.doubleSubmit()
            : _calculatePrice,
        floatingMode: _p2pFloatingMode,
        floatPrice: _floatMoneyController.text.doubleSubmit(),
        floatRate: _floatRateController.text.doubleSubmit(),
        hidePrice: _hidePriceController.text.doubleSubmit(),
        payList: _payList.filter((element) => element.select == true).toList(),
        memo: _memoTextEditingController.text);
  }

  void clearInputContent() {
    setState(() {
      _calculatePrice = '';
    });
    _amountController.clear();
    _minTradeController.clear();
    _maxTradeController.clear();
    _priceController.clear();
    _floatRateController.clear();
    _floatMoneyController.clear();
  }
}

enum MSXIssueItem {
  jump, //跳转选择类型item
  input, //输入类型item
  text, //普通文本的item
}
