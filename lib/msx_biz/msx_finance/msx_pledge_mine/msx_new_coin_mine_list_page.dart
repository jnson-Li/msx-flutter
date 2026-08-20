import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_searchbar_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_new_coin_mine_cell.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_provider.dart';

class MSXJCNewCoinMineListPage extends StatefulWidget {
  const MSXJCNewCoinMineListPage({
    super.key,
    required this.currencyConvertMap,
    required this.isClosed,
  });

  //
  final Map? currencyConvertMap;

  final bool isClosed;

  @override
  State<MSXJCNewCoinMineListPage> createState() => MSX_JCNewCoinMineListPageState();
}

class MSX_JCNewCoinMineListPageState extends State<MSXJCNewCoinMineListPage> {
  // 等待加载数据
  late bool _isWaitingLoad = true;

  // 新币挖矿
  final List<MSXJCFinanceProductItem> _launchPoolModels = [];

  //
  final _refreshController = RefreshController(initialRefresh: false);
  final TextEditingController _searchController = TextEditingController();

  //
  final _repository = MSXFinanceRepository();

  //
  late bool _hasNextPage = true;

  //
  late int _currentPage = 1;

  ///
  late List<MSXFinanceFilterItem> _selectedItemList = [];
  final ScrollController _scrollController = ScrollController();

  int get _itemCount {
    if (_launchPoolModels.isEmpty) {
      return 2;
    }
    return _launchPoolModels.length + 1;
  }

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  @override
  void dispose() {
    super.dispose();
    _searchController.dispose();
    _refreshController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: MSXKeepAliveWrapper(
          child: _isWaitingLoad
              ? _shimmerWidget()
              : SmartRefresher(
                  enablePullUp: _hasNextPage,
                  enablePullDown: true,
                  onRefresh: () {
                    if (_selectedItemList.isNotEmpty || _searchController.text.isNotEmpty) {
                      _filterQuery(currency: _searchController.text);
                    } else {
                      _refreshData(isRefresh: true);
                    }
                  },
                  onLoading: () {
                    if (_selectedItemList.isNotEmpty || _searchController.text.isNotEmpty) {
                      _filterQuery(currency: _searchController.text);
                    } else {
                      _refreshData(isRefresh: false);
                    }
                  },
                  controller: _refreshController,
                  child: ListView.builder(
                    padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _itemCount,
                    itemBuilder: _itemBuilder,
                    controller: _scrollController, //不加个控制器，搜索的时候会顶上去
                  ))),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return Container(
        height: 36,
        margin: const EdgeInsets.only(top: 10),
        child: MSXFinanceSearchbarWidget(
          controller: _searchController,
          hintText: context.l10n().search_coin,
          isShowFilterDot: _selectedItemList.isNotEmpty,
          onTapFilter: () {
            _showLaunchPoolFilter();
          },
          onChanged: (value) {
            if (value.isEmpty && _selectedItemList.isEmpty) {
              _refreshData(isRefresh: true);
            } else {
              _currentPage = 1;
              _filterQuery(currency: value);
            }
          },
        ),
      );
    }

