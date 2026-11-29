import 'dart:io';

import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_appbar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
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
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_section_list_view.dart';
import 'package:go_router/go_router.dart';

// ignore: must_be_immutable
class MSXWalletsRechargeCurrencyListPage extends StatefulWidget {
  MSXWalletsRechargeCurrencyListPage({
    super.key,
    required this.pop,
    required this.fromAccount,
    this.type = 1,
    this.hideHotCoin = false,
    this.onlySoftnoteCoin = false,
    this.walletRepository,
    this.rechargeCurrenciesLoader,
    this.displayConfigsLoader,
    this.loadRechargeAd = true,
  });
  String fromAccount = 'SPOT';
  bool pop = false;

  /// 列表类型 1:充值 2:提现
  int type;

  /// 隐藏热门币
  bool hideHotCoin;

  /// 只显示 softnote 币种
  bool onlySoftnoteCoin;

  /// 可选：注入钱包仓储，单测挂起 RWA 配置请求。
  final MSXWalletRepository? walletRepository;

  /// 可选：注入充值币种配置请求，便于测试。
  final MSXWalletCurrencyConfigLoader? rechargeCurrenciesLoader;

  /// 可选：注入展示币种配置加载，单测跳过 CurrencyConfigRepository 网络。
  final Future<List<MSXCurrencyConfig>> Function()? displayConfigsLoader;

  /// 是否拉取充值浮层广告；单测默认关闭以免残留网络 Timer。
  final bool loadRechargeAd;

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

  /// 首屏币种未返回前为 true；只留搜索栏与 Logo loading。
  bool _coinsLoading = true;

