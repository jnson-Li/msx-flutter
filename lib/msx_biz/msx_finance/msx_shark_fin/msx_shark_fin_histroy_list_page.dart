import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:math';

import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_extension/msx_shark_fin_product_extension.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_empty_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_shark_fin_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_shark_fin_detail_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_coin_cell_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_expand_cell_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_expansion_tile.dart';

class MSXSharkFinHistoryListPage extends ConsumerStatefulWidget {
  const MSXSharkFinHistoryListPage({
    super.key,
    required this.status,
  });

  final MSXJCNewCoinMineType status;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_SharkFinHistoryListPageState();
}

class MSX_SharkFinHistoryListPageState extends ConsumerState<MSXSharkFinHistoryListPage> {
  final _refreshController = RefreshController(initialRefresh: false);
  // 产品数据
  List<MSXFinanceProductGroup> _allListData = [];
  bool _isLoadingAllData = false;
  final _isOpenMap = <int, bool>{};

  // 是否查看更多
  bool _isShowMore = false;

  @override
  void initState() {
    super.initState();
    _isLoadingAllData = true;
    _fetchData();
  }

  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
      // appBar: AppBar(
      //   title: const Text("Title"),
      // ),
      backgroundColor: context.cvColors().bgFirst,
      body: SmartRefresher(
        controller: _refreshController,
        enablePullDown: true, // 启用下拉刷新
        enablePullUp: false, // 启用上拉加载更多
        onRefresh: _onRefresh, // 下拉刷新回调
        onLoading: _onLoadMore, // 上拉加载更多回调
        child: _body(),
      ),
    );
  }

  Widget _body() {
    if (_allListData.isEmpty && _isLoadingAllData == false) {
      return _emptyWidget();
    }
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            _listWidget(),
            _moreWidget(),
          ],
        ),
      ),
    );
  }

  Widget _emptyWidget() {
    return MSXFinanceEmptyWidget(
      top: 0,
      isCenter: true,
      prompt: context.l10n().finance_no_find_product,
    );
  }

  void _onRefresh() async {
    // 在这里执行下拉刷新的操作，比如请求新数据
    // 完成后，调用_refreshController.refreshCompleted()来结束刷新
    // 如果出现错误，可以使用_refreshController.refreshFailed()来标记失败
    _fetchData();
    await Future.delayed(const Duration(seconds: 1));
    _refreshController.refreshCompleted();
    setState(() {
      _isShowMore = false;
    });
  }

  void _onLoadMore() async {
    // 在这里执行上拉加载更多的操作，比如请求更多数据
    // 完成后，调用_refreshController.loadComplete()来结束加载更多
    // 如果没有更多数据可加载，可以使用_refreshController.loadNoData()来标记没有更多数据
  }

  Widget _listWidget() {
    var section = _allListData.length;
    // 已结束默认展示4组
    if (widget.status == MSXJCNewCoinMineType.CLOSED && _isShowMore == false) {
      section = min(section, 4);
    }

    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      itemCount: section,
      itemBuilder: (context, index) {
        // return Column(
        //   children: [
        //     _coinItemWidget(index),
        //     _expandListWidget(index),
        //   ],
        // );
        final isExpand = _isOpenMap[index] ?? true;

        return MSXSharkFinExpansionTile(
          isExpanded: isExpand,
          header: _coinItemWidget(index, isExpand),
          children: [_expandListWidget(index)],
          onExpansionChanged: (p0) {
            setState(() {
              _isOpenMap[index] = p0;
            });
          },
        );
      },
    );
  }

  Widget _moreWidget() {
    // 默认不开启上拉
    var showMore = false;
    if (widget.status == MSXJCNewCoinMineType.CLOSED && _isShowMore == false && _allListData.length > 4) {
      showMore = true;
    }
    if (!showMore) {
      return Container();
    }
    return Offstage(
      offstage: !showMore,
      child: InkWell(
        onTap: () {
          setState(() {
            _isShowMore = true;
          });
        },
        child: Container(
          padding: const EdgeInsets.only(top: 10, bottom: 20),
          alignment: Alignment.center,
          child: Text(
            context.l10n().see_more,
            style: context.h8().copyWith(color: context.cvColors().main),
          ),
        ),
      ),
    );
  }

  Widget _coinItemWidget(int index, bool isSelected) {
    MSXFinanceProductGroup group = _allListData[index];
    MSXFinancialProduct product = group.allProducts.first;
    final format = DateFormat('yyyy-MM-dd');
    final end = DateTime.fromMillisecondsSinceEpoch(product.workEndTime.toInt());
    final endText = format.format(end);
    final logoUrl = MSXCurrencyConfigRepository().getCurrencyConfig(currency: product.interestCurrency)?.logo;

    return MSXSharkFinCoinCellWidget(
      height: 66,
      index: 0,
      iconPath: logoUrl,
      title: group.groupTag.toUpperCase(),
      value: endText,
      titleDetail: '${product.duration}${context.l10n().day}',
      valueDetail: context.l10n().futures_ending_time,
      isSelected: isSelected,
      showArrow: true,
    );
  }

  Widget _expandListWidget(int index) {
    MSXFinanceProductGroup group = _allListData[index];
    final allProducts = group.allProducts;

    return ListView.builder(
      shrinkWrap: true,
      itemCount: allProducts.length,
      scrollDirection: Axis.vertical,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemBuilder: (context, index) {
        MSXFinancialProduct product = allProducts[index];
        final coin = product.target.toUpperCase();
        final isUp = product.optionSide == "CALL";
        final sideText = isUp ? context.l10n().finance_sharkNameCall : context.l10n().finance_sharkNamePut;
        final dayText = '${product.duration}D';
        final format = DateFormat('yyyyMMdd');
        final date = DateTime.fromMillisecondsSinceEpoch(product.workStartTime.toInt());
        final dateText = format.format(date);

        final min = product.baseApy.decimal.scaleString(digits: 2);
        final max = product.maxApy.decimal.scaleString(digits: 2);
        final apyRangeText = product.status == MSXJCNewCoinMineType.CLOSED ? product.getFinalApyText() : '$min%~$max%';

        return MSXSharkFinExpandCellWidget(
          isUp: isUp,
          title: '${sideText}_${coin}_${dayText}_$dateText',
          value: apyRangeText,
          onTap: () {
            Navigator.push(
              context,
              MSXPerformancePageRoute(
                  builder: (context) => MSXFinanceSharkFinDetailPage(
                        product: product,
                        productList: allProducts,
                      )),
            );
          },
        );
      },
    );
  }
}

