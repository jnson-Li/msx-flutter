import 'package:dartx/dartx.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_order_list_modal.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_appbar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_hold_product.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_coin_page.dart';

typedef SearchItemCallBack = void Function(MSXSearchItemUiData duration);

/// 搜索币种列表
class MSXWalletFinancialSearchPage extends StatefulWidget {
  const MSXWalletFinancialSearchPage({
    super.key,
    this.index = 0,
  });

  final int index;

  @override
  State<MSXWalletFinancialSearchPage> createState() => MSXSearchPageState();
}

class MSXSearchPageState extends State<MSXWalletFinancialSearchPage>
    with TickerProviderStateMixin, LifecycleAware, LifecycleMixin {
  //
  late TabController _tabController;
  //
  final controller = TextEditingController();
  //
  List<MSXCurrencyConfig?>? _coinConfig;
  //
  late String convertDataUnit = "";
  //
  final spotApiRepository = MSXSpotApiRepository();
  //
  final financeRepository = MSXFinanceRepository();
  //
  final _walletRepository = MSXWalletRepository();
  //
  List<MSXFinanceProductItem> positionProduct = [];
  //
  List<MSXFinanceProductItem> allPositionProduct = [];
  //
  List<MSXFinanceCoinItem> positionCurrency = [];
  //
  List<MSXFinanceCoinItem> allPositionCurrency = [];

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.active:
        break;
      default:
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    //获取现货币种列表
    MSXWalletRepository().getSpotCoinList(null).then((value) {
      setState(() {
        _coinConfig = value ?? [];
      });
    }).onError(
      (error, stackTrace) {},
    );
    initUnit();
    initData();
  }

  void initUnit() async {
    convertDataUnit =MSXConvertRepository().getLegalTenderUnit();
    setState(() {});
  }

  void initData() {
    EasyLoading.show();
    financeRepository.getPositionCurrency().then((value) {
      allPositionCurrency = value.map((e) => MSXFinanceCoinItem.fromResp(e)).toList();
      _searchTextChanged(controller.text);
      MSXFinanceCoinItem.getAmountCover(convertDataUnit, positionCurrency, spotApiRepository).then((value) {
        _computeCurrencyListApy();
        setState(() {});
      });
      EasyLoading.dismiss();
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
      logger.e(error);
    });

    financeRepository.getPositionProduct().then((value) {
      allPositionProduct = value.map((e) => MSXFinanceProductItem.fromResp(e)).toList();
      _searchTextChanged(controller.text);
      MSXFinanceProductItem.getAmountCover(convertDataUnit, positionProduct, spotApiRepository).then((value) {
        _computeProductListApy();
        setState(() {});
      });
    }).onError((error, stackTrace) {
      logger.e(error);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          FocusScope.of(context).requestFocus(FocusNode());
        },
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: null,
            title: MSXSearchAppbar(
              needCancel: true,
              controller: controller,
              onCancelTap: () {
                context.popHybrid();
              },
              onChanged: (text) {
                _searchTextChanged(text);
              },
              hintText: context.l10n().search_coin,
            ),
          ),
          body: DefaultTabController(
              length: 2,
              child: Column(
                  children: [
                    Align(
                  alignment: Alignment.centerLeft,
                  child: TabBar(
                      dividerHeight: 0,
                      tabAlignment: TabAlignment.start,
                      controller: _tabController,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      indicatorWeight: 2,
                      labelStyle: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium2),
                      unselectedLabelStyle: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium2),
                      isScrollable: true,
                      tabs: [
                        Tab(
                            text: context.l10n().recharge_fast_coin_name,
                            height: 40
                        ),
                        Tab(
                            text: context.l10n().flutter_wallet_hold_product,
                            height: 40
                        ),
                      ],
                      labelPadding: const EdgeInsets.fromLTRB(8, 0, 8, 0)),
                ),
                    Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        MSXWalletFinancialCoinPage(
                          list: positionCurrency,
                          coinConfig: _coinConfig,
                          isShowAsset: true,
                          convertDataUnit: convertDataUnit,
                        ),
                        MSXWalletFinancialHoldProductPage(
                            list: positionProduct,
                            coinConfig: _coinConfig,
                            isShowAsset: true,
                            convertDataUnit: convertDataUnit,
                        )
                      ],
                    )
                )
                  ]
              )
          ),
        )
    );
  }

  void _searchTextChanged(String text) async {
    if (text.isNotBlank) {
      positionCurrency = allPositionCurrency.filter((element) => element.currency?.toLowerCase().contains(text.toLowerCase()) == true).toList();
      positionProduct = [];
      for (var element in allPositionProduct) {
        var matched = false;
        element.products?.forEach((e) {
          if (element.productType?.isHash == true) {
            if (e.interestCurrency.toLowerCase().contains(text.toLowerCase()) == true) {
              matched = true;
              return;
            }
          } else {
            if (e.currency.toLowerCase().contains(text.toLowerCase()) == true) {
              matched = true;
              return;
            }
          }
        });
        if (matched) {
          positionProduct.add(
              MSXFinanceProductItem(
                  amount: element.amount,
                  category: element.category,
                  products: element.products?.filter((model) {
                    if (element.productType?.isHash == true) {
                      return model.interestCurrency.toLowerCase().contains(text.toLowerCase()) == true;
                    }
                    return model.currency.toLowerCase().contains(text.toLowerCase()) == true;
                  }).toList(),
                  productType: element.productType
              )
          );
        }
      }
      setState(() {});
    } else {
      setState(() {
        positionCurrency = allPositionCurrency;
        positionProduct = allPositionProduct;
      });
    }
  }

  /// 计算持有产品的利息
  void _computeProductListApy() async {
    positionProduct.forEach((element) async {
      element.products?.forEach((child) async {
        if (element.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
          final currencyPrice = _walletRepository.calculatePricingCurrency(child.currency, "1");
          final interestCurrencyPrice = _walletRepository.calculatePricingCurrency(child.interestCurrency, "1");
          child.referenceAnnualIncome = "${MSXApy.apyListToStringLaunchPool((interestCurrencyPrice ?? "0").reverseFormat() ?? 0, (currencyPrice ?? "0").reverseFormat() ?? 0, child.subscribed, child.poolReward, child.duration).toDecimalString(scale: 2)}%";
        }
      });
    });
    setState(() {});
  }

  /// 计算持有产品的利息
  void _computeCurrencyListApy() async {
    positionCurrency.forEach((element) async {
      element.products?.forEach((child) async {
        if (child.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
          final currencyPrice = _walletRepository.calculatePricingCurrency(element.currency ?? "usdt", "1");
          final interestCurrencyPrice = _walletRepository.calculatePricingCurrency(child.interestCurrency ?? "usdt", "1");
          child.referenceAnnualIncome = "${(MSXApy.apyListToStringLaunchPool((interestCurrencyPrice ?? "0").reverseFormat() ?? 0, (currencyPrice ?? "0").reverseFormat() ?? 0, child.subscribed ?? 0, child.poolReward ?? 0, child.duration ?? 0)).toDecimalString(scale: 2)}%";
          setState(() {});
        }
      });
    });
  }
}
