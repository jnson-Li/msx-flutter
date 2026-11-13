import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_exact_money.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_amount_model.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_appbar_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXTransferCurrencySelectPage extends StatefulWidget {
  final String fromAccount;
  final String toAccount;
  final String? symbolName;
  final MSXTransferRepository? transferRepository;
  final MSXCurrencyConfigRepository? currencyRepository;

  const MSXTransferCurrencySelectPage(
      {Key? key,
      required this.fromAccount,
      required this.toAccount,
      this.symbolName,
      this.transferRepository,
      this.currencyRepository})
      : super(key: key);

  @override
  State<MSXTransferCurrencySelectPage> createState() =>
      MSX_TransferCurrencySelectPageState();
}

class MSX_TransferCurrencySelectPageState
    extends State<MSXTransferCurrencySelectPage> {
  MSXTransferRepository get _transferRepository =>
      widget.transferRepository ?? MSXTransferRepository();
  MSXCurrencyConfigRepository get _currencyRepository =>
      widget.currencyRepository ?? MSXCurrencyConfigRepository();

  /// 账户币种列表
  late List<String?>? fromCurrencyList = [];
  late List<String?>? toCurrencyList = [];
  late List<String?>? intersectionCurrencyList = [];

  late List<MSXTransferSelectCurrencyModel> allList = [];
  late List<MSXTransferSelectCurrencyModel> coinList = [];
  late List<MSXTransferSelectCurrencyModel> rawCoinList = [];
  late String convertUnit = "";

  late List<MSXCurrencyConfig>? listConfig = [];
  final searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    listConfig = _currencyRepository.getAllCurrencyConfig();
    _getAccountCurrencyList();
  }

  void _getAccountCurrencyList() async {
    await _getFromAccountCurrencyList();
    await _getToAccountCurrencyList();
    if (fromCurrencyList != null) {
      if (toCurrencyList != null) {
        intersectionCurrencyList = fromCurrencyList!
            .where((element) => toCurrencyList!.contains(element))
            .toSet()
            .toList();
      } else {
        intersectionCurrencyList = fromCurrencyList;
      }
    }
    convertUnit = MSXConvertRepository().getLegalTenderUnit();
    intersectionCurrencyList?.forEach((element) {
      MSXCurrencyConfig? coinConfigBean = listConfig?.firstWhereOrNull(
          (config) => config.currency?.toLowerCase() == element?.toLowerCase());
      allList.add(MSXTransferSelectCurrencyModel(
          currency: element,
          currencyLogo: coinConfigBean?.logo,
          currencyFullName: coinConfigBean?.fullName,
          availableAmount: "0",
          convertAmount: "0.00",
          maxPrecision: coinConfigBean?.maxPrecision));
    });
    _getFromAmountCurrencyList();
  }

  Future _getFromAccountCurrencyList() async {
    switch (widget.fromAccount) {
      case "SPOT":
        fromCurrencyList =
            await _transferRepository.getSpotTransferCurrencyList();
        break;
      case "LEVER":
        fromCurrencyList?.add(widget.symbolName?.split("_")[0]);
        fromCurrencyList?.add(widget.symbolName?.split("_")[1]);
        break;
      case "FUTURES_U":
        fromCurrencyList =
            await _transferRepository.getFuturesUsdtSupportCoinList();
        break;
      case "FUTURES_C":
        fromCurrencyList =
            await _transferRepository.getFuturesCoinSupportCoinList();
        break;
      case "CE_DEFI":
        fromCurrencyList =
        await _transferRepository.getCeDefiCoinSupportCoinList();
        break;
    }
  }

  Future _getToAccountCurrencyList() async {
    switch (widget.toAccount) {
      case "SPOT":
        toCurrencyList =
            await _transferRepository.getSpotTransferCurrencyList();
        break;
      case "LEVER":
        toCurrencyList?.add(widget.symbolName?.split("_")[0]);
        toCurrencyList?.add(widget.symbolName?.split("_")[1]);
        break;
      case "FUTURES_U":
        toCurrencyList =
            await _transferRepository.getFuturesUsdtSupportCoinList();
        break;
      case "FUTURES_C":
        toCurrencyList =
            await _transferRepository.getFuturesCoinSupportCoinList();
        break;
      case "CE_DEFI":
        toCurrencyList =
        await _transferRepository.getCeDefiCoinSupportCoinList();
        break;
    }
  }

  Future _getFromAmountCurrencyList() async {
    switch (widget.fromAccount) {
      case "SPOT":
        var assetList = await _transferRepository.getSpotAssetDataList();
        for (var bean in allList) {
          var amountItemBean = assetList?.assets?.firstOrNullWhere(
              (element) => element?.currency == bean.currency);
          if (amountItemBean == null) {
            bean.availableAmount = "0";
            bean.convertAmount = '0.00';
          } else {
            bean.availableAmount = amountItemBean.availableAmount;
            bean.convertAmount = _transferRepository
                .getCoinConvertAmountRightNow(amountItemBean.currency ?? "btc",
                    amountItemBean.availableAmount ?? '0.00');
          }
        }
        sortList();
        break;
      case "LEVER":
        _transferRepository.getMarginAssetDataList().then((value) async {
          var amountItemBean = value?.assets?.firstWhereOrNull(
              (element) => element?.symbol == widget.symbolName);
          for (var bean in allList) {
            if (bean.currency == amountItemBean?.base?.currency) {
              bean.availableAmount = amountItemBean == null
                  ? "0"
                  : amountItemBean.base?.availableAmount;
              bean.convertAmount = _transferRepository
                  .getCoinConvertAmountRightNow(
                      amountItemBean?.base?.currency ?? "btc",
                      amountItemBean?.base?.availableAmount ?? '0.00');
            } else if (bean.currency == amountItemBean?.quote?.currency) {
              bean.availableAmount = amountItemBean == null
                  ? "0"
                  : amountItemBean.quote?.availableAmount;
              bean.convertAmount = _transferRepository
                  .getCoinConvertAmountRightNow(
                      amountItemBean?.quote?.currency ?? "btc",
                      amountItemBean?.quote?.availableAmount ?? '0.00');
            }
          }
          sortList();
        }).onError((error, stackTrace) {
          sortList();
        });
        break;
      case "FUTURES_U":
        _transferRepository.getUSDTFuturesAssetDataList().then((value) async {
          for (var bean in allList) {
            var amountItemBean = value?.firstWhereOrNull((element) =>
                element?.coin?.toLowerCase() == bean.currency?.toLowerCase());
            bean.availableAmount =
                amountItemBean == null ? "0" : amountItemBean.amount;
            bean.convertAmount = _transferRepository
                .getCoinConvertAmountRightNow(amountItemBean?.coin ?? "btc",
                    amountItemBean?.amount ?? '0.00');
          }
          sortList();
        }).onError((error, stackTrace) {
          sortList();
        });
        break;
      case "FUTURES_C":
        _transferRepository.getCoinFuturesAssetDataList().then((value) async {
          if (value != null && value.isEmpty != true) {
            for (var bean in allList) {
              var amountItemBean = value.firstWhereOrNull((element) =>
                  element?.coin?.toLowerCase() == bean.currency?.toLowerCase());
              bean.availableAmount =
                  amountItemBean == null ? "0" : amountItemBean.amount;
              bean.convertAmount = _transferRepository
                  .getCoinConvertAmountRightNow(amountItemBean?.coin ?? "btc",
                      amountItemBean?.amount ?? '0.00');
            }
          }
          sortList();
        }).onError((error, stackTrace) {
          sortList();
        });
        break;
        ///todo
      case "CE_DEFI":
        _transferRepository.getCoinFuturesAssetDataList().then((value) async {
          if (value != null && value.isEmpty != true) {
            for (var bean in allList) {
              var amountItemBean = value.firstWhereOrNull((element) =>
              element?.coin?.toLowerCase() == bean.currency?.toLowerCase());
              bean.availableAmount =
              amountItemBean == null ? "0" : amountItemBean.amount;
              bean.convertAmount = _transferRepository
                  .getCoinConvertAmountRightNow(amountItemBean?.coin ?? "btc",
                  amountItemBean?.amount ?? '0.00');
            }
          }
          sortList();
        }).onError((error, stackTrace) {
          sortList();
        });
        break;
    }
  }

  void sortList() {
    Decimal convertedAmount(MSXTransferSelectCurrencyModel coin) =>
        msxMoneyDecimal(coin.convertAmount?.reverseFormatNormalString()) ?? Decimal.zero;
    allList.sort((a, b) => convertedAmount(b).compareTo(convertedAmount(a)));
    setState(() {
      coinList = allList;
      rawCoinList = allList;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: null,
        title: MSXSearchAppbar(
          needCancel: true,
          controller: searchController,
          cancelColor: context.cvColors().textIconBrandMain,
          onCancelTap: () {
            context.popHybrid();
          },
          onChanged: (text) {
            _searchSelectCoin(text);
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.only(left: 16, top: 30, right: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n().coin_list, style: context.h2()),
            const SizedBox(
              height: 30,
            ),
            Expanded(
                child: ListView.builder(
              shrinkWrap: true,
              itemCount: coinList.length,
              itemBuilder: _itemBuilder,
            ))
          ],
        ),
      ),
    );
  }

  void _searchSelectCoin(String searchContent) {
    // 查询数据
    List<MSXTransferSelectCurrencyModel> tempList = rawCoinList.filter(
      (element) {
        return (element.currency ?? '')
            .toLowerCase()
            .contains(searchContent.toLowerCase().toLowerCase());
      },
    ).toList();
    setState(() {
      coinList = tempList;
    });
  }

  //返回上一页
  goBack() {
    context.popHybrid();
  }

  //列表
  Widget? _itemBuilder(BuildContext context, int index) {
    String? itemLogo = "";
    if (null != coinList[index].currencyLogo) {
      itemLogo = coinList[index].currencyLogo;
    }
    String? itemName = "";
    if (null != coinList[index].currency) {
      itemName = coinList[index].currency;
    }
    String? itemAmount = "";
    if (null != coinList[index].availableAmount) {
      itemAmount = coinList[index].availableAmount;
    }
    String? itemDetailName = "";
    if (null != coinList[index].currencyFullName) {
      itemDetailName = coinList[index].currencyFullName;
    }
    String? itemConvertAmount = "";
    if (null != coinList[index].convertAmount) {
      itemConvertAmount =
          "$convertUnit${coinList[index].convertAmount ?? zeroFormatted}";
    }

    Widget item;
    item = MSXCoinListItemWidget(
      logo: itemLogo ?? "",
      name: itemName ?? "",
      amount: itemAmount ?? "0",
      fulllName: itemDetailName ?? "",
      convertAmount: itemConvertAmount,
      maxPrecision: coinList[index].maxPrecision ?? 8,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      child: item,
      onTap: () {
        String coin = itemName ?? 'USDT';
        Navigator.of(context).pop(coin);
      },
    );
  }
}

