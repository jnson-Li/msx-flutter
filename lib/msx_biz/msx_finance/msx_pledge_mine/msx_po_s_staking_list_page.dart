import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_searchbar_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_po_s_staking_cell.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';

class MSXJCPoSStakingListPage extends StatefulWidget {
  const MSXJCPoSStakingListPage({super.key});

  @override
  State<MSXJCPoSStakingListPage> createState() => MSX_JCPoSStakingListPageState();
}

class MSX_JCPoSStakingListPageState extends State<MSXJCPoSStakingListPage> {
  //
  RefreshController? _refreshController;
  //
  final TextEditingController _searchController = TextEditingController();
  //
  ScrollController? _controller;
  //
  MSXFinanceRepository? _repository;
  // 等待加载数据
  late bool _isWaitingLoad = true;

  //
  late bool _hasNextPage = true;

  //
  late int _currentPage = 1;

  // PoS质押
  final List<MSXJCFinanceProductItem> _posStakingModels = [];

  // 筛选的选择条件
  late List<MSXFinanceFilterItem> _selectedItemList = [];
  int get _itemCount {
    if (_posStakingModels.isEmpty) {
      return 2;
    }
    return _posStakingModels.length + 1;
  }

  void _initData() {
    _refreshController = RefreshController(initialRefresh: false);
    _controller = ScrollController(keepScrollOffset: false);
    _repository = MSXFinanceRepository();
  }

