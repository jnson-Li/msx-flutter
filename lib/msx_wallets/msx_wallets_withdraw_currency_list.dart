import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_user_balance_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_select_withdraw_type.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_tag.dart';
import 'package:msx/msx_widgets/msx_common_hot_currency_widget.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:msx/msx_wallets/msx_index.dart';

class MSXWalletWithdrawCurrencyList extends StatefulWidget {
  final bool pop;

  const MSXWalletWithdrawCurrencyList({super.key, required this.pop});

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletWithdrawCurrencyList();
  }
}

class MSX_WalletWithdrawCurrencyList
    extends State<MSXWalletWithdrawCurrencyList> {
  List<MSXCurrencyConfig> coinList = [];

  List<MSXWalletUserBalanceModel> searchBalanceList = [];

  List<MSXCurrencyConfig> hotCoinList = [];

  List<MSXWalletUserBalanceModel> balanceList = [];

  String convertUnit = '';
  String? seachText;
  late bool ifShowEscort = false;

  var controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _getCoinList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: null,
        centerTitle: true,
        toolbarHeight: 10,
        backgroundColor: context.cvColors().bgFirst,
      ),
      body: PageViewLifecycleWrapper(
          onLifecycleEvent: (event) {
            if (event == LifecycleEvent.visible) {
              // _getCoinList();
              _getBalanceList();
            }
          },
          child: SafeArea(bottom: true, child: _getBody())),
    );
  }

  Widget _getBody() {
    return Column(
      children: [_buildSearchBox(context), Expanded(child: _buildListView())],
    );
  }

  Widget _buildListView() {
    List<Widget> list = [];
    if (seachText == null || seachText == '') {
      list.add(_getTopHeader(context));
    } else {
      list.add(const SizedBox(
        height: 20,
      ));
    }

    list.addAll(_bulidList());

    return ListView(
      children: list,
    );
  }

  Widget _buildOfflineAssets() {
    List<MSXCurrencyConfig> offLineList = coinList.filter((element) {
      return element.isListing == 0;
    }).toList();
    offLineList.sort(((a, b) => (b.weight ?? 0).compareTo((a.weight ?? 0))));

    List<MSXWalletUserBalanceModel> offLineBalanceAsset = [];

    for (var offLine in offLineList) {
      for (var balance in balanceList) {
        if (offLine.id.toString() == balance.coinId &&
            balance.coinAvailableAmount != '0') {
          offLineBalanceAsset.add(balance);
        }
      }
    }

    List<Widget> list = offLineBalanceAsset.map((coin) {
      MSXCurrencyConfig? config = coinList
          .firstOrNullWhere((element) => element.id?.toString() == coin.coinId);
      bool suspend = config?.withdrawStatus == 0;
      return InkWell(
        onTap: () {
          String itemName = config?.currency ?? '';

          if (widget.pop) {
            showJCModalBottomSheet(
                context,
                context.l10n().wallet_withdraw_select_type,
                MSXWalletSelectWithdrawType(
                  currency: itemName,
                  ifShowEscort:
                      ifShowEscort && itemName.toLowerCase() == "usdt",
                  callBack: (index) {
                    context.push(
                        '${MSXWalletsRouters.withdrawMainPath}?type=$index&coin=$itemName');
                  },
                ),
                ifShowEscort && itemName.toLowerCase() == "usdt" ? 350 : 280);
          } else {
            context.popHybrid(config?.currency ?? '');
          }
        },
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: MSXCoinListItemWidget(
            logo: coin.coinLogo ?? '',
            name: coin.coinName ?? '',
            amount: coin.coinAvailableAmount ?? '',
            detailName: coin.coinFullName ?? '',
            convertAmount: '0',
            suspend: suspend,
            offline: true,
          ),
        ),
      );
    }).toList();
    if (list.isEmpty) {
      return const SizedBox();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: InkWell(
            onTap: () {
              showBasicDialog(
                  context: context,
                  title: context.l10n().wallet_offline_asset,
                  content: context.l10n().wallet_offline_assets_desc,
                  positiveText: context.l10n().confirm);
            },
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  context.l10n().wallet_offline,
                  style: context.h3().copyWith(
                        color: context.cvColors().textDisable,
                      ),
                ),
                const SizedBox(
                  width: 4,
                ),
                SvgPicture.asset(
                  context.asset(
                      MsximageAsset.assetSvgMsxWalletsRechargeQusetion),
                  width: 16,
                  height: 16,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(
          height: 20,
        ),
        SizedBox(
          height: 68.0 * list.length,
          child: Column(
            children: list,
          ),
        ),
      ],
    );
  }

  List<Widget> _bulidList() {
    List<Widget> list = [];
    if (seachText == null || seachText == '') {
      for (int i = 0; i < balanceList.length; i++) {
        MSXWalletUserBalanceModel item = balanceList[i];
        if (item.coinAvailableAmount != '0') {
          MSXCurrencyConfig? config = coinList.firstOrNullWhere(
              (element) => element.id?.toString() == item.coinId);

          if (config?.isListing == 1) {
            list.add(_itemBuilder(context, balanceList[i]));
          }
        }
      }
      list.add(_buildOfflineAssets());
    } else {
      for (int i = 0; i < searchBalanceList.length; i++) {
        list.add(_itemBuilder(context, searchBalanceList[i]));
      }
    }

    return list;
  }

  void _getCoinList() {
    MSXSpotUserBalanceRepositor().getIfShowFortyFiveDaysEscort().then((value) {
      ifShowEscort = value;
    });
    coinList = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];
    coinList = coinList
        .filter((element) => element.type?.toLowerCase() != 'nft')
        .toList();
    hotCoinList = coinList.sortedWith(sortByWeight).toList();
    List<MSXCurrencyConfig> tempHot = [];
    if (hotCoinList.length >= 6) {
      for (int i = 0; i < 6; i++) {
        tempHot.add(hotCoinList[i]);
      }
    } else {
      tempHot = hotCoinList;
    }
    hotCoinList = tempHot;
  }

