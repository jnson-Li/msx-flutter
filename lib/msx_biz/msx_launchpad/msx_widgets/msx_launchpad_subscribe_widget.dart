import 'dart:math';

import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_overview_repository.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_subscribe_result_widget.dart';

import '../../../msx_common/msx_textfield_widget.dart';

class MSXLaunchpadSubscribeWidgetModel {
  int? id;

  // 活动形式名称
  MSXLaunchpadProductType? configFormName;

  // 认购类型 1:抢购，2:申购
  num? applyType;

  // 支付币种
  String? currencyPay;

  // 出售币种
  String? currencyReceive;

  // 数量小数位
  int? decimalOfNumber;

  // 单价
  num? price;

  // 最小认购金额
  num? minMoney;

  // 最大认购金额
  num? maxMoney;

  // 剩余数量
  num? remaining;

  MSXLaunchpadSubscribeWidgetModel({
    this.id,
    this.configFormName,
    this.applyType,
    this.currencyPay,
    this.currencyReceive,
    this.decimalOfNumber,
    this.price,
    this.minMoney,
    this.maxMoney,
    this.remaining,
  });

  MSXLaunchpadSubscribeWidgetModel.fromModel(MSXIeoConfigDetail model) {
    id = model.id;
    configFormName = model.configFormName;
    applyType = model.applyType;
    currencyPay = model.currencyPay;
    currencyReceive = model.currencyReceive;
    decimalOfNumber = model.decimalOfNumber;
    price = model.price;
    minMoney = model.minMoney;
    maxMoney = model.quota;
    remaining = model.remaining;
  }
}

/// 认购方式
enum MSX_SubscribeType {
  // 按金额
  byMoney,
  // 按数量
  byAmount,
}

class MSXLaunchpadSubscribeWidget extends StatefulWidget {
  const MSXLaunchpadSubscribeWidget({super.key, required this.model});

  final MSXLaunchpadSubscribeWidgetModel model;

  @override
  State<MSXLaunchpadSubscribeWidget> createState() =>
      MSX_LaunchpadSubscribeWidgetState();
}

