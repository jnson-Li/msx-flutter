import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_coin_introduction_page.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_risk_limits.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_trading_rules.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFuturesInformationController extends ChangeNotifier {
  String? symbol;

  String? futuresTypeApi;

  /// 更新数据
  updateSymbol({required String data, required String api}) {
    symbol = data;
    futuresTypeApi = api;
    notifyListeners();
  }

  @override
  void dispose() {
    symbol = null;
    super.dispose();
  }
}

class MSXFuturesKLineInformationPage extends StatefulWidget {
  //交易对
  final String symbol;

  //fapi或dapi，合约类型
  final String futuresTypeApi;

  final MSXFuturesInformationController? controller;

  const MSXFuturesKLineInformationPage({
    super.key,
    required this.symbol,
    required this.futuresTypeApi,
    this.controller,
  });

  @override
  State<MSXFuturesKLineInformationPage> createState() =>
      MSX_FuturesKLineInformationPage();
}

class MSX_FuturesKLineInformationPage extends State<MSXFuturesKLineInformationPage> {
  Color oneTextColor = Colors.transparent;
  Color oneBtnBgColor = Colors.transparent;

  Color twoTextColor = Colors.transparent;
  Color twoBtnBgColor = Colors.transparent;

  Color threeTextColor = Colors.transparent;
  Color threeBtnBgColor = Colors.transparent;
  int selectPositin = 0;

  late String _symbol;
  late String _futuresTypeApi;

  //持仓单位
  late String? positionUnit = "";

  //币种信息
  late String? coinName = "";

