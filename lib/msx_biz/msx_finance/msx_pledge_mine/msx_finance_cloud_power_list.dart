
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_searchbar_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_cloud_power_cell.dart';

class MSXJCFinanceCloudPowerListPage extends StatefulWidget {
  const MSXJCFinanceCloudPowerListPage({
    super.key,
    required this.interestCurrency,
  });

  final String? interestCurrency;

  @override
  State<MSXJCFinanceCloudPowerListPage> createState() => MSX_JCFinanceCloudPowerListPageState();
}

class MSX_JCFinanceCloudPowerListPageState extends State<MSXJCFinanceCloudPowerListPage> {
  
  //
  final _refreshController = RefreshController(initialRefresh: false);
  //
  final _repository = MSXFinanceRepository();
  // 等待加载数据
  bool _isWaitingLoad = true;
  // 新币挖矿数据源数组
  final List<MSXJCFinanceProductItem> _newCoinMineList = [];
  // 币种的配置信息
  late List<MSXCurrencyConfig?> _coinConfig = [];
  //
  late bool _hasNextPage = true;
  //
  late int _currentPage = 1;
   late List<MSXFinanceFilterItem> _selectedItemList = [];
  final TextEditingController _searchController  = TextEditingController();

  int get _itemCount {
    if (_newCoinMineList.isEmpty) {
      return 2;
    }
    return _isAll ? _newCoinMineList.length + 1 : _newCoinMineList.length;
  }

  bool get _isAll {
    return widget.interestCurrency == null;
  }

  @override
  void initState() {
    super.initState();
    _spotCoinList();
    _refreshData();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    _refreshController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _isWaitingLoad ? _shimmerWidget() : SmartRefresher(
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
          _refreshData(isRefresh: false);
        },
        controller: _refreshController,
        child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: _itemCount,
            itemBuilder: _itemBuilder,
        )
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0 && _isAll) {
      return Container(
        height: 36,
        margin: const EdgeInsets.only(top: 10),
        child: MSXFinanceSearchbarWidget(
          controller: _searchController,
          hintText: context.l10n().search_coin,
          isShowFilterDot: _selectedItemList.isNotEmpty,
          onTapFilter: () {
            _showCloudPowerFilter();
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

    if (_newCoinMineList.isEmpty) {
      final isSearch = _searchController.text.isEmpty ? false : true;
      return MSXEmptyDataWidget(
        prompt: isSearch == true ? context.l10n().finance_no_find_product : context.l10n().no_data,
      );
    }
    MSXJCFinanceProductItem item;
    if (_isAll) {
      item = _newCoinMineList[index - 1];
    } else {
      item = _newCoinMineList[index];
    }
    return MSXJCCloudPowerCell(
        index: index,
        top: 10,
        productItem: item,
        coinConfig: _coinConfig,
    );
  }

    /// 筛选条件
  void _showCloudPowerFilter() {
    MSXFinanceFilterDialog.showDialog(
      context,
      itemList: MSXFinanceFilterDialog.cloudePowerItemList(context),
      selectedItemList: _selectedItemList,
      confirmTap: (values) {
        _selectedItemList = values;
        if (values.isEmpty && _searchController.text.isEmpty) {
          _refreshData(isRefresh: true);
        } else {
          _filterQuery(currency: _searchController.text);
        }
      },
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCCloudPowerCellShimmer());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn()
    );
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }
    /// 筛选
  void _filterQuery({String? currency}) {
    // 仅显示可购
    bool? available;
    // 匹配我的资产
    bool? matchMyAssets;
    // 显示我已购买的
    bool? subscribed;

    for (var element in _selectedItemList) {
      if (element.type == MSXFinanceFilterItemType.onlyShowBuyable) {
        available = true;
      } else if (element.type == MSXFinanceFilterItemType.matchMyFund) {
        matchMyAssets = true;
      } else if (element.type == MSXFinanceFilterItemType.subscribedProduct) {
        subscribed = true;
      }
    }

    _repository.getFinanceProductList(
       categories: MSXJCFinanceCategoryType.HASH_RATE,
        interestCurrency: widget.interestCurrency,
      available: available,
      matchMyAssets: matchMyAssets,
      subscribed: subscribed,
      currency: currency?.trimRight().toLowerCase(),
      limit: 1000,
    ).then((value) {
      _finishLoad();
      setState(() {
        _newCoinMineList.clear();
        _newCoinMineList.addAll(value!.items!);
        _hasNextPage = value.hasNext ?? true;
        _isWaitingLoad = false;
      });
    });
  }

  // 云算力
  Future<void> _refreshData({bool isRefresh = true}) async {
    if (isRefresh) {
      _currentPage = 1;
    } else {
      _currentPage ++;
    }
    MSXLoading.show();
    _repository.getFinanceProductList(
      categories: MSXJCFinanceCategoryType.HASH_RATE,
      fromPage: _currentPage,
      interestCurrency: widget.interestCurrency,
    ).then((value) {
      MSXLoading.dismiss();
      _finishLoad();
      setState(() {
        if (_currentPage == 1) {
          _newCoinMineList.clear();
        }
        _newCoinMineList.addAll(value!.items ?? []);
        _hasNextPage = value.hasNext ?? true;
        _isWaitingLoad = false;
      });
    }).onError((error, stackTrace) {
      _finishLoad();
    });
  }

  /// 获取币种的配置列表
  void _spotCoinList() {
    MSXWalletRepository().getSpotCoinList(null).then((value) {
      if (value != null && value.isNotEmpty) {
        setState(() {
          _coinConfig = value;
        });
      }
    });
  }

}
