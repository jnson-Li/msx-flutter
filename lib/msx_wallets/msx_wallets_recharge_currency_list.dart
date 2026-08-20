import 'dart:io';

import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_appbar_widget.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_recharge_ad.dart';
import 'package:msx/msx_widgets/msx_common_hot_currency_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_section_list_view.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_adjust/msx_AdjustManager.dart';

// ignore: must_be_immutable
class MSXWalletsRechargeCurrencyListPage extends StatefulWidget {
  MSXWalletsRechargeCurrencyListPage({
    super.key,
    required this.pop,
    required this.fromAccount,
    this.type = 1,
    this.hideHotCoin = false,
    this.onlySoftnoteCoin = false,
  });
  String fromAccount = 'SPOT';
  bool pop = false;

  /// 列表类型 1:充值 2:提现
  int type;

  /// 隐藏热门币
  bool hideHotCoin;

  /// 只显示 softnote 币种
  bool onlySoftnoteCoin;

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsRechargeCurrencyListPage();
  }
}

class MSX_WalletsRechargeCurrencyListPage
    extends State<MSXWalletsRechargeCurrencyListPage> {
  ScrollController controller = ScrollController();

  List<MSXCurrencyConfig> coinList = [];

  final TextEditingController searchController = TextEditingController();

  List<String> keys = [];

  List<List<MSXCurrencyConfig>> sectionList = [];

  List<MSXCurrencyConfig> hotCoinList = [];

  List<MSXCurrencyConfig> searchCoinList = [];

  String searchText = '';
  final _repository = MSXHomeRepository();
  MSXHomeAppFloatAd? _ad;

  @override
  void initState() {
    super.initState();
    _getCoinList();

    ///充值才有广告
    if (widget.type == 1) {
      _repository.getAppFloatAd(code: appRechargeAdCode).then((value) {
        setState(() {
          _ad = value;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: null,
        title: MSXSearchAppbar(
          needCancel: true,
          hintText: context.l10n().search_coin,
          controller: searchController,
          cancelColor: context.cvColors().textFirst,
          onCancelTap: () {
            context.popHybrid();
          },
          onChanged: (text) {
            _searchTextChanged(text);
          },
        ),
      ),
      body: Column(
        children: [
          if (_ad?.imgFormatUrl != null)
            MSXWalletsRechargeAd(
              ad: _ad!,
            ),
          Expanded(
              child: Stack(
            children: [
              buildListSectionView(),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                child: buildIndexSection(),
              )
            ],
          ))
        ],
      ),
    );
  }

  Widget buildIndexSection() {
    if (searchText.isEmpty) {
      List<Widget> list = [];
      for (int i = 0; i < keys.length; i++) {
        Widget item = Container(
          padding: EdgeInsets.only(right: Platform.isAndroid ? 10 : 4),
          height: 15,
          child: Text(
            keys[i].toUpperCase(),
            style: context.font12(),
          ),
        );
        list.add(item);
      }

      return Center(
        child: GestureDetector(
          onVerticalDragDown: (details) {
            int i = details.localPosition.dy ~/ 15;

            double value = 150;
            for (int j = 0; j < i; j++) {
              value = value + sectionList[j].length * 56;
            }
            controller.jumpTo(value);
          },
          onVerticalDragUpdate: (details) {
            int i = details.localPosition.dy ~/ 15;

            double value = 150;
            for (int j = 0; j < i; j++) {
              value = value + sectionList[j].length * 56;
            }
            controller.jumpTo(value);
          },
          child: SizedBox(
            height: keys.length * 15,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: list,
            ),
          ),
        ),
      );
    } else {
      return const SizedBox();
    }
  }

  void jumpToIndex(int index) {}

  Widget buildListSectionView() {
    if (searchText.isEmpty) {
      return MSXSectionListView(
        headerPadding: EdgeInsets.zero,
        headerList: keys,
        itemList: sectionList,
        headerBuilder: (e) {
          if (e.isEmpty) {
            return _getTopHeader(context);
          } else {
            return Padding(
              padding: const EdgeInsets.only(left: 20),
              child: Text(
                e.toUpperCase(),
                style: context.font12().copyWith(
                    color: context.cvColors().textSecond,
                    fontWeight: MSXFontWeightXT.regular),
              ),
            );
          }
        },
        itemBuilder: (section, row, e) {
          return _buildItem(section, row);
        },
        controller: controller,
      );
    } else {
      List<Widget> list = [];
      list.add(_getTopHeader(context));
      list.addAll(_buildSearchList());
      return ListView(
        children: list,
      );
    }
  }

  void _getCoinList() async {
    try {
      final list = await MSXCurrencyConfigRepository().asynGetAllCurrencyConfig();
      if (widget.onlySoftnoteCoin) {
        coinList = [];
      } else {
        coinList = list
                ?.mapNotNull((element) => element)
                .toList() ??
            [];
      }

      Map<String, List<MSXCurrencyConfig>> tempSectionMap = {};
      List<String> tempKeys = [];

      for (int i = 0; i < coinList.length; i++) {
        MSXCurrencyConfig item = coinList[i];
        String firstC = (item.currency?.characters.first ?? "").toLowerCase();
        List<MSXCurrencyConfig> sectionList = tempSectionMap[firstC] ?? [];

        sectionList.add(item);
        sectionList = sectionList.sortedWith(sortBy);

        tempSectionMap[firstC] = sectionList;
      }
      tempKeys = tempSectionMap.keys
          .sorted((a, b) => a.toUpperCase().compareTo(b.toUpperCase()));

      List<List<MSXCurrencyConfig>> tempSectionList = [];

      for (int i = 0; i < tempKeys.length; i++) {
        List<MSXCurrencyConfig> list = tempSectionMap[tempKeys[i]] ?? [];
        tempSectionList.add(list);
      }

      hotCoinList = coinList.sortedWith(sortByWeight);
      List<MSXCurrencyConfig> tempHot = [];
      if (hotCoinList.length >= 6) {
        for (int i = 0; i < 6; i++) {
          tempHot.add(hotCoinList[i]);
        }
      } else {
        tempHot = hotCoinList;
      }

      setState(() {
        keys = tempKeys;
        sectionList = tempSectionList;

        keys.insert(0, '');
        sectionList.insert(0, []);
        hotCoinList = tempHot;
      });
    } catch (e) {
      logger.i(e.toString());
    }
  }

  int sortByWeight(MSXCurrencyConfig a, MSXCurrencyConfig b) {
    return (b.weight ?? 0).compareTo(a.weight ?? 0);
  }

  int sortBy(MSXCurrencyConfig a, MSXCurrencyConfig b) {
    return (a.currency ?? "").compareTo(b.currency ?? "");
  }

  List<Widget> _buildSearchList() {
    List<Widget> list = [];
    for (int i = 0; i < searchCoinList.length; i++) {
      MSXCurrencyConfig item = searchCoinList[i];
      list.add(_buildContentItem(item, i));
    }
    return list;
  }

  Widget _buildItem(int section, int row) {
    MSXCurrencyConfig? item;
    if (sectionList.length == keys.length && sectionList.isNotEmpty) {
      item = sectionList[section][row];
    }

    return _buildContentItem(item, row);
  }

  Widget _buildContentItem(MSXCurrencyConfig? item, int row) {
    bool isPause = false;
    if (widget.type == 1) {
      isPause = item?.depositStatus == 0;
    } else if (widget.type == 2) {
      isPause = item?.withdrawStatus == 0;
    } else if (widget.type == 3) {
      isPause = false;
    }
    String urlImage = item?.logo ?? "";

    return Stack(
      children: [
        InkWell(
          onTap: () {
            jumpRecharge(item);
          },
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: Row(
              children: [
                const SizedBox(
                  width: 20,
                ),
                SizedBox(
                  width: 20,
                  height: 20,
                  child: urlImage.isNotEmpty
                      ? MSXJCNetWorkImage(
                          item?.logo ?? "",
                          placeholderWidget: Container(
                            color: context.cvColors().inputBackground,
                          ),
                          isCircle: true,
                        )
                      : Container(
                          color: context.cvColors().inputBackground,
                        ),
                ),
                const SizedBox(
                  width: 8,
                ),
                Text(
                  item?.displayName ?? "",
                  style: context.h7().copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(
                  width: 5,
                ),
                Text(
                  item?.fullName ?? "",
                  style: context.h5(),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 25,
          child: isPause
              ? Center(
                  child: Text(
                    context.l10n().wallet_pause,
                    style: context.h4(),
                  ),
                )
              : const SizedBox(),
        )
      ],
    );
  }

  Widget _getTopHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Offstage(
            offstage: widget.hideHotCoin,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().wallet_select_coin_hot,
                  style: context.h2(),
                ),
                const SizedBox(
                  height: 20,
                ),
                buidTop(),
                const SizedBox(
                  height: 30,
                ),
              ],
            ),
          ),
          Text(
            context.l10n().wallet_select_coin_list,
            style: context.h2(),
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
      callBack: (itemName) {
        MSXCurrencyConfig? currencyConfig =
            MSXCurrencyConfigRepository().getCurrencyConfig(currency: itemName);
        jumpRecharge(currencyConfig);
      },
    );
  }

  jumpRecharge(MSXCurrencyConfig? item) {
    if (widget.type == 1) {
      int status = item?.depositStatus ?? 0;
      if (status == 0) {
        XCMToast.error(context.l10n().wallet_recharge_not_open);
        return;
      }
    } else if (widget.type == 2) {
      int status = item?.withdrawStatus ?? 0;
      if (status == 0) {
        XCMToast.error(context.l10n().wallet_withdraw_not_open);
        return;
      }
    }
    if (widget.pop) {
      String coin = item?.currency ?? '';
      Navigator.of(context).pop(coin);
    } else {
      //adjust 点击了充值
      MSXAdjustManager().setAdjustEvent(MSXAdjustCode().initialDeposit,MSXAdEventType.Other);
      String coin = item?.currency ?? '';
      MSXRechargeFromAccountType fromAccountType =
          MSXRechargeFromAccountType.fromString(widget.fromAccount) ??
              MSXRechargeFromAccountType.spot;
      String path = MSXWalletsRouters.rechargeMain(coin, fromAccountType);
      context.push(path);
    }
  }

  // 搜索框
  // Widget _buildSearchBox(BuildContext context) {
  //   return Padding(
  //     padding: const EdgeInsets.only(left: 16, right: 16),
  //     child: Row(
  //       crossAxisAlignment: CrossAxisAlignment.center,
  //       children: [
  //         Expanded(
  //           child: SizedBox(
  //             height: 40,
  //             child: MSXSearchBoxWidget(
  //               hintText: context.l10n().search_coin,
  //               onEditingComplete: (value) {},
  //               onCleanComplete: (value) {
  //                 searchText = '';
  //                 setState(() {});
  //               },
  //               onChange: (value) {
  //                 searchText = value;
  //                 List<CurrencyConfig> tempList = coinList.filter(
  //                   (element) {
  //                     return (element.currency ?? '')
  //                         .toLowerCase()
  //                         .contains(searchText.toLowerCase().toLowerCase());
  //                   },
  //                 ).toList();
  //                 setState(() {
  //                   searchCoinList = tempList;
  //                 });
  //               },
  //             ),
  //           ),
  //         ),
  //         Container(
  //             padding: const EdgeInsets.only(left: 11),
  //             child: GestureDetector(
  //               onTap: () {
  //                 context.popHybrid();
  //               },
  //               child: Text(context.l10n().cancel,
  //                   style:
  //                       context.h3().copyWith(color: context.cvColors().main)),
  //             )),
  //       ],
  //     ),
  //   );
  // }

  void _searchTextChanged(String text) {
    searchText = text;
    List<MSXCurrencyConfig> tempList = coinList.filter(
      (element) {
        return (element.currency ?? '')
            .toLowerCase()
            .contains(searchText.toLowerCase().toLowerCase());
      },
    ).toList();
    setState(() {
      searchCoinList = tempList;
    });
  }
}