class MSXCoinListItemWidget extends StatelessWidget {
  const MSXCoinListItemWidget({
    super.key,
    required this.logo,
    required this.name,
    required this.amount,
    required this.fulllName,
    required this.convertAmount,
    required this.maxPrecision,
  });

  final String logo;
  final String name;
  final String amount;
  final String fulllName;
  final String convertAmount;
  final int maxPrecision;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        //币种logo
        SizedBox(
          width: 20,
          height: 20,
          child: MSXJCNetWorkImage(
            logo,
            isCircle: true,
            fit: BoxFit.fill,
            placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
          ),
        ),
        const SizedBox(
          width: 8,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //币种名称
            SizedBox(
              child: Text(name.toUpperCase(), style: context.h3()),
            ),
            const SizedBox(
              height: 5,
            ),
            //币种全称
            SizedBox(
              child: Text(fulllName, style: context.h5()),
            ),
          ],
        ),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            //币种金额
            SizedBox(
              child: Text(
                  amount.toDecimalString(
                          minDigits: maxPrecision, scale: maxPrecision) ??
                      "0.00",
                  style: context.h3()),
            ),
            const SizedBox(
              height: 5,
            ),
            //币种折合价格
            SizedBox(
              child: Text(convertAmount, style: context.h5()),
            ),
            const SizedBox(height: 16),
          ],
        )),
      ],
    );
  }
}
