import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_show_freeze_page.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_purchase/msx_p2p_purchase_buy_dialog.dart';

import '../../../../msx_common/msx_textfield_widget.dart';

/// 交易方式
enum MSXPurchaseTypes {
  // 按数量
  byAmount(0),
  // 按金额
  byMoney(1);

  final int value;

  const MSXPurchaseTypes(this.value);
}

class MSXP2pPurchasePage extends StatefulWidget {
  const MSXP2pPurchasePage({super.key, required this.model});

  final MSXAdvModel model;

  @override
  State<MSXP2pPurchasePage> createState() => MSXP2pPurchasePageState();
}

class MSXP2pPurchasePageState extends State<MSXP2pPurchasePage>
    with TickerProviderStateMixin, LifecycleAware, LifecycleMixin {
  final _repository = MSXP2pRepository();

  late TabController _tabController;
  int _tabIndex = 0;

  /// 买/卖
  late MSXP2pSide _side;

  /// 市场配置
  MSXP2pMarketConfigModel? _config;

  /// 资产
  MSXAsset? _asset;

  /// 用户的支付方式
  List<MSXP2pPayMethodModel>? _userPayMethods;
  List<MSXP2pPayMethodModel>? _availablePayMethods;

  MSXPurchaseTypes _purchaseType = MSXPurchaseTypes.byMoney;

  final _textEditingController = TextEditingController();
  final _textFocusNode = FocusNode();

  /// 支付方式
  MSXP2pPayMethodModel? _payMethod;

  String _value = '';

  /// t+1 冻结金额
  MSXRiskFreezeTotal? risk;

  /// 购买/出售币种名
  String get currencyName =>
      MSXCurrencyConfigRepository().getCurrencyConfig(currency: _config?.symbol ?? '')?.displayName ??
      _config?.symbol?.toUpperCase() ??
      '';

  /// 法币名
  String get symbolName => _config?.currency?.toUpperCase() ?? '';

  /// 最小值
  Decimal? get minAmount =>
      isByMoney ? widget.model.minAmount?.decimal : widget.model.minTradeAmount?.decimal;

  /// 最大值
  Decimal? get maxAmount =>
      isByMoney ? widget.model.maxAmount?.decimal : widget.model.maxTradeAmount?.decimal;

  /// 可用数量
  Decimal get availableMaxAmount {
    final amount = isByMoney
        ? (widget.model.amount?.decimal ?? Decimal.zero) *
            (widget.model.price?.decimal ?? Decimal.one)
        : widget.model.amount?.decimal ?? Decimal.zero;
    final max = maxAmount ?? Decimal.zero;
    Decimal available;
    if (isBuy) {
      available = max < amount ? max : amount;
    } else {
      final fund = balance;
      final configMax = max < amount ? max : amount;
      available = fund < configMax ? fund : configMax;
    }
    return available
            .toString()
            .toDecimalString(
                scale: (isByMoney ? moneyDecimal : coinDecimal) ?? 18, mode: MSXRoundingMode.floor)
            ?.reverseFormat()
            ?.decimal ??
        Decimal.zero;
  }

  /// 资产
  Decimal get balance {
    final asset = _asset?.availableAmount?.decimal ?? Decimal.zero;
    final available = asset | (Decimal.one + (feeRate ?? Decimal.zero));
    final price = widget.model.price?.decimal ?? Decimal.one;
    final coinResult = available
            .toString()
            .toDecimalString(scale: coinDecimal ?? 18, mode: MSXRoundingMode.floor)
            ?.reverseFormat()
            ?.decimal ??
        Decimal.zero;
    final moneyResult = coinResult * price;
    return isByMoney ? moneyResult : coinResult;
  }

  /// 购买/出售数量、我将得到/支付
  Decimal? get amount {
    final input = _value.reverseFormat()?.decimal ?? Decimal.zero;
    final price = widget.model.price?.decimal ?? Decimal.one;
    Decimal amount;
    MSXRoundingMode mode;
    if (isByMoney) {
      amount = input | price;
      mode = isBuy ? MSXRoundingMode.floor : MSXRoundingMode.ceil;
    } else {
      amount = input * price;
      mode = isBuy ? MSXRoundingMode.ceil : MSXRoundingMode.floor;
    }
    return amount
        .toStringAsFixed((isByMoney ? coinDecimal : moneyDecimal) ?? 18)
        .toDecimalString(scale: (isByMoney ? coinDecimal : moneyDecimal) ?? 18, mode: mode)
        ?.reverseFormat()
        ?.decimal;
  }

  /// 手续费
  Decimal? get fee {
    final input = _value.reverseFormat()?.decimal ?? Decimal.zero;
    Decimal fee;
    if (isByMoney) {
      final price = widget.model.price?.decimal ?? Decimal.one;
      fee = (input | price) * (feeRate ?? Decimal.zero);
    } else {
      fee = input * (feeRate ?? Decimal.zero);
    }
    return fee
        .toString()
        .toDecimalString(scale: coinDecimal ?? 18, mode: MSXRoundingMode.floor)
        ?.reverseFormat()
        ?.decimal;
  }

  /// 手续费率
  Decimal? get feeRate => isBuy ? _config?.takerBuyFee?.decimal : _config?.takerSellFee?.decimal;

  /// 金额精度
  int? get moneyDecimal => _config?.moneyDecimal;

  /// 币种精度
  int? get coinDecimal => _config?.coinDecimal;

  /// 是否购买
  bool get isBuy => _side == MSXP2pSide.buy;

  /// 是否按金额购买/出售
  bool get isByMoney => _purchaseType == MSXPurchaseTypes.byMoney;
  bool _nonAndroid13=true;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(initialIndex: _tabIndex, length: 2, vsync: this);
    isShowAllFromAndroidDevice();
    MSXWithdrawRepository().riskTotal().then((value) {
      risk = value;
    });
    _textFocusNode.addListener(() {
      if (_textEditingController.text.isEmpty) {
        setState(() {});
      }
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        _side = widget.model.types == 1 ? MSXP2pSide.sell : MSXP2pSide.buy;
        final market = widget.model.market;
        _config = MSXP2pMarketConfigRepository().getP2pMarketConfig(market: market ?? '');
        if (isBuy) {
          Future.delayed(const Duration(milliseconds: 500), () {
            showP2pPurchaseBuyDialog(context);
          });
        }
        break;
      case LifecycleEvent.visible:
        if (isBuy) {
          _payMethod = widget.model.pays?.first;
        } else {
          _getUserFund();
          _getUserPayList();
        }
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
          title:
              '${isBuy ? context.l10n().asset_seed_buy : context.l10n().asset_seed_sell} $currencyName',
        ),
        resizeToAvoidBottomInset: false,
        body: Container(
          height: kJCScreenUtil.screenHeight - kJCScreenUtil.navBarHeight,
          decoration: BoxDecoration(color: context.cvColors().bgFirst
              // gradient: LinearGradient(
              //   begin: Alignment.topCenter,
              //   end: Alignment.bottomCenter,
              //   colors: [
              //     context.cvColors().bgThird,
              //     context.cvColors().bgFirst,
              //   ],
              // ),
              ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                _priceWidget(context),
                _purchaseWidget(context),
                _tipsWidget(context),
                _merchantMessageWidget(context),
                SizedBox(height: kJCScreenUtil.bottomBarHeight),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _priceWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                context.l10n().otc_price,
                style: context.h4().copyWith(
                    color: context.cvColors().textSecond, fontWeight: MSXFontWeightXT.medium),
              ),
              const SizedBox(width: 10),
              Text(
                '${widget.model.price?.toDecimalString() ?? '--'} ${widget.model.fiat ?? '--'}',
                style: context.h4().copyWith(
                    color: _side == MSXP2pSide.buy
                        ? context.cvColors().positive
                        : context.cvColors().negative),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _purchaseWidget(BuildContext context) {
    final decimal = isByMoney ? moneyDecimal : coinDecimal;

    bool isAvailable = false;
    final min = minAmount;
    final input = (_value.reverseFormat() ?? 0).decimal;
    if (min != null && input >= min) {
      isAvailable = true;
    }

    final limitTitle = isByMoney ? context.l10n().otc_limit_price : context.l10n().otc_limit_amount;
    bool isInvalidLimit = _value.isNotEmpty && input < (min ?? Decimal.zero);
    final limit =
        '${minAmount.toString().toDecimalString(scale: decimal ?? 18)} - ${maxAmount.toString().toDecimalString(scale: decimal ?? 18)} ${isByMoney ? symbolName : currencyName}';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.cvColors().divideFirstLine,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: context.cvColors().splashColor,
            blurRadius: 20,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TabBar(
                dividerHeight: 0,
                tabAlignment: TabAlignment.start,
                controller: _tabController,
                isScrollable: true,
                indicatorWeight: 3,
                indicatorColor: context.cvColors().main,
                indicatorPadding: const EdgeInsetsDirectional.only(start: 12, end: 12),
                labelPadding: const EdgeInsets.only(right: 16),
                labelStyle: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                unselectedLabelStyle: context.h3().copyWith(
                    color: context.cvColors().textSecond, fontWeight: MSXFontWeightXT.medium),
                onTap: (value) {
                  switch (value) {
                    case 0:
                      if (_purchaseType == MSXPurchaseTypes.byAmount) {
                        _updateInputValue('');
                      }
                      _purchaseType = MSXPurchaseTypes.byMoney;
                      break;
                    case 1:
                      if (_purchaseType == MSXPurchaseTypes.byMoney) {
                        _updateInputValue('');
                      }
                      _purchaseType = MSXPurchaseTypes.byAmount;
                      break;
                    default:
                      break;
                  }
                  setState(() {
                    _tabIndex = value;
                  });
                },
                tabs: [
                  Tab(
                    text: context.l10n().otc_by_amount,
                    height: 32,
                  ),
                  Tab(
                    text: context.l10n().otc_by_quantity,
                    height: 32,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MSXTextFieldWidget(
              focusNode: _textFocusNode,
              height: 48,
              controller: _textEditingController,
              style: context.h7(),
              borderRadius: BorderRadius.circular(8),
              border: _textFocusNode.hasFocus == false
                  ? null
                  : Border.all(
                      color:
                          isInvalidLimit ? context.cvColors().red : context.cvColors().textFirst,
                      width: 2,
                    ),
              hintText: isByMoney
                  ? context.l10n().third_pay_input_amount
                  : context.l10n().otc_input_amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                MSXNumberTextInputFormatter(
                    decimalDigits: decimal ?? 8,
                    decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                    groupSeparator: MSXAppInfoManager().groupSeparator()),
              ],
              suffixIcon: Row(
                children: [
                  Text(
                    isByMoney ? symbolName : currencyName,
                    style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium, height: 1),
                  ),
                  Visibility(
                    visible:( !isByMoney&&_nonAndroid13),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: InkWell(
                        onTap: _onSelectAll,
                        child: Text(
                          context.l10n().all,
                          style: context.h7().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: context.cvColors().main,
                              height: 1),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              onChanged: _updateInputValue,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  "$limitTitle $limit",
                  style: context.font12().copyWith(
                        color: isInvalidLimit
                            ? context.cvColors().red
                            : context.cvColors().textFirst,
                      ),
                ),
              ],
            ),
            Offstage(
              offstage: isBuy,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          isByMoney
                              ? context.l10n().quantity_available_amount
                              : context.l10n().quantity_available_sale,
                          style: context.h4().copyWith(color: context.cvColors().textSecond),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          balance.toString().toDecimalString(
                                  scale: (isByMoney ? moneyDecimal : coinDecimal) ?? 18,
                                  mode: MSXRoundingMode.floor) ??
                              zeroFormatted(),
                          style: context.h4().copyWith(color: context.cvColors().textFirst),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isByMoney ? symbolName : currencyName,
                          style: context.h4().copyWith(color: context.cvColors().textFirst),
                        )
                      ],
                    ),

                    ///TODO 划转本期暂无
                    // InkWell(
                    //   onTap: _onTransfer,
                    //   child: Text(
                    //     context.l10n().transfer,
                    //     style: context.h4().copyWith(
                    //           color: context.cvColors().main,
                    //           decoration: TextDecoration.underline,
                    //         ),
                    //   ),
                    // ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: _onSelectPayMethod,
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Builder(builder: (context) {
                  final payMethod = _payMethod;
                  if (payMethod != null) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            // SizedBox(
                            //   width: 20,
                            //   height: 20,
                            //   child: MSXJCNetWorkImage(payMethod.icon ?? ''),
                            // ),
                            // const SizedBox(width: 8),
                            Text(
                              payMethod.payName ?? '--',
                              style: context.h7(),
                            ),
                          ],
                        ),
                        SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxIconsArrowDown, noDark: true),
                          colorFilter:
                              ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                        ),
                      ],
                    );
                  } else {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(width: 60, height: 20).intoShimmer(context),
                        SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxIconsArrowDown, noDark: true),
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textIconCommonQuaternary, BlendMode.srcATop),
                        ),
                      ],
                    );
                  }
                }),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Text(
                  isBuy
                      ? isByMoney
                          ? context.l10n().buy_amount
                          : context.l10n().otc_will_pay
                      : isByMoney
                          ? context.l10n().sell_quantity
                          : context.l10n().third_pay_get,
                  style: context.h3().copyWith(
                      color: context.cvColors().textSecond,
                      fontSize: 15,
                      fontWeight: MSXFontWeightXT.medium),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    Text(
                      amount?.toString().toDecimalString(
                              scale: (isByMoney ? coinDecimal : moneyDecimal) ?? 18) ??
                          zeroFormatted(),
                      style: context.h3().copyWith(
                          color: context.cvColors().textFirst, fontWeight: MSXFontWeightXT.medium),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isByMoney ? currencyName : symbolName,
                      style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                    ),
                  ],
                ),
              ],
            ),
            Visibility(
              // visible: feeRate != null && feeRate != Decimal.zero,
              visible: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: _onFeeTip,
                      child: Row(
                        children: [
                          Text(
                            context.l10n().fee,
                            style: context.h3().copyWith(
                                color: context.cvColors().textSecond,
                                fontWeight: MSXFontWeightXT.medium),
                          ),
                          const SizedBox(width: 3),
                          SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxP2pFeeTip),
                            width: 14,
                            height: 14,
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          fee?.toString().toDecimalString(scale: coinDecimal ?? 18) ??
                              zeroFormatted(),
                          style: context.h3().copyWith(
                              color: context.cvColors().textSecond,
                              fontWeight: MSXFontWeightXT.medium),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          currencyName,
                          style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            MSXRoundedButton(
              borderRadius: 1000,
              fontSize: 15,
              isBuy ? context.l10n().limit_buy : context.l10n().limit_sell,
              height: 48,
              textColor: isAvailable
                  ? context.cvColors().textIconStaticPrimaryWhite
                  : context.cvColors().textDisable,
              backgroundColor: isBuy
                  ? isAvailable
                      ? context.cvColors().positive
                      : context.cvColors().bgButtonGray
                  : isAvailable
                      ? context.cvColors().negative
                      : context.cvColors().bgButtonGray,
              onPressed: () {
                if (isAvailable) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  _onConfirm();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
  /// 显示全部
   void isShowAllFromAndroidDevice(){
    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      deviceInfo.androidInfo.then((androidInfo){
        _nonAndroid13=androidInfo.version.release!='13';
      });

    }
  }

  Widget _tipsWidget(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 10),
      decoration: BoxDecoration(
        // color: context.cvColors().mainA10,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        children: [
          Expanded(
            child: EasyRichText(
              context.l10n().otc_buy_tips,
              // patternList: [
              //   EasyRichTextPattern(
              //     targetString: context.l10n().t_1_limit,
              //     hasSpecialCharacters: true,
              //     recognizer: TapGestureRecognizer()
              //       ..onTap = () {
              //         showBasicDialog(
              //           context: context,
              //           title: context.l10n().t_1_limit,
              //           content: context.l10n().buy_otc_t_1_tip,
              //           positiveText: context.l10n().jc_i_know,
              //         );
              //       },
              //     style: context.h5(),
              //   ),
              // ],
              defaultStyle:
                  context.h5().copyWith(height: 16 / 11, color: context.cvColors().textSecond),
            ),
          ),
        ],
      ),
    );
  }

  Widget _merchantMessageWidget(BuildContext context) {
    final memo = widget.model.memo;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Container(
            height: 1,
            color: context.cvColors().bgStrokeTertiaryLine,
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () {
              final userId = widget.model.userId;
              if (userId != null && userId.isNotNullOrBlank) {
                MSXP2pRouters.startP2PBusinessCenter(context,
                    businessId: userId, market: widget.model.market ?? '');
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              // decoration: BoxDecoration(
              //   border: Border(
              //     bottom:
              //         BorderSide(color: context.cvColors().bgStrokePrimaryLine),
              //   ),
              // ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        widget.model.user?.simple?.nickName ?? '--',
                        style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                      ),
                      Visibility(
                        visible: widget.model.user?.simple?.userType == 3,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 3),
                          child: SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxP2pMerchantVerifyTag, noDark: true),
                              width: 10,
                              height: 12),
                        ),
                      ),
                    ],
                  ),
                  SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxIconsRightIcon)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().otc_average_release_time,
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.medium, color: context.cvColors().textFirst),
                ),
                Text(
                  '${widget.model.user?.merchant?.passAvgTime?.toDecimalString()}min',
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.medium, color: context.cvColors().textFirst),
                ),
              ],
            ),
          ),
          memo.isNotNullOrEmpty
              ? Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n().remark,
                            style: context.font14().copyWith(color: context.cvColors().textFirst),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            memo ?? '',
                            style: context.h4().copyWith(
                                fontWeight: MSXFontWeightXT.medium,
                                color: context.cvColors().textSecond),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : MSXEmptyDataWidget(
                  top: 30,
                  drawablePadding: 10,
                  bottom: 50,
                  prompt: context.l10n().p2p_no_memo,
                ),
        ],
      ),
    );
  }

  /// 全部
  void _onSelectAll() {
    final max = availableMaxAmount;
    _updateInputValue(max.toString().toDecimalString(isNeedGroupSeparator: false) ?? '');
  }

  /// 更新输入内容
  void _updateInputValue(String text) {
    _value = text;
    if (_value.isNotEmpty) {
      final max = availableMaxAmount;
      if ((text.reverseFormat() ?? 0).decimal > max) {
        _value = max.toString().toDecimalString(isNeedGroupSeparator: false) ?? '';
      }
    }
    if (_textEditingController.text != _value) {
      _textEditingController.text = _value;
    }
    setState(() {});
  }

  /// 划转
  void _onTransfer() {
    final currency = _config?.symbol;
    if (currency != null) {
      pushToTransfer(from: 'FINANCE', to: 'SPOT', currency: currency);
    }
  }

  /// 选择支付方式
  void _onSelectPayMethod() {
    final pays = widget.model.pays;
    if (pays != null) {
      showJCModalBottomSheet2(
        context,
        title: context.l10n().otc_choose_pay_way,
        contentWidget: Container(
          height: 300,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: context.cvColors().bgStrokePrimaryLine),
            ),
          ),
          child: ListView.builder(
            itemCount: pays.length,
            itemBuilder: (context, index) {
              final pay = pays[index];
              return InkWell(
                onTap: () {
                  context.popHybrid();
                  setState(() {
                    _payMethod = pay;
                  });
                },
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: context.cvColors().bgStrokePrimaryLine),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          // SizedBox(
                          //   width: 20,
                          //   height: 20,
                          //   child: MSXJCNetWorkImage(pay.icon ?? ''),
                          // ),
                          // const SizedBox(width: 8),
                          Text(
                            pay.payName ?? '--',
                            style: context.h3(),
                          ),
                        ],
                      ),
                      Visibility(
                        visible: pay.payId == _payMethod?.payId,
                        child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxIconsIconChecked, noDark: true),
                          colorFilter:
                              ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
  }

  /// 手续费提示
  void _onFeeTip() {
    final title = isBuy ? context.l10n().buy_order_fee : context.l10n().sell_order_fee;
    final content = isBuy
        ? context
            .l10n()
            .fee_buy_note_tips
            .format(['${(_config?.takerBuyFee ?? '0').getPercentValue(digits: null)}%'])
        : context
            .l10n()
            .fee_ordering_note
            .format(['${(_config?.takerSellFee ?? '0').getPercentValue(digits: null)}%']);
    showBasicDialog(
      context: context,
      title: title,
      content: content,
      positiveText: context.l10n().jc_i_know,
    );
  }

  // 获取用户资产
  void _getUserFund() {
    MSXStarterRepository().getCoinAmount(null).then((value) {
      final assets = value?.assets;
      if (assets != null) {
        setState(() {
          _asset = assets.firstOrNullWhere(
              (element) => element.currency?.toUpperCase() == _config?.symbol?.toUpperCase());
        });
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 获取支付方式
  void _getUserPayList() {
    _repository.getUserPayList().then((value) {
      _userPayMethods = value?.filter((e) => e.status == 1).toList();
      _availablePayMethods = _getAvailablePayMethods();
      setState(() {
        _payMethod = _availablePayMethods?.first;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 买卖双方共有的支付方式（用于出售）
  List<MSXP2pPayMethodModel>? _getAvailablePayMethods() {
    final pays = widget.model.pays;
    if (pays != null) {
      return pays.where((e1) {
        final userPays = _userPayMethods;
        if (userPays != null) {
          return userPays.filter((e2) => e1.payId == e2.payId).isNotEmpty;
        } else {
          return false;
        }
      }).toList();
    } else {
      return null;
    }
  }

  /// 提交
  void _onConfirm() {
    MSXEventsTrackUtil.track(isBuy ? eventCtoCDepositSubmitClick : eventCtoCWithdrawSubmitClick,
        properties: {
          'deposit_coin_type': widget.model.market,
          'deposit_coin_amount': _value.reverseFormat()?.toString(),
          'currency_type': symbolName,
          'currency_amount': amount?.toString(),
          'pay_method': _payMethod?.payId?.toString(),
        });
    if (isBuy) {
      MSXLoading.show();
      _repository.getP2pUserInfo().then((value) {
        if (value?.simple?.userType == 3) {
          MSXLoading.dismiss();
          showBasicDialog(
            context: context,
            title: context.l10n().jc_reminder,
            content: context.l10n().no_shop_buy,
            positiveText: context.l10n().jc_sure,
          );
        } else {
          _onOrder();
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    } else {
      final list =
          _availablePayMethods?.filter((element) => element.payId == _payMethod?.payId).toList();
      if (list != null && list.isNotEmpty) {
        MSXLoading.show();
        _onOrder();
      } else {
        showBasicDialog(
          context: context,
          title: context.l10n().jc_reminder,
          content: context.l10n().otc_sell_add_method_remind,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().otc_go_to_add_pay_method,
          positiveOnPressed: () {
            context.popHybrid();
            MSXP2pRouters.startP2PPersonalCenter(context);
          },
        );
      }
    }
  }

  /// 下单
  void _onOrder() {
    final entrust = MSXP2pEntrustDTO(
        adId: widget.model.id ?? '',
        amount: _value.reverseFormat()?.toString() ?? '',
        buyTypes: _purchaseType.value.toString(),
        type: widget.model.type ?? '1',
        acceptorId: widget.model.acceptorId ?? '',
        acceptorName: widget.model.acceptorName ?? '',
        market: widget.model.market ?? '',
        price: widget.model.price?.toString() ?? '',
        types: widget.model.types?.toString() ?? '',
        payId: _payMethod?.payId?.toString() ?? '');
    _repository
        .doOrder(
      entrust: entrust,
      errorHandler: (error) {
        MSXLoading.dismiss();
        String key;
        List<String>? params;
        switch (error.type) {
          case MSXJCErrorType.jc4:
            key = error.mc;
            params = error.ma.map((it) => it.toString()).toList();
            break;
          default:
            key = error.message;
            break;
        }

        switch (key) {
          case 'OTC_WITHDRAW_1001':
            if (risk == null || (risk?.details?.isEmpty ?? true)) {
              return true;
            }
            String value = context
                .l10n()
                .p2p_sell_risk_desc
                .format([risk!.toUsdtTotalAmountView?.toDecimalString() ?? '']);
            showBasicDialog(
                context: context,
                content: value,
                negativeText: context.l10n().view_more,
                positiveText: context.l10n().ok,
                negativeOnPressed: () {
                  context.popHybrid();
                  showFreezeDetail();
                },
                title: context.l10n().jc_reminder);
            break;
          default:
            var value = MSXLocalizationUtils.getString(context, key, args : params);
            String subtitle = '';
            if (kDebugMode) {
              subtitle = error.requestOptions.path;
            }
            XCMToast.error(value, subtitle: subtitle);
            break;
        }
        return true;
      },
    )
        .then((value) {
      MSXLoading.dismiss();
      MSXP2pRouters.goP2pOrderDetail(context, value.toString(), isReplace: true);
    });
  }

  showFreezeDetail() {
    if (risk == null || (risk?.details?.isEmpty ?? true)) {
      return;
    }
    showJCSafeModalBottomSheet(
        context,
        context.l10n().withdraw_unlocked_see_detail,
        MSXWalletShowFreezePage(
          risk: risk!,
          type: MSXWalletShowFreezeType.p2p,
        ),
        null);
  }
}