    if (_launchPoolModels.isEmpty) {
      final isSearch = _searchController.text.isEmpty ? false : true;
      return MSXEmptyDataWidget(
        prompt: isSearch == true ? context.l10n().finance_no_find_product : context.l10n().no_data,
      );
    }
    return MSXJCNewCoinMineCell(
      top: 10,
      bottom: 6,
      item: _launchPoolModels[index - 1],
      currencyConvertMap: widget.currencyConvertMap,
      isLeadingStyle: true,
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCNewCoinMineCellShimmer());
    }
    return SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: list.intoColumn());
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  /// 筛选条件 LAUNCH_POOL
  void _showLaunchPoolFilter() {
    MSXFinanceFilterDialog.showDialog(
      context,
      itemList: MSXFinanceFilterDialog.launchPoolItemList(context),
      selectedItemList: _selectedItemList,
      confirmTap: (values) {
        _selectedItemList = values;
        if (values.isEmpty && _selectedItemList.isEmpty) {
          if (_searchController.text.isEmpty) {
            _refreshData(isRefresh: true);
          } else {
            _filterQuery(currency: _searchController.text);
          }
        } else {
          _filterQuery(currency: _searchController.text);
        }
      },
    );
  }

  // 新币挖矿
  Future<void> _refreshData({bool isRefresh = true}) async {
    if (isRefresh) {
      _currentPage = 1;
      _selectedItemList.clear();
    } else {
      _currentPage++;
    }
    _repository
        .getFinanceProductList(
            categories: MSXJCFinanceCategoryType.STAKING,
            financeProductType: MSXJCFinanceProductType.LAUNCH_POOL,
            fromPage: _currentPage,
            launchpoolStatus: widget.isClosed ? 0: 1)
        .then((value) {
      _finishLoad();
      setState(() {
        if (_currentPage == 1) {
          _launchPoolModels.clear();
        }
        if (widget.isClosed) {
          Iterable<MSXJCFinanceProductItem> items =
              value?.items?.filter((element) => element.getProductStatus() == MSXJCNewCoinMineType.CLOSED.value) ?? [];
          _launchPoolModels.addAll(items);
          _hasNextPage = (value?.hasNext ?? true) || items.isNotEmpty;
        } else {
          Iterable<MSXJCFinanceProductItem> items =
              value?.items?.filter((element) => element.getProductStatus() != MSXJCNewCoinMineType.CLOSED.value) ?? [];
          _launchPoolModels.addAll(items);
          _hasNextPage = (value?.hasNext ?? true) || items.isNotEmpty;
        }
        _isWaitingLoad = false;
        kGlobalRef.read(LaunchpoolListNumProvider.notifier).update((state) => value?.totalPage ?? 0);
      });
    }).onError((error, stackTrace) {
      _finishLoad();
    });
  }

  /// 筛选
  void _filterQuery({String? currency}) {
    // 仅显示可购
    bool? available;
    // 匹配我的资产
    bool? matchMyAssets;
    // 参考年化排序（从高到低）
    bool? myStaked;

    for (var element in _selectedItemList) {
      if (element.type == MSXFinanceFilterItemType.onlyShowBuyable) {
        available = true;
      } else if (element.type == MSXFinanceFilterItemType.matchMyFund) {
        matchMyAssets = true;
      } else if (element.type == MSXFinanceFilterItemType.pledgedPool) {
        myStaked = true;
      }
    }

    _repository
        .getFinanceProductList(
            categories: MSXJCFinanceCategoryType.STAKING,
            financeProductType: MSXJCFinanceProductType.LAUNCH_POOL,
            available: available,
            matchMyAssets: matchMyAssets,
            myStaked: myStaked,
            currency: currency?.trimRight().toLowerCase(),
            limit: 1000,
            launchpoolStatus: widget.isClosed ? 0: 1)
        .then((value) {
      _finishLoad();
      setState(() {
        _launchPoolModels.clear();
        if (widget.isClosed) {
          Iterable<MSXJCFinanceProductItem> items =
              value?.items?.filter((element) => element.getProductStatus() == MSXJCNewCoinMineType.CLOSED.value) ?? [];
          _launchPoolModels.addAll(items);
          _hasNextPage = (value?.hasNext ?? true) || items.isNotEmpty;
        } else {
          Iterable<MSXJCFinanceProductItem> items =
              value?.items?.filter((element) => element.getProductStatus() != MSXJCNewCoinMineType.CLOSED.value) ?? [];
          _launchPoolModels.addAll(items);
          _hasNextPage = (value?.hasNext ?? true) || items.isNotEmpty;
        }
        _isWaitingLoad = false;
      });
    });
  }
}
