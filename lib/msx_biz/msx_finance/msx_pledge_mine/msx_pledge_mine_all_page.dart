import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_searchbar_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_new_coin_mine_cell.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_po_s_staking_cell.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';

class MSXJCPledgeMineAllPage extends StatefulWidget {
  const MSXJCPledgeMineAllPage({
    super.key,
    required this.currencyConvertMap,
    required this.moreOnTap,
  });

  // 币种转换
  final Map? currencyConvertMap;
  // 点击更多
  final Function(int) moreOnTap;

  @override
  State<MSXJCPledgeMineAllPage> createState() => MSX_JCPledgeMineAllPageState();
}

class MSX_JCPledgeMineAllPageState extends State<MSXJCPledgeMineAllPage> {

  // 刷新
  RefreshController? _refreshController;
  // 搜索
  TextEditingController? _searchController;
  // 网络请求
  MSXFinanceRepository? _repository;
  // 等待加载数据
  late bool _isWaitingLoad = true;

  // 新币挖矿
  final List<MSXJCFinanceProductItem> _launchPoolModels = [];

  // PoS质押
  final List<MSXJCFinanceProductItem> _posStakingModels = [];
  // 是否有下一页
  late bool _hasNextPage = true;
  // 当前页
  late int _currentPage = 1;
  // 筛选的选择条件
  late List<MSXFinanceFilterItem> _selectedItemList = [];

  void _initData() {
    _refreshController = RefreshController(initialRefresh: false);
    _searchController = TextEditingController();
    _repository = MSXFinanceRepository();
  }

  @override
  void initState() {
    super.initState();
    _initData();
    _refreshController?.loadNoData();
    _refreshData();
  }

  @override
  void dispose() {
    super.dispose();
    _refreshController?.dispose();
    _searchController?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _bodyWidget();
  }