  @override
  void initState() {
    super.initState();
    _getCoinList();

    ///充值才有广告
    if (widget.type == 1 && widget.loadRechargeAd) {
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
          // 首屏加载：隐藏热门/字母索引/分组列表，中间仅展示 Logo loading。
          Expanded(
            child: _coinsLoading && sectionList.isEmpty
                ? const Center(child: MSXLogoLoadingIndicator())
                : Stack(
                    children: [
                      buildListSectionView(),
                      Positioned(
                        top: 0,
                        bottom: 0,
                        right: 0,
                        child: buildIndexSection(),
                      )
                    ],
                  ),
          )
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

  /// 提现选币保持原有币种池；充值和添加地址使用全部币种。
  bool get _usesUsdtAndRwaPool => widget.type != 1 && widget.type != 3 && !widget.onlySoftnoteCoin;

  Future<List<MSXCurrencyConfig>> _loadRechargeCurrencies() async {
    // 不传版本号，避免沿用旧分类缓存导致服务端只返回空增量。
    final loader = widget.rechargeCurrenciesLoader ?? _repository.currencies;
    final result = await loader(assetType: 3, includeHidden: true);
    final currencies = result == null
        ? <MSXCurrencyConfig>[]
        : MSXCurrencyConfigVersion.fromJson(result).currencies ?? [];
    return MSXCurrencyConfigRepository.filterDisplayable(currencies);
  }

  /// RWA 配置失败只记日志，列表退化为仅 USDT，不阻断充值/选币。
  Future<List<MSXCurrencyConfig>?> _loadRwaCurrencies() async {
    try {
      final repository = widget.walletRepository ?? MSXWalletRepository();
      return await repository.getRwaCurrencies();
    } catch (e) {
      logger.e('recharge currency list load rwa currencies failed: '
          '${e.runtimeType}');
      return null;
    }
  }

  void _getCoinList() async {
    try {
      final rwaFuture = _usesUsdtAndRwaPool ? _loadRwaCurrencies() : null;
      // 充值不引导隐藏币（is_display=0），持有余额也不展示
      final loader = widget.displayConfigsLoader;
      final list = loader != null
          ? await loader()
          : (widget.type == 1 || widget.type == 3) && !widget.onlySoftnoteCoin
              ? await _loadRechargeCurrencies()
              : await MSXCurrencyConfigRepository().asynGetDisplayCurrencyConfig();
      if (widget.onlySoftnoteCoin) {
        coinList = [];
      } else if (rwaFuture != null) {
        coinList = MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
          spotConfigs: list,
          rwaConfigs: await rwaFuture,
        );
      } else {
        coinList = list;
      }
      if (!mounted) {
        return;
      }

      Map<String, List<MSXCurrencyConfig>> tempSectionMap = {};
      List<String> tempKeys = [];

      // 字母开头按首字母分组；数字、中文等开头（如 1022-007、赎回代币）归入「#」，排在 Z 之后。
      for (int i = 0; i < coinList.length; i++) {
        MSXCurrencyConfig item = coinList[i];
        String firstC =
            MSXWithdrawBalanceSource.currencySectionKey(item.currency);
        List<MSXCurrencyConfig> sectionList = tempSectionMap[firstC] ?? [];

        sectionList.add(item);
        sectionList = sectionList.sortedWith(sortBy);

        tempSectionMap[firstC] = sectionList;
      }
      tempKeys = tempSectionMap.keys
          .sorted(MSXWithdrawBalanceSource.compareCurrencySectionKeys);

      List<List<MSXCurrencyConfig>> tempSectionList = [];

      for (int i = 0; i < tempKeys.length; i++) {
        List<MSXCurrencyConfig> list = tempSectionMap[tempKeys[i]] ?? [];
        tempSectionList.add(list);
      }

      // 热门与列表同池，排除下线后按权重取前 6。
      final tempHot = !widget.onlySoftnoteCoin
          ? MSXWithdrawBalanceSource.hotCurrencies(coinList)
          : <MSXCurrencyConfig>[];

      setState(() {
        keys = tempKeys;
        sectionList = tempSectionList;

        keys.insert(0, '');
        sectionList.insert(0, []);
        hotCoinList = tempHot;
        _coinsLoading = false;
      });
    } catch (e) {
      logger.i(e.toString());
      if (mounted) {
        setState(() {
          _coinsLoading = false;
        });
      }
    }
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
    return MSXRechargeCurrencyListItem(
      logo: item?.logo ?? "",
      displayName: item?.displayName ?? "",
      fullName: item?.fullName ?? "",
      isPause: isPause,
      onTap: () {
        jumpRecharge(item);
      },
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

  /// 热门按钮文案：USDT+RWA 池用展示名（如 TSM.M），避免只显示底层 currency。
  String _hotTitle(MSXCurrencyConfig config) =>
      MSXWithdrawBalanceSource.withdrawTitleCoin(config.currency ?? '', config);

  Widget buidTop() {
    List<String> coins = hotCoinList.map(_hotTitle).toList();

    return MSXCommonHotCurrency(
      titles: coins,
      spacing: 12,
      runSpacing: 12,
      callBack: (itemName) {
        // 热门含 RWA 代币，普通配置查不到，按按钮文案在热门列表里取回配置。
        final currencyConfig =
            hotCoinList.firstOrNullWhere((e) => _hotTitle(e) == itemName);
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
    final keyword = searchText.toLowerCase();
    // RWA 代币展示名（如 TSM.M）与符号不同，两者都参与匹配。
    List<MSXCurrencyConfig> tempList = coinList.filter(
      (element) {
        return (element.currency ?? '').toLowerCase().contains(keyword) ||
            (element.displayName ?? '').toLowerCase().contains(keyword);
      },
    ).toList();
    setState(() {
      searchCoinList = tempList;
    });
  }
}

/// 选币列表单行：图标、简称 + 全称、暂停标签。
class MSXRechargeCurrencyListItem extends StatelessWidget {
  const MSXRechargeCurrencyListItem({
    super.key,
    required this.logo,
    required this.displayName,
    required this.fullName,
    required this.isPause,
    this.onTap,
  });

  final String logo;
  final String displayName;
  final String fullName;
  final bool isPause;
  final VoidCallback? onTap;

  /// 右侧为字母索引栏预留的宽度。
  static const double indexBarReservedWidth = 25;

  @override
  Widget build(BuildContext context) {
    // 单行布局：图标 | 简称 + 全称（超长截断全称） | 暂停标签 | 索引栏留白
    return InkWell(
      onTap: onTap,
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
              child: logo.isNotEmpty
                  ? MSXJCNetWorkImage(
                      logo,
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
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: displayName,
                      style: context.h7().copyWith(fontWeight: FontWeight.w500),
                    ),
                    const WidgetSpan(child: SizedBox(width: 5)),
                    TextSpan(
                      text: fullName,
                      style: context.h5(),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isPause) ...[
              const SizedBox(
                width: 8,
              ),
              Text(
                context.l10n().wallet_pause,
                style: context.h4(),
              ),
            ],
            const SizedBox(
              width: indexBarReservedWidth,
            ),
          ],
        ),
      ),
    );
  }
}