//WalletUserBalanceModel
  void _getBalanceList() async {
    try {
      final list = await MSXSpotUserBalanceRepositor().getSpotBalance();
      var tempBalanceList =
          list.whereType<MSXWalletUserBalanceModel>().toList();
      tempBalanceList = tempBalanceList.sortedWith((a, b) {
        double aCoinC =
            double.tryParse(a.coinAvailableConvertAmount ?? '0') ?? 0;
        double bCoinC =
            double.tryParse(b.coinAvailableConvertAmount ?? '0') ?? 0;
        return bCoinC.compareTo(aCoinC);
      }).toList();

      tempBalanceList = tempBalanceList.filter((element) {
        MSXCurrencyConfig? config = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: element.coinName ?? '');
        return config?.type?.toLowerCase() != "nft";
      }).toList();
      tempBalanceList = tempBalanceList.filter((element) {
        return (double.tryParse(element.coinAvailableAmount ?? '0') ?? 0) > 0;
      }).toList();

      final List<MSXWalletUserBalanceModel> zeroBalanceLList = [];

      for (var coin in coinList) {
        List<dynamic> list = tempBalanceList
            .filter((element) => element.coinId == coin.id?.toString())
            .toList();
        if (list.isEmpty) {
          MSXWalletUserBalanceModel item =
              MSXWalletUserBalanceModel(
            coinName: coin.currency,
            coinLogo: coin.logo,
            coinFullName: coin.fullName,
            coinId: coin.id?.toString(),
            coinPrecision: coin.maxPrecision,
            coinAvailableAmount: '0',
            coinTotal: '0',
            coinConvert: '0',
            coinConvertAmount: '0',
            frozenAmount: '0',
            freeze: '0',
          );

          zeroBalanceLList.add(item);
        }
      }
      tempBalanceList.addAll(zeroBalanceLList);

      convertUnit = MSXConvertRepository().getLegalTenderUnit();

      logger.i(list);
      setState(() {
        balanceList = tempBalanceList;
      });
    } catch (e) {
      logger.e(e.toString());
    }
  }

  //列表
  Widget _itemBuilder(
      BuildContext context, MSXWalletUserBalanceModel index) {
    String itemLogo = index.coinLogo ?? '';

    String itemName = index.coinName ?? '';

    String itemAmount = index.coinAvailableAmount ?? '';

    String itemDetailName = index.coinFullName ?? '';

    String itemConvertAmount =
        "$convertUnit${index.coinAvailableConvertAmount?.toDecimalString() ?? zeroFormatted}";

    MSXCurrencyConfig? config = coinList
        .firstOrNullWhere((element) => element.id?.toString() == index.coinId);

    bool suspend = config?.withdrawStatus == 0;

    Widget item;
    item = MSXCoinListItemWidget(
      logo: itemLogo,
      name: itemName,
      amount: itemAmount,
      detailName: itemDetailName,
      convertAmount: itemConvertAmount,
      suspend: suspend,
      offline: false,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      child: item,
      onTap: () {
        if (widget.pop) {
          showJCModalBottomSheet(
              context,
              context.l10n().wallet_withdraw_select_type,
              MSXWalletSelectWithdrawType(
                currency: itemName,
                ifShowEscort: ifShowEscort && itemName.toLowerCase() == "usdt",
                callBack: (index) {
                  context.push(
                      '${MSXWalletsRouters.withdrawMainPath}?type=$index&coin=$itemName');
                },
              ),
              ifShowEscort && itemName.toLowerCase() == "usdt" ? 350 : 280);
        } else {
          context.popHybrid(itemName);
        }

        // context.popHybrid(coinList?[index]);
      },
    );
  }

  int sortByWeight(MSXCurrencyConfig a, MSXCurrencyConfig b) {
    return (b.weight ?? 0).compareTo(a.weight ?? 0);
  }

  int sortBy(MSXCurrencyConfig a, MSXCurrencyConfig b) {
    return (a.currency ?? "").compareTo(b.currency ?? "");
  }

  Widget _getTopHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 30, 16, 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().wallet_select_coin_hot,
            style: context.h2().copyWith(fontWeight: MSXFontWeightXT.regular),
          ),
          const SizedBox(
            height: 20,
          ),
          buidTop(),
          const SizedBox(
            height: 30,
          ),
          Text(
            context.l10n().wallet_select_coin_list,
            style: context.h2().copyWith(fontWeight: MSXFontWeightXT.regular),
          ),
        ],
      ),
    );
  }

  Widget buidTop() {
    List<String> coins =
        hotCoinList.map((e) => (e.currency ?? '').toUpperCase()).toList();

    return MSXCommonHotCurrency(
      titles: coins,
      spacing: 12,
      runSpacing: 12,
      callBack: (itemName) async {
        if (widget.pop) {
          showJCModalBottomSheet(
              context,
              context.l10n().wallet_withdraw_select_type,
              MSXWalletSelectWithdrawType(
                currency: itemName,
                ifShowEscort: ifShowEscort && itemName.toLowerCase() == "usdt",
                callBack: (index) {
                  context.push(
                      '${MSXWalletsRouters.withdrawMainPath}?type=$index&coin=$itemName');
                },
              ),
              ifShowEscort && itemName.toLowerCase() == "usdt" ? 350 : 280);
        } else {
          context.popHybrid(itemName);
        }
      },
    );
  }

  //搜索框
  Widget _buildSearchBox(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: SizedBox(
              height: 40,
              child: MSXSearchBoxWidget(
                controller: controller,
                hintText: context.l10n().search_coin,
                onEditingComplete: (value) {
                  FocusScope.of(context).unfocus();
                },
                onCleanComplete: (value) {
                  // widget.searchText = '';
                  setState(() {
                    seachText = null;
                    controller.text = "";
                  });
                },
                onChange: (value) {
                  seachText = value;
                  final temp = balanceList.filter((element) {
                    return (element.coinName ?? '')
                        .toLowerCase()
                        .contains(value.toLowerCase().toLowerCase());
                  }).toList();

                  setState(() {
                    searchBalanceList = temp;
                  });
                },
              ),
            ),
          ),
          Container(
              padding: const EdgeInsets.only(left: 11),
              child: GestureDetector(
                onTap: () {
                  context.popHybrid();
                },
                child: Text(context.l10n().cancel,
                    style:
                        context.h3().copyWith(color: context.cvColors().main)),
              )),
        ],
      ),
    );
  }
}

