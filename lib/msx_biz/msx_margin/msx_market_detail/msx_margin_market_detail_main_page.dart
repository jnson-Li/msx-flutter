import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_margin/msx_api/msx_margin_market_repository.dart';
import 'package:msx/generated/jc_assets.dart';

/// 杠杆币种详情页面
class MSXMarginMarketDetailMainPage extends ConsumerStatefulWidget {
  const MSXMarginMarketDetailMainPage({super.key, required this.symbolName});

  /// 杠杆市场名称
  final String symbolName;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_MarginMarketDetailMainPageState();
}

class MSX_MarginMarketDetailMainPageState
    extends ConsumerState<MSXMarginMarketDetailMainPage> {
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  /// 币种配置，获取币种Logo和币种精度
  late List<MSXCurrencyConfig>? spotConfigList;

  String fiatConvert = '';

  /// 总资产折合金额
  String totalAssetsAmount = '0';
  String totalAssetsConvertAmount = '0';
  late int btcMaxPrecision = 18;

  /// 币种信息
  late String sellCurrency = "";
  late String sellCurrencyLogo = "";
  late int sellMaxPrecision = 18;
  late String sellAvailableAmount = '0';
  late String sellFreezeAmount = '0';
  late String sellBorrowedAmount = '0';
  late String sellInterestAmount = '0';
  late int sellCanTransfer = 0;

  late String buyCurrency = "";
  late String buyCurrencyLogo = "";
  late int buyMaxPrecision = 18;
  late String buyAvailableAmount = '0';
  late String buyFreezeAmount = '0';
  late String buyBorrowedAmount = '0';
  late String buyInterestAmount = '0';
  late int buyCanTransfer = 0;

  @override
  void initState() {
    super.initState();
    spotConfigList = MSXCurrencyConfigRepository().getAllCurrencyConfig();
    widget.symbolName.replaceAll("/", "_");
    if (widget.symbolName.contains("_")) {
      sellCurrency = widget.symbolName.split("_")[0];
      buyCurrency = widget.symbolName.split("_")[1];
    }
    _currencyData();
    _refreshMarginBalances();
  }

  void _currencyData() {
    /// 总资产估值用btc币种精度
    var btcBean = spotConfigList?.firstWhereOrNull(
        (element) => element.currency?.toLowerCase() == "btc");
    setState(() {
      if (btcBean == null) {
        btcMaxPrecision = 18;
      } else {
        btcMaxPrecision = btcBean.maxPrecision ?? 18;
      }
    });

    /// 设置卖方币信息
    var sellBean = spotConfigList?.firstWhereOrNull((element) =>
        element.currency?.toLowerCase() == sellCurrency.toLowerCase());
    setState(() {
      if (sellBean == null) {
        sellCurrencyLogo = MsximageAsset.assetSvgMsxIconsCoinDefault;
        sellMaxPrecision = 18;
      } else {
        sellCurrencyLogo = sellBean.logo ?? MsximageAsset.assetSvgMsxIconsCoinDefault;
        sellMaxPrecision = sellBean.maxPrecision ?? 18;
        sellCanTransfer = sellBean.transferEnabled ?? 0;
      }
    });

    ///设置买方币信息
    var buyBean = spotConfigList?.firstWhereOrNull((element) =>
        element.currency?.toLowerCase() == buyCurrency.toLowerCase());
    setState(() {
      if (buyBean == null) {
        buyCurrencyLogo = MsximageAsset.assetSvgMsxIconsCoinDefault;
        buyMaxPrecision = 18;
      } else {
        buyCurrencyLogo = buyBean.logo ?? MsximageAsset.assetSvgMsxIconsCoinDefault;
        buyMaxPrecision = buyBean.maxPrecision ?? 18;
        buyCanTransfer = buyBean.transferEnabled ?? 0;
      }
    });
  }

  /// 更新数据
  void _refreshMarginBalances() async {
    MSXMarginMarketRepository()
        .getMarginAmount(widget.symbolName.replaceAll("/", "_"))
        .then((value) {
      if (value != null) {
        setState(() {
          totalAssetsAmount = (value.btcNetAmount ?? "0").toDecimalString(
                  minDigits: btcMaxPrecision, scale: btcMaxPrecision) ??
              "0";
          sellAvailableAmount = (value.base?.availableAmount ?? "0")
                  .toDecimalString(
                      minDigits: sellMaxPrecision, scale: sellMaxPrecision) ??
              "0";
          sellFreezeAmount = (value.base?.frozenAmount ?? "0").toDecimalString(
                  minDigits: sellMaxPrecision, scale: sellMaxPrecision) ??
              "0";
          sellBorrowedAmount = (value.base?.loanAmount ?? "0").toDecimalString(
                  minDigits: sellMaxPrecision, scale: sellMaxPrecision) ??
              "0";
          sellInterestAmount = (value.base?.interestAmount ?? "0")
                  .toDecimalString(
                      minDigits: sellMaxPrecision, scale: sellMaxPrecision) ??
              "0";
          buyAvailableAmount = (value.quote?.availableAmount ?? "0")
                  .toDecimalString(
                      minDigits: buyMaxPrecision, scale: buyMaxPrecision) ??
              "0";
          buyFreezeAmount = (value.quote?.frozenAmount ?? "0").toDecimalString(
                  minDigits: buyMaxPrecision, scale: buyMaxPrecision) ??
              "0";
          buyBorrowedAmount = (value.quote?.loanAmount ?? "0").toDecimalString(
                  minDigits: buyMaxPrecision, scale: buyMaxPrecision) ??
              "0";
          buyInterestAmount = (value.quote?.interestAmount ?? "0")
                  .toDecimalString(
                      minDigits: buyMaxPrecision, scale: buyMaxPrecision) ??
              "0";
        });
        String convertLoanAmount = "0.00";

        convertLoanAmount = MSXWalletRepository()
            .calculatePricingCurrency("btc", value.btcNetAmount ?? '0') ?? "0.00";
        setState(() {
          totalAssetsConvertAmount = convertLoanAmount;
        });
      }
    });
  }

  /// 划转判断
  void _goTransfer() {
    if (sellCanTransfer == 1) {
      pushToTransfer(
          from: MSXTransferAccountTag.Spot.value,
          to: MSXTransferAccountTag.Margin.value,
          currency: sellCurrency,
          symbol: widget.symbolName);
    } else if (buyCanTransfer == 1) {
      pushToTransfer(
          from: MSXTransferAccountTag.Spot.value,
          to: MSXTransferAccountTag.Margin.value,
          currency: buyCurrency,
          symbol: widget.symbolName);
    } else {
      XCMToast.warning(context.l10n().wallet_pause_transfer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != fiatConvert) {
      fiatConvert = fiatNext;
    }
    return Scaffold(
      appBar: MSXJCAppBar(
        titleWidget: Container(
          alignment: Alignment.center,
          constraints: BoxConstraints(
              maxWidth: kJCScreenUtil.screenWidth - (20 * 2 + 16 * 4)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: MSXJCNetWorkImage(
                  sellCurrencyLogo,
                  isCircle: true,
                  fit: BoxFit.fill,
                  placeholderWidget:
                  SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                ),
              ),
              const SizedBox(
                width: 4,
              ),
              appBarTitle(
                  context: context,
                  title: widget.symbolName.replaceAll("_", "/").toUpperCase())
            ],
          ),
        ),
      ),
      body: _getBody(),
    );
  }

  Widget _getBody() {
    return Stack(
      children: [
        SmartRefresher(
          controller: _refreshController,
          enablePullUp: false,
          enablePullDown: true,
          onRefresh: () async {
            _refreshMarginBalances();
            await Future.delayed(const Duration(seconds: 1));
            _refreshController.refreshCompleted();
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n().wallets_margin_symbol_net_valuation,
                          style: context.h8()),
                      const SizedBox(height: 7),
                      Text(
                        totalAssetsAmount,
                        style: context.h9().copyWith(
                            color: context.cvColors().textFirst),
                      ),
                      const SizedBox(height: 7),
                      Text(
                          "≈${getFiatSymbol(fiatConvert)}$totalAssetsConvertAmount",
                          style: context.h3().copyWith(
                              color:
                                  context.cvColors().textDisable)),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
                _getCurrency(
                    sellCurrency,
                    sellCurrencyLogo,
                    sellAvailableAmount,
                    sellFreezeAmount,
                    sellBorrowedAmount,
                    sellInterestAmount),
                _getCurrency(buyCurrency, buyCurrencyLogo, buyAvailableAmount,
                    buyFreezeAmount, buyBorrowedAmount, buyInterestAmount),
              ],
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 20,
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: MSXRoundedButton(
                    context.l10n().home_trade,
                    onPressed: () {
                      pushToMarginTrade(symbol: widget.symbolName);
                    },
                    backgroundColor: context.cvColors().bgButtonGray,
                    textColor: context.cvColors().textFirst,
                    fontSize: 14,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.only(left: 7, right: 7),
                  height: 32,
                  child: MSXRoundedButton(
                    context.l10n().loan,
                    onPressed: () {
                      context.push(MSXRouterManifest.marginBorrowRepayMain(widget.symbolName,"0"));
                    },
                    backgroundColor: context.cvColors().bgButtonGray,
                    textColor: context.cvColors().textFirst,
                    fontSize: 14,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.only(right: 7),
                  height: 32,
                  child: MSXRoundedButton(
                    context.l10n().repayment,
                    onPressed: () {
                      context.push(MSXRouterManifest.marginBorrowRepayMain(widget.symbolName,"1"));
                    },
                    backgroundColor: context.cvColors().bgButtonGray,
                    textColor: context.cvColors().textFirst,
                    fontSize: 14,
                  ),
                ),
              ),
              // Expanded(
              //   child: SizedBox(
              //     height: 32,
              //     child: MSXRoundedButton(
              //       context.l10n().wallet_transfer_f,
              //       onPressed: () {
              //         _goTransfer();
              //       },
              //       backgroundColor: context.cvColors().main,
              //       textColor: context.cvColors().textIconStaticButtonText,
              //       fontSize: 14,
              //     ),
              //   ),
              // ),
            ],
          ),
        )
      ],
    );
  }

  /// 币种信息
  Widget _getCurrency(String currency, String logo, String available,
      String freeze, String borrowed, String interest) {
    return Column(
      children: [
        Container(
          height: 1,
          color: context
              .cvColors()
              .inputBackground, // Replace with your desired color
        ),
        const SizedBox(height: 15),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: MSXJCNetWorkImage(
                  logo,
                  isCircle: true,
                  fit: BoxFit.fill,
                  placeholderWidget:
                  SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                ),
              ),
              const SizedBox(
                width: 6,
              ),
              Text(currency.toUpperCase(), style: context.h7()),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Container(
          height: 1,
          color: context
              .cvColors()
              .inputBackground, // Replace with your desired color
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n().available, style: context.h8()),
                      const SizedBox(height: 5),
                      Text(available, style: context.h2()),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 1,
                      height: 75,
                      color: context
                          .cvColors()
                          .inputBackground, // Replace with your desired color
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.l10n().freeze, style: context.h8()),
                            const SizedBox(height: 5),
                            Text(freeze, style: context.h2()),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
        Container(
          height: 1,
          color: context
              .cvColors()
              .inputBackground, // Replace with your desired color
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n().borrowed, style: context.h8()),
                      const SizedBox(height: 5),
                      Text(borrowed, style: context.h2()),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 1,
                      height: 75,
                      color: context
                          .cvColors()
                          .inputBackground, // Replace with your desired color
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.l10n().finance_interest,
                                style: context.h8()),
                            const SizedBox(height: 5),
                            Text(interest, style: context.h2()),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
      ],
    );
  }
}