  final _coinIntroductionController = MSXCoinIntroductionController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _changeBackgroundColor(1);
    });
    _symbol = widget.symbol;
    _futuresTypeApi = widget.futuresTypeApi;
    _getSymbolInfo();
    widget.controller?.addListener(() {
      final symbol = widget.controller?.symbol;
      final futuresTypeApi = widget.controller?.futuresTypeApi;
      if (symbol != null && futuresTypeApi != null) {
        _symbol = symbol;
        _futuresTypeApi = futuresTypeApi;
        _getSymbolInfo();
      }
    });
  }

  // 信息页独立解析市场配置；切换币对/市场或销毁后不应用旧结果。
  void _getSymbolInfo() async {
    final requestedSymbol = _symbol;
    final requestedApi = _futuresTypeApi;
    final market = MSXFuturesMarketDataRepository.marketForApi(requestedApi);
    MSXFuturesSymbolModel? config;
    try {
      config = await MSXFuturesMarketDataRepository.instance.resolve(market, requestedSymbol);
    } catch (error) {
      logger.w('Futures information config unavailable: error=${error.runtimeType}');
      return;
    }
    if (!mounted || requestedSymbol != _symbol || requestedApi != _futuresTypeApi) return;
    if (config != null) {
      final baseConfig = MSXCurrencyConfigRepository()
          .getCurrencyConfig(currency: config.baseCoin ?? '');
      final quoteConfig = MSXCurrencyConfigRepository()
          .getCurrencyConfig(currency: config.quoteCoin ?? '');
      if (config.underlyingType == 'U_BASED') {
        positionUnit =
            baseConfig?.displayName ?? config.baseCoin.toUpperCase();
      } else {
        positionUnit =
            quoteConfig?.displayName ?? config.quoteCoin.toUpperCase();
      }
    }
    coinName = config?.spotCoin.toUpperCase();
    _coinIntroductionController.updateCurrency(
        currency: coinName ?? 'BTC',);
  }

  void _changeBackgroundColor(int position) {
    selectPositin = position;
    setState(() {
      switch (position) {
        case 1:
          oneTextColor = context.cvColors().textFirst;
          oneBtnBgColor = context.cvColors().layerCard;
          twoTextColor = context.cvColors().textThird;
          twoBtnBgColor = Colors.transparent;
          threeTextColor = context.cvColors().textThird;
          threeBtnBgColor = Colors.transparent;
          break;
        case 2:
          oneTextColor = context.cvColors().textThird;
          oneBtnBgColor = Colors.transparent;
          twoTextColor = context.cvColors().textFirst;
          twoBtnBgColor = context.cvColors().layerCard;
          threeTextColor = context.cvColors().textThird;
          threeBtnBgColor = Colors.transparent;
          break;
        case 3:
          oneTextColor = context.cvColors().textThird;
          oneBtnBgColor = Colors.transparent;
          twoTextColor = context.cvColors().textThird;
          twoBtnBgColor = Colors.transparent;
          threeTextColor = context.cvColors().textFirst;
          threeBtnBgColor = context.cvColors().layerCard;
          break;
        default:
          oneTextColor = context.cvColors().textFirst;
          oneBtnBgColor = context.cvColors().layerCard;
          twoTextColor = context.cvColors().textThird;
          twoBtnBgColor = Colors.transparent;
          threeTextColor = context.cvColors().textThird;
          threeBtnBgColor = Colors.transparent;
      }
    });
  }

  Widget tabContainer(
      int position, String content, Color textColor, Color bgColor) {
    return GestureDetector(
      onTap: () {
        _changeBackgroundColor(position);
      },
      child: Align(
        child: Container(
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(4.0)),
            color: bgColor,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            content,
            maxLines: 1,
            style: textColor.s12W500,
          ),
        ),
      ),
    );
  }

  void showTipsContent(BuildContext context, String unit) {
    showModalBottomSheet(
        context: context,
        isDismissible: true,
        useSafeArea: true,
        enableDrag: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
        backgroundColor: context.cvColors().bgFirst,
        builder: (BuildContext context) {
          return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Padding(
                //   padding: const EdgeInsets.only(
                //       left: 16, right: 12, top: 12, bottom: 20),
                //   child: Row(
                //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                //     children: [
                //       Padding(
                //         padding: const EdgeInsets.only(top: 3),
                //         child: Text(
                //           context.l10n().info,
                //           style: context.h2().copyWith(
                //               color:
                //                   context.cvColors().textFirst),
                //         ),
                //       ),
                //       IconButton(
                //         padding: const EdgeInsets.all(4),
                //         constraints:
                //             const BoxConstraints(maxWidth: 28, maxHeight: 28),
                //         onPressed: () {
                //           Navigator.pop(context, 'closed');
                //         },
                //         icon: Image(
                //           image: AssetImage(
                //               context.asset(MsximageAsset.assetPngMsxIconsClosePopup)),
                //           width: 16,
                //           height: 16,
                //         ),
                //       ),
                //     ],
                //   ),
                // ),
                Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16, bottom: 20),
                  child: MSXCommonDialogHeaderWidget(
                    titleOnLeft: true,
                    title: context.l10n().info,
                  ),
                ),
                Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16),
                    child: Text(
                      context
                          .l10n()
                          .flutter_futures_have_position_value
                          .format([unit]),
                      style: context.cvColors().textFirst.s14W400,
                    )),
                Padding(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, top: 5, bottom: 20),
                    child: Text(
                      context.l10n().flutter_futures_have_position_value_tip,
                      style: context.cvColors().textSecond.s12W400,
                    )),
                Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16),
                    child: Text(
                      context.l10n().flutter_futures_max_bracket,
                      style: context.cvColors().textFirst.s14W400,
                    )),
                Padding(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, top: 5, bottom: 20),
                    child: Text(
                      context.l10n().flutter_futures_max_bracket_tip,
                      style: context.cvColors().textSecond.s12W400,
                    )),
                Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16),
                    child: Text(
                      context.l10n().flutter_futures_main_margin_rate,
                      style: context.cvColors().textFirst.s14W400,
                    )),
                Padding(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, top: 5, bottom: 10),
                    child: Text(
                      context.l10n().flutter_futures_maint_margin_rate_tip,
                      style: context.cvColors().textSecond.s12W400,
                    )),
                Padding(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, top: 10, bottom: 20),
                    child: MSXSquareJCButton(
                      context.l10n().confirm,
                      textColor: context.cvColors().textInverseMain,
                      backgroundColor: context.cvColors().textFirst,
                      onPressed: () {
                        Navigator.pop(context, 'closed');
                      },
                    ))
              ]);
        });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(
          height: 8,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                    ),
                    tabContainer(1, context.l10n().k_line_coin_info_title,
                        oneTextColor, oneBtnBgColor),
                    const SizedBox(
                      width: 4,
                    ),
                    tabContainer(2, context.l10n().futures_trading_rules,
                        twoTextColor, twoBtnBgColor),
                    const SizedBox(
                      width: 4,
                    ),
                    tabContainer(3, context.l10n().futures_risk_limits,
                        threeTextColor, threeBtnBgColor),
                    const SizedBox(
                      width: 16,
                    ),
                  ],
                ),
              ),
            ),
            if (selectPositin == 3)
              InkWell(
                onTap: (){
                  showTipsContent(context, positionUnit ?? "USDT");
                },
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxIconsWalletIconMarginQuestion,
                          noDark: true),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcATop),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(
          height: 8,
        ),
        if (selectPositin == 1 && coinName != "")
          Expanded(
              child: MSXCoinIntroductionPage(
            coin: coinName ?? "BTC",
            controller: _coinIntroductionController,
          )),
        if (selectPositin == 2)
          Expanded(
            child: MSXFuturesInformationTabPageTradingRules(
              showSelect: false,
              symbol: _symbol,
              futuresTypeApi: _futuresTypeApi,
              controller: widget.controller,
            ),
          ),
        if (selectPositin == 3)
          MSXFuturesInformationTabPageRiskLimits(
            showSelect: false,
            symbol: _symbol,
            futuresTypeApi: _futuresTypeApi,
            controller: widget.controller,
          ),
      ],
    );
  }
}