class MSXCoinListItemWidget extends StatelessWidget {
  const MSXCoinListItemWidget({
    super.key,
    required this.logo,
    required this.name,
    required this.amount,
    required this.detailName,
    required this.convertAmount,
    required this.suspend,
    required this.offline,
  });

  final String logo;
  final String name;
  final String amount;
  final String detailName;
  final String convertAmount;
  final bool suspend;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Row(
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
              placeholderWidget:
              SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              // mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    //币种名称
                    Row(
                      children: [
                        SizedBox(
                          child: Text(name.toUpperCase(),
                              style: context
                                  .h3()
                                  .copyWith(fontWeight: MSXFontWeightXT.medium)),
                        ),
                        suspend
                            ? Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: MSXWalletsTag(
                                  bgColor: context.cvColors().mainA10,
                                  textColor: context.cvColors().main,
                                  text: context.l10n().wallet_pause,
                                ),
                              )
                            : const SizedBox()
                      ],
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    //币种全称
                    SizedBox(
                      child: Text(detailName, style: context.h5()),
                    ),
                    offline
                        ? const SizedBox(
                            height: 0,
                          )
                        : const SizedBox(
                            height: 16,
                          )
                  ],
                ),
                offline
                    ? Text(amount.toDecimalString() ?? zeroFormatted(),
                        style: context
                            .h3()
                            .copyWith(fontWeight: MSXFontWeightXT.medium))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          //币种金额
                          SizedBox(
                            child: Text(
                                amount.toDecimalString() ?? zeroFormatted(),
                                style: context.h3().copyWith(
                                    fontWeight: MSXFontWeightXT.medium)),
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
                      ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
