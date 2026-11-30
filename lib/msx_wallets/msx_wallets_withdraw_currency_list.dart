import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_user_balance_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_select_withdraw_type.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_tag.dart';
import 'package:msx/msx_widgets/msx_common_hot_currency_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:msx/msx_wallets/msx_index.dart';

class MSXWalletWithdrawCurrencyList extends StatefulWidget {
  final bool pop;

  /// 可选：注入余额/配置仓储，单测用 Completer 挂起以断言列表 loading。
  final MSXWalletRepository? repository;

  /// 可选：注入本地现货币种配置，单测跳过 CurrencyConfigRepository 网络刷新。
  final List<MSXCurrencyConfig> Function()? spotConfigsLoader;

  /// 可选：注入估值转换以隔离外部行情依赖。
  final String? Function(String)? convertUsdt;

  const MSXWalletWithdrawCurrencyList({
    super.key,
    required this.pop,
    this.repository,
    this.spotConfigsLoader,
    this.convertUsdt,
  });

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

  /// 合并后的币种配置，供非 USDT 币种判断暂停提现。
  List<MSXCurrencyConfig> rwaConfigs = [];

  int _balanceRequestId = 0;

  /// 首屏余额未返回前为 true；已有列表时静默刷新，不再整页转圈。
  bool _balancesLoading = true;

  String convertUnit = '';
  String? seachText;
  late bool ifShowEscort = false;

