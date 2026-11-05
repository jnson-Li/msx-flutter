import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_common_export.dart';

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

  const MSXTransferCurrencySelectPage(
      {Key? key,
      required this.fromAccount,
      required this.toAccount,
      this.symbolName})
      : super(key: key);

  @override
  State<MSXTransferCurrencySelectPage> createState() =>
      MSX_TransferCurrencySelectPageState();
}

class MSX_TransferCurrencySelectPageState
    extends State<MSXTransferCurrencySelectPage> {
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
    listConfig = MSXCurrencyConfigRepository().getAllCurrencyConfig();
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
        var list = MSXCurrencyConfigRepository().getAllCurrencyConfig();
        if (list != null && list.isNotEmpty) {
          for (var element in list) {
            fromCurrencyList?.add(element.currency);
          }
        }
        break;
      case "LEVER":
        fromCurrencyList?.add(widget.symbolName?.split("_")[0]);
        fromCurrencyList?.add(widget.symbolName?.split("_")[1]);
        break;
      case "FUTURES_U":
        fromCurrencyList =
            await MSXTransferRepository().getFuturesUsdtSupportCoinList();
        break;
      case "FUTURES_C":
        fromCurrencyList =
            await MSXTransferRepository().getFuturesCoinSupportCoinList();
        break;
      case "CE_DEFI":
        fromCurrencyList =
        await MSXTransferRepository().getCeDefiCoinSupportCoinList();
        break;
      case "JU_PAY":
        fromCurrencyList =
        await MSXTransferRepository().getMSXPayCoinSupportCoinList();
        break;
    }
  }

  Future _getToAccountCurrencyList() async {
    switch (widget.toAccount) {
      case "SPOT":
        var list = MSXCurrencyConfigRepository().getAllCurrencyConfig();
        if (list != null && list.isNotEmpty) {
          for (var element in list) {
            toCurrencyList?.add(element.currency);
          }
        }
        break;
      case "LEVER":
        toCurrencyList?.add(widget.symbolName?.split("_")[0]);
        toCurrencyList?.add(widget.symbolName?.split("_")[1]);
        break;
      case "FUTURES_U":
        toCurrencyList =
            await MSXTransferRepository().getFuturesUsdtSupportCoinList();
        break;
      case "FUTURES_C":
        toCurrencyList =
            await MSXTransferRepository().getFuturesCoinSupportCoinList();
        break;
      case "CE_DEFI":
        toCurrencyList =
        await MSXTransferRepository().getCeDefiCoinSupportCoinList();
        break;
      case "JU_PAY":
        toCurrencyList =
        await MSXTransferRepository().getMSXPayCoinSupportCoinList();
        break;
    }
  }

  Future _getFromAmountCurrencyList() async {
    switch (widget.fromAccount) {
      case "SPOT":
        var assetList = await MSXTransferRepository().getSpotAssetDataList();
        for (var bean in allList) {
          var amountItemBean = assetList?.assets?.firstOrNullWhere(
              (element) => element?.currency == bean.currency);
          if (amountItemBean == null) {
            bean.availableAmount = "0";
            bean.convertAmount = '0.00';
          } else {
            bean.availableAmount = amountItemBean.availableAmount;
            bean.convertAmount = await MSXTransferRepository()
                .getCoinConvertAmountRightNow(amountItemBean.currency ?? "btc",
                    amountItemBean.availableAmount ?? '0.00');
          }
        }
        sortList();
        break;
      case "LEVER":
        MSXTransferRepository().getMarginAssetDataList().then((value) async {
          var amountItemBean = value?.assets?.firstWhereOrNull(
              (element) => element?.symbol == widget.symbolName);
          for (var bean in allList) {
            if (bean.currency == amountItemBean?.base?.currency) {
              bean.availableAmount = amountItemBean == null
                  ? "0"
                  : amountItemBean.base?.availableAmount;
              bean.convertAmount = await MSXTransferRepository()
                  .getCoinConvertAmountRightNow(
                      amountItemBean?.base?.currency ?? "btc",
                      amountItemBean?.base?.availableAmount ?? '0.00');
            } else if (bean.currency == amountItemBean?.quote?.currency) {
              bean.availableAmount = amountItemBean == null
                  ? "0"
                  : amountItemBean.quote?.availableAmount;
              bean.convertAmount = await MSXTransferRepository()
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
        MSXTransferRepository().getUSDTFuturesAssetDataList().then((value) async {
          for (var bean in allList) {
            var amountItemBean = value?.firstWhereOrNull((element) =>
                element?.coin?.toLowerCase() == bean.currency?.toLowerCase());
            bean.availableAmount =
                amountItemBean == null ? "0" : amountItemBean.amount;
            bean.convertAmount = await MSXTransferRepository()
                .getCoinConvertAmountRightNow(amountItemBean?.coin ?? "btc",
                    amountItemBean?.amount ?? '0.00');
          }
          sortList();
        }).onError((error, stackTrace) {
          sortList();
        });
        break;
      case "FUTURES_C":
        MSXTransferRepository().getCoinFuturesAssetDataList().then((value) async {
          if (value != null && value.isEmpty != true) {
            for (var bean in allList) {
              var amountItemBean = value.firstWhereOrNull((element) =>
                  element?.coin?.toLowerCase() == bean.currency?.toLowerCase());
              bean.availableAmount =
                  amountItemBean == null ? "0" : amountItemBean.amount;
              bean.convertAmount = await MSXTransferRepository()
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
        MSXTransferRepository().getCoinFuturesAssetDataList().then((value) async {
          if (value != null && value.isEmpty != true) {
            for (var bean in allList) {
              var amountItemBean = value.firstWhereOrNull((element) =>
              element?.coin?.toLowerCase() == bean.currency?.toLowerCase());
              bean.availableAmount =
              amountItemBean == null ? "0" : amountItemBean.amount;
              bean.convertAmount = await MSXTransferRepository()
                  .getCoinConvertAmountRightNow(amountItemBean?.coin ?? "btc",
                  amountItemBean?.amount ?? '0.00');
            }
          }
          sortList();
        }).onError((error, stackTrace) {
          sortList();
        });
        break;
      case "JU_PAY":
        MSXPayRepository().requestAccountBalance().then((value) async{
          if (value != null && value.isBlank != true) {
            for (var bean in allList) {
              var amountItemBean = value.assets?.firstWhereOrNull((element) =>
              element.currency?.toLowerCase() == bean.currency?.toLowerCase());
              bean.availableAmount =
              amountItemBean == null ? "0" : amountItemBean.totalAmount;
              bean.convertAmount = await MSXTransferRepository()
                  .getCoinConvertAmountRightNow(amountItemBean?.currency ?? "btc",
                  amountItemBean?.totalAmount ?? '0.00');
            }
          }
          sortList();
        }).onError((error, stackTrace) {
          sortList();
        });
    }
  }

  void sortList() {
    allList.sort((a, b) => (b.coinCoverAmountDouble(b.convertAmount))
        .compareTo((a.coinCoverAmountDouble(a.convertAmount))));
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
