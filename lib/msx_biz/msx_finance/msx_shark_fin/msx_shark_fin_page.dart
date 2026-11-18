import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:async';

import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_extension/msx_shark_fin_product_extension.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_shark_fin_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_shark_fin_detail_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_shark_fin_history_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_advantages_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_coin_cell_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_expand_cell_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_expansion_tile.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_time_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFinanceSharkFinPage extends ConsumerStatefulWidget {
  const MSXFinanceSharkFinPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FinanceSharkFinPageState();
}

class MSX_FinanceSharkFinPageState extends ConsumerState<MSXFinanceSharkFinPage>
    with LifecycleAware, LifecycleMixin {
  final _refreshController = RefreshController();
  // 产品数据
  List<MSXFinanceProductGroup> _allListData = [];
  // 年化区间
  // MSXSharkApyRange? _apyRange;

  final _isOpenMap = <int, bool>{};

  // 是否需要刷新
  bool _needFetchData = false;
  late Timer _timer;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        // 更新数据
        if (_needFetchData) {
          _fetchData();
          _needFetchData = false;
        }
        break;
      case LifecycleEvent.invisible:
        _needFetchData = true;
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    // 在组件销毁时取消计时器
    _timer.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchData();
    // 创建一个30秒间隔的计时器
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _fetchData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().finance_sharkfin,
        actions: [
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: InkWell(
                  onTap: () {
                    context.push(MSXFinanceRouters.financeOrderPage);
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceIconRecord,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcATop),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0).copyWith(right: 16),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MSXPerformancePageRoute(
                          builder: (context) => const MSXFinanceFAQPage(
                              categoryType: MSXJCFinanceCategoryType.COMBO)),
                    );
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceIconHelp,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcATop),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
      backgroundColor: context.cvColors().bgFirst,
      body: SmartRefresher(
        controller: _refreshController,
        enablePullDown: true, // 启用下拉刷新
        enablePullUp: false, // 启用上拉加载更多
        onRefresh: _onRefresh, // 下拉刷新回调
        onLoading: _onLoadMore, // 上拉加载更多回调
        child: SafeArea(child: SingleChildScrollView(child: _body())),
      ),
    );
  }

  void _onRefresh() async {
    // 在这里执行下拉刷新的操作，比如请求新数据
    // 完成后，调用_refreshController.refreshCompleted()来结束刷新
    // 如果出现错误，可以使用_refreshController.refreshFailed()来标记失败
    _fetchData();
    await Future.delayed(const Duration(seconds: 1));
    _refreshController.refreshCompleted();
  }

  void _onLoadMore() async {
    // 在这里执行上拉加载更多的操作，比如请求更多数据
    // 完成后，调用_refreshController.loadComplete()来结束加载更多
    // 如果没有更多数据可加载，可以使用_refreshController.loadNoData()来标记没有更多数据
  }

  Widget _body() {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _headerWidget(),
          const SizedBox(height: 14),
          _timeWidget(),
          const SizedBox(height: 10),
          _coinListWidget(),
          const SizedBox(height: 14),
          _viewHistoryWidget(),
          const SizedBox(height: 24),
          Container(
            margin: const EdgeInsets.only(left: 16),
            alignment: Alignment.centerLeft,
            child: Text(context.l10n().finance_tese,
                style: context.h9().copyWith(
                    fontSize: 16,
                    color: context.cvColors().textFirst)),
          ),
          MSXSharkFinAdvantagesWidget(
              iconPath: MsximageAsset.assetSvgMsxFinanceSharkIndexCard0,
              title: context.l10n().finance_sharkTese1,
              subTitleList: [
                context.l10n().finance_sharkTese11,
                context.l10n().finance_sharkTese12
              ]),
          MSXSharkFinAdvantagesWidget(
              iconPath: MsximageAsset.assetSvgMsxFinanceSharkIndexCard1,
              title: context.l10n().finance_sharkTese2,
              subTitleList: [
                context.l10n().finance_sharkTese21,
                context.l10n().finance_sharkTese22
              ]),
          MSXSharkFinAdvantagesWidget(
              iconPath: MsximageAsset.assetSvgMsxFinanceSharkIndexCard2,
              title: context.l10n().finance_sharkTese3,
              subTitleList: [
                context.l10n().finance_sharkTese31,
                context.l10n().finance_sharkTese32
              ]),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _headerWidget() {
    return Container(
      // height: 110,
      margin: const EdgeInsets.only(left: 16, right: 16),
      padding: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: context.cvColors().bgStrokeTertiaryLine, width: 0.6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 30),
                Text(context.l10n().finance_sharkDesc,
                    style: context
                        .h2()
                        .copyWith(fontWeight: MSXFontWeightXT.medium, height: 1)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // _headerButton(title: '入门教程'),
                    // const SizedBox(width: 10),
                    InkWell(
                      onTap: () {
                        String lan = MSXAppInfoManager().getZendeskLang();
                        final url =
                            "https://jcwork.zendesk.com/hc/$lan/articles/31783419028633";
                        pushToWebView(url: url);
                      },
                      child: _headerButton(
                          title: context.l10n().finance_productDescribe),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
          // const Spacer(),
          SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceSharkLogo)),
        ],
      ),
    );
  }

  Widget _headerButton({
    required String title,
  }) {
    return Container(
      padding: const EdgeInsets.only(left: 6, right: 6),
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().bgButtonGray,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(title,
          style: context
              .h4()
              .copyWith(color: context.cvColors().textFirst)),
    );
  }

  Widget _timeWidget() {
    if (_allListData.isEmpty) {
      return Container();
    }
    String rightTitle = "";
    MSXFinanceProductGroup group = _allListData[0];
    MSXFinancialProduct product = group.allProducts.first;
    num time = product.subscribeEndTime;
    num startTime = product.subscribeStartTime;
    num endTime = product.subscribeEndTime;
    bool showProgress = product.status != MSXJCNewCoinMineType.WARMING;

    if (product.status == MSXJCNewCoinMineType.WARMING) {
      rightTitle = context.l10n().start_subscription; // "距申购开始";
      time = product.subscribeStartTime;
      // endTime = product.subscribeEndTime;
    } else if (product.status == MSXJCNewCoinMineType.SUBSCRIBING) {
      endTime = product.subscribeEndTime;
    } else if (product.status == MSXJCNewCoinMineType.PENDING) {
      // rightTitle = context.l10n().finance_subscribed; // "已申购";
    } else if (product.status == MSXJCNewCoinMineType.CLOSED) {
      rightTitle = "";
    }
    // if (kDebugMode) {
    //   rightTitle = product.status?.value ?? "--";
    // }
    // 新需求: 本期产品开始运行后，这个顶部区域就切换成下图显示下一期产品的开放时间和距申购开始的倒计时，
    // 开放时间显示一个预期的开放时间（本期产品开放时间+期限），同时开始倒计时（距申购开始）
    if (product.status == MSXJCNewCoinMineType.ONGOING) {
      final offsetTime = product.duration * 24 * 60 * 60 * 1000;
      startTime = product.subscribeStartTime + offsetTime;
      endTime = product.subscribeEndTime + offsetTime;
      rightTitle = context.l10n().start_subscription; // "距申购开始";
      time = startTime;
      showProgress = false;
      if (time.toInt().diffSecondsSinceNow() <= 0) {
        return Container();
      }
    }

    final format = DateFormat('MM-dd HH:mm');
    final start = DateTime.fromMillisecondsSinceEpoch(startTime.toInt());
    final end = DateTime.fromMillisecondsSinceEpoch(endTime.toInt());
    String dateText = "${format.format(start)} ~ ${format.format(end)}";

    // 当前申购进度
    final maxF = product.currencyPrecision.toInt();
    final totalSum = group.allProducts
        .map((e) => e.totalQuota.toDouble())
        .reduce((value, element) => value + element);
    final leftSum = group.allProducts
        .map((e) => e.subscribed)
        .reduce((value, element) => value + element);
    final leftText = leftSum.toDecimalString(scale: maxF);
    final rightText = totalSum.toDecimalString(scale: maxF);
    final progress = totalSum > 0 ? (leftSum / totalSum) : 0;
    final currency = product.currency.toUpperCase();
    // ignore: unused_local_variable
    final progressTitle = "$leftText/$rightText $currency";

    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().bgInputBoxBg,
        borderRadius: BorderRadius.circular(3),
      ),
      child: MSXSharkFinTimeWidget(
        countTime: time.toInt(),
        rightTitle: rightTitle,
        dateText: dateText,
        showProgress: showProgress,
        progress: progress,
        progressTitle: "", // 产品要求先隐藏
      ),
    );
  }

  Widget _coinListWidget() {
    return Column(
      children: List.generate(_allListData.length, (index) {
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
      }),
    );
  }

  Widget _coinItemWidget(int index, bool isSelected) {
    MSXFinanceProductGroup group = _allListData[index];
    MSXFinancialProduct product = group.allProducts.first;
    final format = DateFormat('yyyy-MM-dd');
    final end =
        DateTime.fromMillisecondsSinceEpoch(product.workEndTime.toInt());
    final endText = format.format(end);

    final logoUrl = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: product.interestCurrency)
        ?.logo;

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
      // onTap: (p0) {},
    );
  }

  Widget _expandListWidget(int index) {
    MSXFinanceProductGroup group = _allListData[index];
    final allProducts = group.allProducts;
    // final min = (_apyRange?.minApy ?? 0).decimal.scaleString(digits: 2);
    // final max = (_apyRange?.maxApy ?? 0).decimal.scaleString(digits: 2);
    // final apyRange = '$min%~$max%';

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
        final sideText = isUp
            ? context.l10n().finance_sharkNameCall
            : context.l10n().finance_sharkNamePut;
        final apyRange = product.getSharkFinApyRange();
        return MSXSharkFinExpandCellWidget(
          isUp: isUp,
          title: '$sideText $coin',
          value: apyRange,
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

  Widget _viewHistoryWidget() {
    return Container(
      margin: const EdgeInsets.only(left: 16),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MSXPerformancePageRoute(
                builder: (context) => const MSXSharkFinHistoryPage()),
          );
        },
        child: Text(
          '${context.l10n().finance_viewHistory} >',
          style: context.h4().copyWith(color: context.cvColors().main),
        ),
      ),
    );
  }
}

extension on MSX_FinanceSharkFinPageState {
  // 请求鲨鱼鳍产品
  void _fetchData() {
    MSXFinanceSharkFinRepository()
        .getProducts(status: MSXJCNewCoinMineType.PENDING.value)
        .then((value) {
      // ignore: invalid_use_of_protected_member
      setState(() {
        _allListData = value;
      });
    });
    // MSXFinanceSharkFinRepository().getApyRange().then((value) {
    //   setState(() {
    //     _apyRange = value;
    //   });
    // });
  }
}