class MSX_LaunchpadSubscribeWidgetState extends State<MSXLaunchpadSubscribeWidget>
    with SingleTickerProviderStateMixin {
  final _repository = MSXStarterRepository();

  late TabController _tabController;

  final _editController = TextEditingController();

  /// 认购类型
  MSX_SubscribeType _type = MSX_SubscribeType.byMoney;

  /// 用户可用资产
  String? _availableAmount;

  /// 个人资金限制对应可申购数量
  String? _maxCanSubscribe;

  /// 已持仓数量
  String? _position;

  String _inputText = '';

  /// 最多可领取数量
  Decimal get _maxReceive {
    final maxCanSubscribe = _maxCanSubscribe?.decimal ?? Decimal.zero;
    final maxMoney = widget.model.maxMoney?.decimal ?? Decimal.zero;
    final maxSetting =
        min(maxCanSubscribe.toDouble(), maxMoney.toDouble()).decimal;

    Decimal canSubScribe = maxSetting - (_position?.decimal ?? Decimal.zero);
    final remainingAmount = widget.model.remaining?.decimal ?? Decimal.zero;
    return max(min(canSubScribe.toDouble(), remainingAmount.toDouble()), 0.0)
        .decimal;
  }

  /// 剩余金额
  Decimal get _remainingMoney {
    final price = widget.model.price?.decimal ?? Decimal.zero;
    return _remainingAmount * price;
  }

  /// 剩余数量
  Decimal get _remainingAmount {
    return widget.model.remaining?.decimal ?? Decimal.zero;
  }

  // 最小认购
  Decimal get _minSubscribe {
    switch (_type) {
      case MSX_SubscribeType.byMoney:
        return _minSubscribeMoney;
      case MSX_SubscribeType.byAmount:
        return _minSubscribeAmount;
    }
  }

  // 最小认购金额
  Decimal get _minSubscribeMoney {
    return widget.model.minMoney?.decimal ?? Decimal.zero;
  }

  // 最小认购数量
  Decimal get _minSubscribeAmount {
    final price = widget.model.price?.decimal ?? Decimal.one;
    return _minSubscribeMoney | price;
  }

  // 最大可认购
  Decimal get _maxSubscribe {
    switch (_type) {
      case MSX_SubscribeType.byMoney:
        return max(_maxSubscribeMoney.toDouble(), 0.0).decimal;
      case MSX_SubscribeType.byAmount:
        return max(
                min(_maxSubscribeAmount.toDouble(),
                    _remainingAmount.toDouble()),
                0.0)
            .decimal;
    }
  }

  // 最大认购金额
  Decimal get _maxSubscribeMoney {
    // 资产
    final available = _availableAmount?.decimal ?? Decimal.zero;
    // 设定
    final price = widget.model.price?.decimal ?? Decimal.one;
    final maxCanSubscribe = (_maxCanSubscribe?.decimal ?? Decimal.zero);
    final maxMoney = widget.model.maxMoney?.decimal ?? Decimal.zero;
    final maxSubscribe =
        min(maxCanSubscribe.toDouble(), maxMoney.toDouble()).decimal;

    final setting = maxSubscribe - (_position?.decimal ?? Decimal.zero) * price;
    // 产品
    final remainingAmount = widget.model.remaining?.decimal ?? Decimal.zero;
    final remaining = remainingAmount * price;
    Decimal money =
        max(min(setting.toDouble(), remaining.toDouble()), 0.0).decimal;
    if (widget.model.configFormName == MSXLaunchpadProductType.overFund) {
      money = setting.toDouble().decimal;
    }
    return money;
  }

  // 最大认购数量
  Decimal get _maxSubscribeAmount {
    final price = widget.model.price?.decimal ?? Decimal.one;
    return _maxSubscribeMoney | price;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      final index = _tabController.index;
      switch (index) {
        case 0:
          if (_type != MSX_SubscribeType.byMoney) {
            _inputText = '';
            _editController.text = '';
          }
          setState(() {
            _type = MSX_SubscribeType.byMoney;
          });
          break;
        case 1:
          if (_type != MSX_SubscribeType.byAmount) {
            _inputText = '';
            _editController.text = '';
          }
          setState(() {
            _type = MSX_SubscribeType.byAmount;
          });
          break;
        default:
          break;
      }
    });
    _getUserFund();
    _getMaxCanSubscribe();
    _fetchPosition();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: AnimatedPadding(
        padding: MediaQuery.of(context).viewInsets,
        duration: const Duration(milliseconds: 50),
        child: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          onPanDown: (_) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: SingleChildScrollView(
            child: widget.model.configFormName == MSXLaunchpadProductType.airDrop
                ? _airdropWidget(context)
                : _subscribeWidget(context),
          ),
        ),
      ),
    );
  }

  Widget _airdropWidget(BuildContext context) {
    final currencyReceiveName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyReceive ?? '')
            ?.displayName ??
        widget.model.currencyReceive?.toUpperCase();
    final receivePrecision = widget.model.decimalOfNumber ?? 18;

    final maxReceive = _maxReceive;
    bool isAvailable = maxReceive > Decimal.zero;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${context.l10n().launchpad_claim_available_amount}($currencyReceiveName)',
              style: context.h4(),
            ),
            const SizedBox(width: 6),
            Text(
              '${maxReceive.toDouble().toDecimalString(scale: receivePrecision, mode: MSXRoundingMode.floor) ?? '-'}',
              style: context.h4().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 50),
        MSXRoundedButton(
          context.l10n().jc_receive,
          height: 48,
          textColor: isAvailable
              ? context.cvColors().textBlack
              : context.cvColors().textIconStaticDisabledButtonText,
          backgroundColor: isAvailable
              ? context.cvColors().main
              : context.cvColors().mainA40,
          onPressed: () {
            if (isAvailable) {
              _submit();
            }
          },
        ),
      ],
    );
  }

  // 认购
  Widget _subscribeWidget(BuildContext context) {
    final currencyPayName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyPay ?? '')
            ?.displayName ??
        widget.model.currencyPay?.toUpperCase();
    final payPrecision = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyPay ?? '')
            ?.maxPrecision ??
        18;
    final currencyReceiveName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyReceive ?? '')
            ?.displayName ??
        widget.model.currencyReceive?.toUpperCase();
    final receivePrecision = widget.model.decimalOfNumber ?? 18;

    final price = widget.model.price?.decimal ?? Decimal.one;
    bool isAvailable = _inputText.decimal >= _minSubscribe &&
        _inputText.decimal <= _maxSubscribe;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            border: Border(
              bottom: BorderSide(
                color: context.cvColors().bgStrokePrimaryLine,
              ),
            ),
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TabBar(
              controller: _tabController,
              padding: EdgeInsets.zero,
              isScrollable: true,
              indicator: const MSXJCCustomIndicator(),
              labelPadding: const EdgeInsetsDirectional.only(end: 22),
              tabs: [
                Tab(text: context.l10n().subscription_by_amount, height: 30),
                Tab(text: context.l10n().subscription_by_quantity, height: 30),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${context.l10n().price}($currencyPayName)',
              style: context.font14().copyWith(
                    color: context.cvColors().textThird,
                  ),
            ),
            Text(
              '${widget.model.price?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.floor)}',
              style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _type == MSX_SubscribeType.byMoney
                  ? '${context.l10n().subscription_amount}($currencyPayName)'
                  : '${context.l10n().subscription_quantity}($currencyReceiveName)',
              style: context.font14().copyWith(),
            ),
            const SizedBox(height: 4),
            MSXTextFieldWidget(
              controller: _editController,
              hintText: _hintText(context),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                MSXNumberTextInputFormatter(
                    decimalDigits: _type == MSX_SubscribeType.byMoney
                        ? payPrecision
                        : receivePrecision,
                    decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                    groupSeparator: MSXAppInfoManager().groupSeparator())
              ],
              onChanged: (text) {
                setState(() {
                  if (text.decimal > _maxSubscribe) {
                    final t = _maxSubscribe.toString().toDecimalString(
                            scale: _type == MSX_SubscribeType.byMoney
                                ? payPrecision
                                : receivePrecision,
                            isNeedGroupSeparator: false,
                            mode: MSXRoundingMode.floor) ??
                        '';
                    _inputText = t;
                    _editController.text = t;
                  } else {
                    _inputText = text;
                  }
                });
              },
              suffixIcon: InkWell(
                onTap: () {
                  final t = _maxSubscribe.toString().toDecimalString(
                          scale: _type == MSX_SubscribeType.byMoney
                              ? payPrecision
                              : receivePrecision,
                          isNeedGroupSeparator: false,
                          mode: MSXRoundingMode.floor) ??
                      '';
                  _editController.text = t;
                  setState(() {
                    _inputText = t;
                  });
                },
                child: Text(
                  context.l10n().maximum,
                  style: context.h3().copyWith(
                        fontWeight: MSXFontWeightXT.medium2,
                        color: context.cvColors().main,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // 可用余额
            Row(
              children: [
                Text(
                  '${context.l10n().jc_available_balance}($currencyPayName)',
                  style: context.h4(),
                ),
                // const SizedBox(width: 8),
                // InkWell(
                //   onTap: () {
                //     context.popHybrid();
                //     pushToTransfer(
                //         to: 'SPOT',
                //         from: 'FUTURES_U',
                //         currency: widget.model.currencyPay);
                //   },
                //   child: SvgPicture.asset(
                //     context.asset(MsximageAsset.assetSvgMsxLaunchpadAdd),
                //     width: 14,
                //     height: 14,
                //   ),
                // ),
                const Spacer(),
                Text(
                  '${_availableAmount?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.floor) ?? zeroFormatted()}',
                  style: context.h4().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // 剩余可认购
            Row(
              children: [
                InkWell(
                  onTap: () {
                    showBasicDialog(
                      context: context,
                      title: context.l10n().hint,
                      content:
                          context.l10n().launchpad_remaining_subscription_desc,
                      positiveText: context.l10n().i_know,
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: RDottedLineBorder(
                        dottedLength: 3,
                        dottedSpace: 2,
                        bottom: BorderSide(
                          color: context.cvColors().textThird,
                        ),
                      ),
                    ),
                    child: Text(
                      '${context.l10n().launchpad_remaining_subscription}(${_type == MSX_SubscribeType.byMoney ? currencyPayName : currencyReceiveName})',
                      style: context.h4(),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${_maxSubscribe.toDouble().toDecimalString(scale: _type == MSX_SubscribeType.byMoney ? payPrecision : receivePrecision, mode: MSXRoundingMode.floor) ?? '-'}',
                  style: context.h4().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _type == MSX_SubscribeType.byMoney
                      ? context.l10n().subscription_quantity
                      : context.l10n().subscription_amount,
                  style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                ),
                Text(
                  '${(_type == MSX_SubscribeType.byMoney ? _inputText.decimal | price : _inputText.decimal * price).toDouble().toDecimalString(scale: _type == MSX_SubscribeType.byMoney ? receivePrecision : payPrecision, mode: MSXRoundingMode.floor)} ${_type == MSX_SubscribeType.byMoney ? currencyReceiveName : currencyPayName}',
                  style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                ),
              ],
            ),
            const SizedBox(height: 14),
            MSXRoundedButton(
              context.l10n().confirm,
              height: 48,
              textColor: isAvailable
                  ? context.cvColors().textBlack
                  : context.cvColors().textIconStaticDisabledButtonText,
              backgroundColor: isAvailable
                  ? context.cvColors().main
                  : context.cvColors().mainA40,
              onPressed: () {
                if (isAvailable) {
                  _submit();
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  // text field placeholder
  String _hintText(BuildContext context) {
    String? displayName;
    int? precision;
    switch (_type) {
      case MSX_SubscribeType.byMoney:
        final config = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyPay ?? '');
        displayName =
            config?.displayName ?? widget.model.currencyPay?.toUpperCase();
        precision = config?.maxPrecision;
        return context.l10n().min_subscribe_money.format([
          _minSubscribe.toDouble().toDecimalString(
                  scale: precision ?? 18, mode: MSXRoundingMode.floor) ??
              '--',
          displayName ?? '--'
        ]);
      case MSX_SubscribeType.byAmount:
        final config = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyReceive ?? '');
        displayName =
            config?.displayName ?? widget.model.currencyReceive?.toUpperCase();
        precision = widget.model.decimalOfNumber;
        return context.l10n().min_subscribe_amount.format([
          _minSubscribe.toDouble().toDecimalString(
                  scale: precision ?? 18, mode: MSXRoundingMode.ceil) ??
              '--',
          displayName ?? '--'
        ]);
    }
  }

  // 获取用户资产
  void _getUserFund() {
    final currency = widget.model.currencyPay;
    _repository.getCoinAmount([currency ?? '']).then((value) {
      value?.assets
          ?.firstWhereOrNull((element) => element.currency == currency)
          ?.availableAmount
          ?.let((self) {
        setState(() {
          _availableAmount = self;
        });
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  // 查询个人资金限制对应可申购额
  void _getMaxCanSubscribe() {
    _repository
        .getMaxCanSubscribe(productId: widget.model.id ?? 0)
        .then((value) {
      setState(() {
        _maxCanSubscribe = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  // 用户已持仓数量
  void _fetchPosition() {
    MSXFinanceOverviewRepository()
        .productPosition(productId: widget.model.id ?? 0)
        .then((value) {
      setState(() {
        _position = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 认购
  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    String amount;
    final isAirDrop =
        widget.model.configFormName == MSXLaunchpadProductType.airDrop;
    if (isAirDrop) {
      amount = _maxReceive.toString();
    } else {
      switch (_type) {
        case MSX_SubscribeType.byMoney:
          amount = _inputText;
          break;
        case MSX_SubscribeType.byAmount:
          final price = widget.model.price?.decimal ?? Decimal.one;
          amount = (_inputText.decimal * price).toString();
          break;
      }
    }
    MSXLoading.show();
    _repository
        .subProduct(
      id: widget.model.id ?? 0,
      amount: amount,
      currency: widget.model.currencyPay ?? '',
    )
        .then((value) {
      MSXLoading.dismiss();
      final context = Global.navigatorKey.currentContext;
      context?.popHybrid();
      if (context != null) {
        _showResult(context);
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
    MSXEventsTrackUtil.track(MSXLaunchpadEvent.launchpadProjectCollectClick.name,
        properties: {
          'project_id': widget.model.id ?? 0,
          'project_name': widget.model.configFormName.toString() ?? '',
          'collect_coin_type': widget.model.currencyPay ?? '',
          'collect_number': amount,
        });
  }

  /// 结果展示
  void _showResult(BuildContext context) {
    String amount;
    String? money;
    final isAirDrop =
        widget.model.configFormName == MSXLaunchpadProductType.airDrop;
    if (isAirDrop) {
      amount = _maxReceive.toString();
    } else {
      final price = widget.model.price?.decimal ?? Decimal.one;
      switch (_type) {
        case MSX_SubscribeType.byMoney:
          final receivePrecision = widget.model.decimalOfNumber ?? 18;
          money = _inputText;
          amount = (_inputText.decimal | price).toString().toDecimalString(
                  isNeedGroupSeparator: false,
                  mDecimalSeparator: '.',
                  scale: receivePrecision,
                  mode: MSXRoundingMode.floor) ??
              '0';
          money = (amount.decimal * price).toString();
          break;
        case MSX_SubscribeType.byAmount:
          amount = _inputText;
          money = (_inputText.decimal * price).toString();
          break;
      }
    }
    showJCModalBottomSheet2(
      context,
      contentWidget: MSXLaunchpadSubscribeResultWidget(
        model: MSXLaunchpadSubscribeResultModel(
          configFormName: widget.model.configFormName,
          currencyPay: widget.model.currencyPay,
          currencyReceive: widget.model.currencyReceive,
          decimalOfNumber: widget.model.decimalOfNumber,
          price: widget.model.price,
          amount: amount,
          money: money,
        ),
      ),
    );
  }
}