extension on MSX_SharkFinHistoryListPageState {
  // 请求鲨鱼鳍产品
  void _fetchData() {
    MSXFinanceSharkFinRepository().getProducts(status: widget.status.value).then((value) {
      _isLoadingAllData = false;
      _updateListData(value);
    });
  }

  void _updateListData(List<MSXFinanceProductGroup> data) {
    List<MSXFinanceProductGroup> resList = [];
    resList = data;
    /* 需求调整： 
      运行中是显示所有未到期的产品，
      已结束的产品应该是默认显示4个结算时间的所有产品，点击“查看更多”多展示8个结算时间（总共就是12个结算时间）的所有产品
    */
    // 注释手动分组的逻辑, 由接口分组
    // for (var group in data) {
    //   // 按产品结束时间倒序
    //   final list = group.allProducts.sorted((a, b) => b.workEndTime.compareTo(a.workEndTime));
    //   MSXFinancialProduct? last;
    //   List<MSXFinancialProduct> pList = [];
    //   // 结束时间相同的放到一组
    //   for (int i = 0; i < list.length; i++) {
    //     var e = list[i];
    //     if (e.workEndTime == last?.workEndTime) {
    //       pList.add(e);
    //     } else {
    //       if (pList.isNotEmpty) {
    //         final financialProducts = pList;
    //         final productCollections = [MSXProductCollection(category: e.category, financialProducts: financialProducts)];
    //         final g = MSXFinanceProductGroup(groupTag: e.currency, productCollections: productCollections);
    //         resList.add(g);
    //         pList = [];
    //       }
    //       pList.add(e);
    //     }

    //     if (i == list.length - 1 && pList.isNotEmpty) {
    //       final financialProducts = pList;
    //       final productCollections = [MSXProductCollection(category: e.category, financialProducts: financialProducts)];
    //       final g = MSXFinanceProductGroup(groupTag: e.currency, productCollections: productCollections);
    //       resList.add(g);
    //       pList = [];
    //     }
    //     last = e;
    //   }
    // }

    // ignore: invalid_use_of_protected_member
    setState(() {
      _allListData = resList;
    });
  }
}