  var controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _getCoinList();
    // 首屏即拉余额，避免仅依赖 PageViewLifecycle 的 visible 才请求导致空白等待。
    _getBalanceList();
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
      // 本页是独立路由，不是 PageView 子页；用 LifecycleWrapper 才能在 visible 时刷新。
      body: LifecycleWrapper(
          onLifecycleEvent: (event) {
            if (event == LifecycleEvent.visible) {
              // 再次可见时静默刷新余额（已有列表不展示整页 loading）。
              _getBalanceList();
            }
          },
          child: SafeArea(bottom: true, child: _getBody())),
    );
  }

  Widget _getBody() {
    return Column(
      children: [
        _buildSearchBox(context),
        // 首屏加载：只留搜索栏，隐藏热门/币种列表标题，中间放 Logo loading。
        Expanded(
          child: _balancesLoading && balanceList.isEmpty
              ? const Center(child: MSXLogoLoadingIndicator())
              : _buildListView(),
        ),
      ],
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

  /// 按币种在普通配置或 RWA 配置里查找，USDT 走普通配置，其他走 RWA 配置。
  MSXCurrencyConfig? _configOf(String? currency) {
    return MSXWithdrawBalanceSource.configOf(
      currency,
      spotConfigs: coinList,
      rwaConfigs: rwaConfigs,
    );
  }

  void _pushWithdrawMain(int type, String currency) {
    context.push(MSXWithdrawBalanceSource.withdrawMainLocation(
      path: MSXWalletsRouters.withdrawMainPath,
      type: type,
      currency: currency,
    ));
  }

  /// 已下架分区（暂不调用）：配置 isListing == 0 且有可用余额时单独展示。
  /// 现改为并入主列表，仅保留 withdrawStatus == 0 的「暂停」态；恢复分区时取消 _bulidList 中的注释即可。
  // ignore: unused_element
  Widget _buildOfflineAssets() {
    // 下线资产：配置 isListing == 0 且有可用余额，balanceList 已只含可用额大于 0 的币。
    List<MSXWalletUserBalanceModel> offLineBalanceAsset =
        balanceList.filter((balance) => balance.isOffLine == true).toList();

    List<Widget> list = offLineBalanceAsset.map((coin) {
      MSXCurrencyConfig? config = _configOf(coin.coinName);
      bool suspend = config?.withdrawStatus == 0;
      return InkWell(
        onTap: () {
          String itemName = coin.coinName ?? '';

          if (widget.pop) {
            showJCModalBottomSheet(
                context,
                context.l10n().wallet_withdraw_select_type,
                MSXWalletSelectWithdrawType(
                  currency: itemName,
                  ifShowEscort:
                      ifShowEscort && itemName.toLowerCase() == "usdt",
                  callBack: (index) => _pushWithdrawMain(index, itemName),
                ),
                ifShowEscort && itemName.toLowerCase() == "usdt" ? 350 : 280);
          } else {
            context.popHybrid(itemName);
          }
        },
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: MSXCoinListItemWidget(
            logo: coin.coinLogo ?? '',
            name: coin.displayTitle,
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
      // 暂不按下架分区：有余额的下架币并入主列表，仅保留 withdrawStatus 暂停态。
      // 原逻辑：配置缺失按上架展示；isOffLine 进入下线区。
      for (final item in balanceList) {
        // if (item.isOffLine != true) {
        list.add(_itemBuilder(context, item));
        // }
      }
      // list.add(_buildOfflineAssets());
    } else {
      for (int i = 0; i < searchBalanceList.length; i++) {
        list.add(_itemBuilder(context, searchBalanceList[i]));
      }
    }

    return list;
  }

  void _getCoinList() {
    final injected = widget.spotConfigsLoader;
    if (injected != null) {
      // 单测注入：不请求护航开关与币种配置网络刷新。
      coinList = injected()
          .filter((element) => element.type?.toLowerCase() != 'nft')
          .toList();
      hotCoinList = _buildHotCoinList(rwaConfigs);
      return;
    }
    MSXSpotUserBalanceRepositor().getIfShowFortyFiveDaysEscort().then((value) {
      ifShowEscort = value;
    });
    coinList = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];
    coinList = coinList
        .filter((element) => element.type?.toLowerCase() != 'nft')
        .toList();
    hotCoinList = _buildHotCoinList(rwaConfigs);
  }

  /// 热门与提现可选范围一致：USDT + RWA 代币，排除下线后按权重取前 6。
  /// RWA 配置返回前只有 USDT，返回后在 _getBalanceList 中重算。
  List<MSXCurrencyConfig> _buildHotCoinList(List<MSXCurrencyConfig> rwa) {
    return MSXWithdrawBalanceSource.hotCurrencies(
      MSXWithdrawBalanceSource.usdtAndRwaCurrencies(
        spotConfigs: coinList,
        rwaConfigs: rwa,
      ),
    );
  }

  /// 热门按钮显示展示名（如 TSM.M），点击时据此映射回 currency。
  String _hotTitle(MSXCurrencyConfig config) =>
      MSXWithdrawBalanceSource.withdrawTitleCoin(config.currency ?? '', config);

  /// 提现扣款来源：USDT 在资金账户，其他币种在 RWA 现货。
  /// 两份余额和 RWA 配置并发请求；任一失败只记日志并展示成功的部分，旧请求晚到时丢弃。
  Future<void> _getBalanceList() async {
    final requestId = ++_balanceRequestId;
    // 仅空列表时展示 loading；已有数据时静默刷新，避免整页闪空白。
    if (balanceList.isEmpty && !_balancesLoading && mounted) {
      setState(() {
        _balancesLoading = true;
      });
    }
    final repository = widget.repository ?? MSXWalletRepository();
    final fundFuture =
        _loadOrNull('fund balances', repository.getFundAccountBalances);
    final rwaFuture = _loadOrNull('spot balances', repository.getWithdrawSpotBalances);
    final rwaConfigFuture =
        _loadOrNull('currencies', repository.getAllWithdrawCurrencies);
    final fund = await fundFuture;
    final rwa = await rwaFuture;
    final latestRwaConfigs = await rwaConfigFuture;
    if (!mounted || requestId != _balanceRequestId) {
      return;
    }

    final configs = latestRwaConfigs ?? rwaConfigs;
    final unit = MSXConvertRepository().getLegalTenderUnit();
    final merged = MSXWithdrawBalanceSource.mergeBalances(
      fund: fund,
      rwa: rwa,
      spotConfigs: coinList,
      rwaConfigs: configs,
      fiatUnit: unit,
      convertUsdt: widget.convertUsdt ?? (usdtAmount) => MSXAssistPriceRepository()
          .calculateConvertPriceSting(
              coin: 'usdt',
              amount: usdtAmount,
              fiat: MSXConvertRepository().currency)
          ?.reverseFormat()
          ?.toString(),
    );
    setState(() {
      rwaConfigs = configs;
      hotCoinList = _buildHotCoinList(configs);
      convertUnit = unit;
      balanceList = merged;
      _balancesLoading = false;
      _applySearch();
    });
  }

  Future<T?> _loadOrNull<T>(String source, Future<T> Function() load) async {
    try {
      return await load();
    } catch (e) {
      logger.e('withdraw currency list load $source failed: ${e.runtimeType}');
      return null;
    }
  }

  /// 按符号或展示名过滤；余额刷新后需要重新执行，避免搜索结果停留在旧数据。
  void _applySearch() {
    final keyword = (seachText ?? '').trim().toLowerCase();
    searchBalanceList = keyword.isEmpty
        ? []
        : balanceList.filter((element) {
            return (element.coinName ?? '').toLowerCase().contains(keyword) ||
                element.displayTitle.toLowerCase().contains(keyword);
          }).toList();
  }

  //列表
  Widget _itemBuilder(
      BuildContext context, MSXWalletUserBalanceModel index) {
    String itemLogo = index.coinLogo ?? '';

    String itemName = index.coinName ?? '';

    String itemAmount = index.coinAvailableAmount ?? '';

    String itemDetailName = index.coinFullName ?? '';

    // 折合换算失败时显示 --，不用 0 代替。
    final convertedAmount = index.coinAvailableConvertAmount?.toDecimalString();
    String itemConvertAmount = convertedAmount == null
        ? MSXNewFundingBalanceDisplay.failedText
        : "$convertUnit$convertedAmount";

    MSXCurrencyConfig? config = _configOf(itemName);

    bool suspend = config?.withdrawStatus == 0;

    Widget item;
    item = MSXCoinListItemWidget(
      logo: itemLogo,
      name: index.displayTitle,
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
                callBack: (index) => _pushWithdrawMain(index, itemName),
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
    List<String> coins = hotCoinList.map(_hotTitle).toList();

    return MSXCommonHotCurrency(
      titles: coins,
      spacing: 12,
      runSpacing: 12,
      callBack: (title) async {
        // 按钮文案是展示名，后续提现流程需要真实 currency。
        final config =
            hotCoinList.firstOrNullWhere((e) => _hotTitle(e) == title);
        final itemName = config?.currency ?? title;
        if (widget.pop) {
          showJCModalBottomSheet(
              context,
              context.l10n().wallet_withdraw_select_type,
              MSXWalletSelectWithdrawType(
                currency: itemName,
                ifShowEscort: ifShowEscort && itemName.toLowerCase() == "usdt",
                callBack: (index) => _pushWithdrawMain(index, itemName),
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
                  setState(() {
                    seachText = value;
                    _applySearch();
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
                // 左侧名称列占据剩余宽度，超长名称截断，保证右侧金额完整显示
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      //币种名称
                      Row(
                        children: [
                          Flexible(
                            child: Text(name.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.h3().copyWith(
                                    fontWeight: MSXFontWeightXT.medium)),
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
                      Text(detailName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.h5()),
                      offline
                          ? const SizedBox(
                              height: 0,
                            )
                          : const SizedBox(
                              height: 16,
                            )
                    ],
                  ),
                ),
                const SizedBox(width: 12),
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