  @override
  void initState() {
    super.initState();
    _initData();
    _refreshData();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    _refreshController?.dispose();
    _searchController.dispose();
    _controller?.dispose();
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
          child: _isWaitingLoad ? _shimmerWidget() : Stack(
            children: [
              SmartRefresher(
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
                  controller: _refreshController!,
                  child: ListView.builder(
                      padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
                      controller: _controller, //不加个控制器，搜索的时候会顶上去
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _itemCount,
                      itemBuilder: _itemBuilder
                  )
              ),
              MSXJCBackToTopWidget(controller: _controller!,),
            ],
          ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return Container(
        height: 36,
        margin: const EdgeInsets.only(top: 10,bottom: 10),
        child: MSXFinanceSearchbarWidget(
          controller: _searchController,
          hintText: context.l10n().search_coin,
          isShowFilterDot: _selectedItemList.isNotEmpty,
          onTapFilter: () {
            _showFilterCriteria();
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

    if (_posStakingModels.isEmpty) {
      final isSearch = _searchController.text.isEmpty ? false : true;
      return MSXEmptyDataWidget(
        prompt: isSearch == true ? context.l10n().finance_no_find_product : context.l10n().no_data,
      );
    }

    MSXJCFinanceProductItem? productItem = _posStakingModels[index - 1];
    final config = MSXCurrencyConfigRepository().getCurrencyConfig(
        currency: productItem.firstProductsItem?.currency ?? '');
    return InkWell(
      child: MSXJCPoSStakingCell(
        title: productItem.currencyUpperCase,
        value: productItem.poSStakingCellValue,
        iconPath: config?.logo ?? '',
      ),
      onTap: () {
        if (MSXUserInfoManager().isLogin() == false) {
          pushToLogin();
        } else {
          final financialProducts = productItem.productCollections?.first.financialProducts;
          final item = financialProducts?.first;
          final path = MSXFinanceRouters.posStakingDetail(currency: item?.currency ?? "");
          context.push(path);
        }
      },
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCPoSStakingCellShimmer());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }

  _finishLoad() {
    if (_refreshController!.isLoading) {
      _refreshController!.loadComplete();
    }
    if (_refreshController!.isRefresh) {
      _refreshController!.refreshCompleted();
    }
  }

  /// 筛选条件
  void _showFilterCriteria() {
    MSXFinanceFilterDialog.showDialog(
      context,
      itemList: MSXFinanceFilterDialog.pledgeItemList(context),
      selectedItemList: _selectedItemList,
      confirmTap: (values) {
        setState(() {
          _selectedItemList = values;
        });
        final currency = _searchController.text;
        if (values.isEmpty && currency.isNullOrEmpty) {
          _refreshData(isRefresh: true);
        } else {
          _filterQuery(currency: currency);
        }
      },
    );
  }

  // POS质押
  Future<void> _refreshData({bool isRefresh = true}) async {
    if (isRefresh) {
      _currentPage = 1;
    } else {
      _currentPage++;
    }
    _selectedItemList.clear();
    _repository!.getFinanceProductList(
      categories: MSXJCFinanceCategoryType.STAKING,
      financeProductType: MSXJCFinanceProductType.POS_STAKING,
      fromPage: _currentPage,
    )
        .then((value) {
      _finishLoad();
      setState(() {
        if (_currentPage == 1) {
          _posStakingModels.clear();
        }
        _posStakingModels.addAll(value!.items!);
        _hasNextPage = value.hasNext ?? true;
        _isWaitingLoad = false;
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
    bool? referYearSort;
    for (var element in _selectedItemList) {
      if (element.type == MSXFinanceFilterItemType.onlyShowBuyable) {
        available = true;
      } else if (element.type == MSXFinanceFilterItemType.matchMyFund) {
        matchMyAssets = true;
      } else if (element.type == MSXFinanceFilterItemType.referYearSort) {
        referYearSort = true;
      }
    }

    _repository!.getFinanceProductList(
      categories: MSXJCFinanceCategoryType.STAKING,
      financeProductType: MSXJCFinanceProductType.POS_STAKING,
      available: available,
      matchMyAssets: matchMyAssets,
      currency: currency?.trimRight().toLowerCase(),
      limit: 1000,
    ).then((value) {
      _finishLoad();
      if (referYearSort == true) {
        _referYearSort(
          items: value!.items,
          hasNextPage: value.hasNext ?? true,
        );
      } else {
        setState(() {
          _posStakingModels.clear();
          _posStakingModels.addAll(value!.items!);
          _hasNextPage = value.hasNext ?? true;
          _isWaitingLoad = false;
        });
      }
    });
  }

  // 参考年化排序（从高到低）
  void _referYearSort({
    List<MSXJCFinanceProductItem>? items,
    required bool hasNextPage,
  }) {
    final List<MSXJCFinanceProductItem> models = items!;
    models.sort((aModel, bModel) {
      List<MSXJCFinancialProductsItem?>? aFinancialProducts =
          aModel.productCollections?.first.financialProducts;
      MSXJCFinancialProductsItem? aProductsItem =
          _getMaxAnnualizedModel(financialProducts: aFinancialProducts);
      double aAnnualized =
          aProductsItem?.apyList?.first?.annualized?.toDouble() ?? 0;

      List<MSXJCFinancialProductsItem?>? bFinancialProducts =
          bModel.productCollections?.first.financialProducts;
      MSXJCFinancialProductsItem? bProductsItem =
          _getMaxAnnualizedModel(financialProducts: bFinancialProducts);
      double bAnnualized =
          bProductsItem?.apyList?.first?.annualized?.toDouble() ?? 0;

      if (aAnnualized == bAnnualized) {
        num aApyListLength = aFinancialProducts?.length ?? 0;
        num bApyListLength = bFinancialProducts?.length ?? 0;
        return bApyListLength.compareTo(aApyListLength);
      }
      return bAnnualized.compareTo(aAnnualized);
    });
    setState(() {
      _posStakingModels.clear();
      _posStakingModels.addAll(models);
      _hasNextPage = hasNextPage;
      _isWaitingLoad = false;
    });
  }

  MSXJCFinancialProductsItem? _getMaxAnnualizedModel(
      {List<MSXJCFinancialProductsItem?>? financialProducts}) {
    if (financialProducts == null) {
      return null;
    }
    MSXJCFinancialProductsItem? maxItem = financialProducts.first;
    for (int index = 1; index < financialProducts.length; index++) {
      MSXJCFinancialProductsItem? thisItem = financialProducts[index];
      double maxAnnualized =
          maxItem?.apyList?.first?.annualized?.toDouble() ?? 0;
      double thisAnnualized =
          thisItem?.apyList?.first?.annualized?.toDouble() ?? 0;
      if (thisAnnualized > maxAnnualized) {
        maxItem = thisItem;
      }
    }
    return maxItem;
  }
}