  Widget _bodyWidget() {
    final isSearch = _searchController!.text.isEmpty ? false : true;
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: MSXKeepAliveWrapper(
          child: _isWaitingLoad ? _shimmerWidget() : SmartRefresher(
              enablePullUp: _hasNextPage,
              enablePullDown: true,
              onRefresh: () {
                _refreshData(isRefresh: true);
              },
              onLoading: () {
                _refreshData(isRefresh: false);
              },
              controller: _refreshController!,
              child: ListView(
                children: [
                  _viewForHeader(
                      title: context.l10n().jc_new_coin_mine,
                      moreOnTap: () {
                        widget.moreOnTap(1);
                      }
                  ),
                  _launchPoolModels.isEmpty ? const MSXEmptyDataWidget(bottom: 120,) : _newCoinMineGroup(),
                  _poSStakingViewForHeader(),
                  _posStakingModels.isEmpty ? MSXEmptyDataWidget(
                    prompt: isSearch == true ? context.l10n().finance_no_find_product : context.l10n().no_data,
                    bottom: 120,
                  ) : _poSStakingGroup(),
                  const SizedBox(height: 400,),
                ],
              ),
          )
      ),
    );
  }

  // 新币挖矿的分组
  Widget _newCoinMineGroup() {
    return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _launchPoolModels.length,
        padding: const EdgeInsets.only(bottom: 0.0),
        itemBuilder: (context, index) {
          return MSXJCNewCoinMineCell(
            item: _launchPoolModels[index],
            currencyConvertMap: widget.currencyConvertMap,
          );
        }
    );
  }

  // POS 质押的头部
  Widget _poSStakingViewForHeader() {
    return Column(
      children: [
        _viewForHeader(
            title: context.l10n().jc_po_s_staking,
            moreOnTap: () {
              widget.moreOnTap(2);
            }
        ),
        Container(
          height: 36,
          margin: const EdgeInsets.only(bottom: 16),
          child: MSXFinanceSearchbarWidget(
            controller: _searchController!,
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
        )
      ],
    );
  }

  // Pos质押的分组
  Widget _poSStakingGroup() {
    return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _posStakingModels.length,
        padding: const EdgeInsets.only(bottom: 0.0),
        itemBuilder: (context, index) {
          final productItem = _posStakingModels[index];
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
    );
  }

  Widget _viewForHeader({
    required String title,
    GestureTapCallback? moreOnTap,
  }) {
    return Container(
      height: 44,
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: context.h2().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
            ),
          ),
          moreOnTap != null ? InkWell(
            onTap: moreOnTap,
            child: Text(
              context.l10n().flutter_more,
              style: context.h3().copyWith(
                color: context.cvColors().main,
                fontWeight: FontWeight.w400,
                height: 1,
              ),
            ),
          ) : const SizedBox(),
        ],
      ),
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCNewCoinMineCellShimmer());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn()
    );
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
        final currency = _searchController?.text;
        if (values.isEmpty && currency.isNullOrEmpty) {
          _refreshData(isRefresh: true);
        } else {
          _filterQuery(currency: currency);
        }
      },
    );
  }

  //MARK: ---------- 网络请求的 ----------
  void _refreshData({bool isRefresh = true}) {
    if (isRefresh) {
      _currentPage = 1;
      _selectedItemList.clear();
      _searchController!.text = "";
    } else {
      _currentPage++;
    }
    _selectedItemList.clear();
    List<Future> futures = [];
    if (isRefresh) {
      futures = [
        _financeLaunchPoolList(),
        _financePoSStakingList(),
      ];
    } else {
      futures = [
        _financePoSStakingList(),
      ];
    }
    Future.wait(futures).whenComplete(() {
      _refreshController!.refreshCompleted(resetFooterState: false);
    });
  }

  // 新币挖矿
  Future<void> _financeLaunchPoolList() async {
    _repository!.getFinanceProductList(
        categories: MSXJCFinanceCategoryType.STAKING,
        financeProductType: MSXJCFinanceProductType.LAUNCH_POOL,
        limit: 2
    ).then((value) {
      setState(() {
        _launchPoolModels.clear();
        _launchPoolModels.addAll(value!.items!);
      });
    });
  }

  // POS质押
  Future<void> _financePoSStakingList() async {
    _repository!.getFinanceProductList(
      categories: MSXJCFinanceCategoryType.STAKING,
      financeProductType: MSXJCFinanceProductType.POS_STAKING,
      fromPage: _currentPage,
    ).then((value) {
      setState(() {
        if (_currentPage == 1) {
          _posStakingModels.clear();
        }
        _posStakingModels.addAll(value!.items!);
        _hasNextPage = value.hasNext ?? true;
        _isWaitingLoad = false;
      });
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
      List<MSXJCFinancialProductsItem?>? aFinancialProducts = aModel.productCollections?.first.financialProducts;
      MSXJCFinancialProductsItem? aProductsItem = _getMaxAnnualizedModel(financialProducts: aFinancialProducts);
      double aAnnualized = aProductsItem?.apyList?.first?.annualized?.toDouble() ?? 0;

      List<MSXJCFinancialProductsItem?>? bFinancialProducts = bModel.productCollections?.first.financialProducts;
      MSXJCFinancialProductsItem? bProductsItem = _getMaxAnnualizedModel(financialProducts: bFinancialProducts);
      double bAnnualized = bProductsItem?.apyList?.first?.annualized?.toDouble() ?? 0;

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

  MSXJCFinancialProductsItem? _getMaxAnnualizedModel({
    List<MSXJCFinancialProductsItem?>? financialProducts
  }) {
    if (financialProducts == null) {
      return null;
    }
    MSXJCFinancialProductsItem? maxItem = financialProducts.first;
    for (int index = 1; index < financialProducts.length; index++) {
      MSXJCFinancialProductsItem? thisItem = financialProducts[index];
      double maxAnnualized = maxItem?.apyList?.first?.annualized?.toDouble() ?? 0;
      double thisAnnualized = thisItem?.apyList?.first?.annualized?.toDouble() ?? 0;
      if (thisAnnualized > maxAnnualized) {
        maxItem = thisItem;
      }
    }
    return maxItem;
  }

}
