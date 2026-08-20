import 'package:auto_size_text/auto_size_text.dart';
import 'package:flick_video_player/flick_video_player.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:video_player/video_player.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_play_guid_urls.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog_new.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_searchbar_new_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_searchbar_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_overview_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_coin_item_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_coin_list_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_expanded_list_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_provider.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_recommend_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_search_filter_tool.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFinanceOverviewPageNew extends ConsumerStatefulWidget {
  const MSXFinanceOverviewPageNew({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceOverviewPageNewState();
}

class MSX_FinanceOverviewPageNewState extends ConsumerState<MSXFinanceOverviewPageNew> {
  final double _searchBarHeight = 70 + 4; //搜索框高+下间距
  final _searchPinKey = GlobalKey();
  final _searchController = TextEditingController();
  // 推荐产品数据
  List<MSXFinanceProductGroup> _recommendListData = [];
  // 全部产品数据
  List<MSXFinanceProductGroup> _allListData = [];
  List<MSXFinanceProductGroup> _searchListData = [];
  bool _isLoadingAllData = false;
  // 是否匹配我的资产
  bool? _isMatchMyAssets;
  // 是否是显示可够
  bool? _isAvailable;
  // 全部产品选中下标状态
  final _coinIndexProVider = StateProvider<int?>((ref) => null);
  // 控制器
  final _controller = ScrollController(keepScrollOffset: false);
  final _refreshController = RefreshController();

  /// 请求列表接口数据
  void _fetchList() {
    // 现货币种配置列表
    MSXWalletRepository().getSpotCoinList(null).then((value) {
      if (value != null && value.isNotEmpty) {
        ref.read(coinConfigListProvider.notifier).state = value;
      }
    });
    // 获取所有币种折算价格
    MSXFinanceRepository().getCurrencyConvert().then((value) {
      ref.read(currencyConvertMapProvider.notifier).state = value;
      setState(() {});
    });

    // 查询是否不是新用户
    MSXFinanceOverviewRepository().isNotNewUser().then((value) {
      ref.read(isNotNewUserProvider.notifier).update((state) => value);
    });

    // 推荐没有数据,不显示改模块
    List<Future> futures = [_loadRecommendData(), _loadAllProductData()];
    Future.wait(futures).whenComplete(() {
      setState(() {
        _isLoadingAllData = false;
      });
    });
  }

  Future _loadRecommendData() async {
    // 推荐接口数据
    final value = await MSXFinanceOverviewRepository().recommendProducts(category: MSXJCFinanceCategoryType.SAVING.value);
    setState(() {
      _recommendListData = value;
    });
  }

  Future _loadAllProductData() async {
    // 搜索列表接口数据
    final value = await MSXFinanceOverviewRepository()
        .allProducts(category: MSXJCFinanceCategoryType.SAVING.name, matchMyAssets: _isMatchMyAssets,available: _isAvailable);
    setState(() {
      _allListData = value;
      _refreshSearchListData();
    });
  }

  void _onRefresh() async {
    // 在这里执行下拉刷新的操作，比如请求新数据
    // 完成后，调用_refreshController.refreshCompleted()来结束刷新
    // 如果出现错误，可以使用_refreshController.refreshFailed()来标记失败
    _fetchList();
    await Future.delayed(const Duration(seconds: 1));
    _refreshController.refreshCompleted();
  }

  void _onLoadMore() async {
    // 在这里执行上拉加载更多的操作，比如请求更多数据
    // 完成后，调用_refreshController.loadComplete()来结束加载更多
    // 如果没有更多数据可加载，可以使用_refreshController.loadNoData()来标记没有更多数据
  }

  void _refreshSearchListData() {
    final searchText = _searchController.text;
    List<MSXFinanceProductGroup> list = [];

    if (searchText.isNotEmpty && _allListData.isNotEmpty) {
      list = _allListData.where((e) {
        final coinText = e.groupTag.toUpperCase();
        bool flag = coinText.contains(searchText.toUpperCase());
        return flag;
      }).toList();
    } else {
      list = _allListData;
    }
    // 筛选数据
    final filterList = ref.read(financeFilterListProvider);
    list = MSXFinanceSearchFilterTool.filterProductGroupList(groupList: list, filterList: filterList);

    setState(() {
      _searchListData = list;
    });
  }

  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
    flickManager?.dispose();
    Future(() {
      kGlobalRef.read(financeSearchTextProvider.notifier).update((state) => '');
      kGlobalRef.read(financeFilterListProvider.notifier).update((state) => []);
    });
  }

  FlickManager initPlayManager() {
    return FlickManager(
      videoPlayerController: VideoPlayerController.networkUrl(
        Uri.parse(getStakeLanguagePlayUrl()),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _isLoadingAllData = true;
    _fetchList();
    _searchController.addListener(() {
      ref.read(financeSearchTextProvider.notifier).update((state) => _searchController.text);
      _refreshSearchListData();
    });
  }

  @override
  Widget build(BuildContext context) {
    // 监听筛选项
    ref.listen(financeFilterListProvider, (previous, next) {
      _refreshSearchListData();
      // 匹配我的资产, 刷新接口数据
      final isMatch = MSXFinanceSearchFilterTool.isMatchMyAssets(next);

      final isMatchAvailable = MSXFinanceSearchFilterTool.isMatchAvailable(next);
      if (isMatch) {
        if (_isMatchMyAssets == null) {
          _isMatchMyAssets = true;
          // _fetchList();
        }
      } else {
        if (_isMatchMyAssets == true) {
          _isMatchMyAssets = null;
          // _fetchList();
        }
      }

      if (isMatchAvailable) {
        if (_isAvailable == null) {
          _isAvailable = true;
          // _fetchList();
        }
      } else {
        if (_isAvailable == true) {
          _isAvailable = null;
          // _fetchList();
        }
      }

      _fetchList();

    });
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().finance_management,
        actions: [
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: InkWell(
                  onTap: () {
                    if (MSXUserInfoManager().isLogin() == false) {
                      pushToLogin();
                      return;
                    }
                    context.push(MSXFinanceRouters.financeOrderPage);
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceTaskSquareNew,
                    colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0).copyWith(right: 16),
                child: InkWell(
                  onTap: () {
                    context.push(MSXFinanceRouters.financeFAQPage);
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceQuestionMarkNew,
                    colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        onPanDown: (_) {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: Stack(
          children: [
            SmartRefresher(
              controller: _refreshController,
              enablePullDown: true, // 启用下拉刷新
              enablePullUp: false, // 启用上拉加载更多
              onRefresh: _onRefresh, // 下拉刷新回调
              onLoading: _onLoadMore, // 上拉加载更多回调
              child: _isLoadingAllData ? _shimmerWidget() : _body(),
            ),
            MSXJCBackToTopWidget(controller: _controller),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    return CustomScrollView(
      controller: _controller,
      slivers: [
        SliverToBoxAdapter(
            child: Column(
          children: [
            //_productsWidget(),
            //_recommendWidget(),
            const SizedBox(height: 16,),
            _topBannerWidget(),
            const SizedBox(height: 32,),
            Container(
              margin: const EdgeInsets.only(left: 16, bottom: 12),
              alignment: Alignment.centerLeft,
              child: Text(context.l10n().finance_all_product,
                  style: context.h9().copyWith(fontSize: 16, color: context.cvColors().textFirst)),
            ),
            Container(
              key: _searchPinKey,
            ),
          ],
        )),
        SliverPersistentHeader(
          pinned: true,
          delegate: MSXStickyWidgetDelegate(
            child: PreferredSize(
              preferredSize: Size.fromHeight(_searchBarHeight),
              child: MSXFinanceSearchbarNewWidget(
                controller: _searchController,
                hintText: context.l10n().search_coin,
                isShowFilterDot: ref.read(financeFilterListProvider).isNotEmpty,
                onTap: () {
                  if (_searchPinKey.currentContext != null) {
                    Scrollable.ensureVisible(_searchPinKey.currentContext!);
                  }
                },
                onTapFilter: () {
                  MSXFinanceFilterDialog.showDialog(
                    context,
                    itemList: MSXFinanceFilterDialog.overviewItemList(context),
                    selectedItemList: ref.read(financeFilterListProvider),
                    confirmTap: (p0) {
                      ref.read(financeFilterListProvider.notifier).update((state) => p0);
                    },
                  );
                },
                choiceCallback: (){
                  MSXFinanceFilterDialogNew.showDialog(
                    context,
                    itemList: MSXFinanceFilterDialogNew.savingsItemList(context),
                    selectedItemList: ref.read(financeFilterListProvider),
                    confirmTap: (p0) {
                      ref.read(financeFilterListProvider.notifier).update((state) => p0);
                    },
                      singleCallback: (item){}
                  );
                },
                dateTypeCallback: (){
                  MSXFinanceFilterDialogNew.showDialog(
                    context,
                    singleSelect: true,
                    itemList: MSXFinanceFilterDialogNew.dateTypeItemList(context),
                    selectedItemList: ref.read(financeFilterListProvider),
                    confirmTap: (p0) {
                      ref.read(financeFilterListProvider.notifier).update((state) => p0);
                    },
                      singleCallback: (item){
                        ref.read(financeFilterListProvider.notifier).update((state) => item);
                      }
                  );
                },
              ),
            ),
          ),
        ),
        _searchListWidget(),
        SliverLayoutBuilder(
          builder: (p0, p1) {
            final count = _searchListData.length;
            final listHeight = (56 + 10) * count;
            final fillHeight =
                MSXJCScreenUtil.get().screenHeight - MSXJCScreenUtil.get().appBarHeight - listHeight - _searchBarHeight;
            if (_isLoadingAllData || fillHeight <= 0) {
              return SliverToBoxAdapter(child: Container());
            }
            return SliverToBoxAdapter(
              child: Container(
                height: fillHeight,
                // color: Colors.red.shade100,
              ),
            );
          },
        ),
      ],
    );
  }

  // 加载中列表
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 20; i++) {
      list.add(const MSXFinanceCoinItemShimmer(height: 56));
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn()
    );
  }

  // 理财产品
  Widget _productsWidget() {
    final titles = [
      context.l10n().finance_saving,
      context.l10n().jc_pledge_mine,
      context.l10n().finance_hash_rate,
      context.l10n().finance_sharkfin,
    ];
    final itemCount = titles.length;
    // const itemWidth = 104;
    // final crossAxisSpacing = (MediaQuery.of(context).size.width - 16 * 2 - itemWidth * itemCount) / (itemCount - 1);
    const crossAxisSpacing = 10.0;
    final itemWidth = (MediaQuery.of(context).size.width - 16 * 2 - crossAxisSpacing * (itemCount - 1)) / itemCount;
    final icons = ["finance_icon_lcb.svg", "finance_icon_zywk.svg", "finance_icon_ysl.svg", "finance_icon_syq.svg"];
    return GridView.builder(
      shrinkWrap: true,
      itemCount: titles.length,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: itemCount,
        mainAxisSpacing: 0,
        crossAxisSpacing: crossAxisSpacing,
        childAspectRatio: itemWidth / 68,
      ),
      itemBuilder: (context, index) {
        return InkWell(
          onTap: () {
            if (index == 0) {
              context.push(MSXFinanceRouters.financeSavingPage);
            }
            if (index == 1) {
              context.push(MSXFinanceRouters.financePledgePage);
            }
            if (index == 2) {
              context.push(MSXFinanceRouters.financeCloudPage);
            }
            if (index == 3) {
              context.push(MSXFinanceRouters.financeSharkFinPage);
            }
          },
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.cvColors().bgInputBoxBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(context.asset("assets/finance/${icons[index]}")),
                const SizedBox(height: 4),
                Text(
                  titles[index],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 专属推荐
  Widget _recommendWidget() {
    if (_recommendListData.isEmpty) {
      return Container(height: 16);
    }
    return MSXFinanceRecommendWidget(title: context.l10n().finance_special_recommend, listData: _recommendListData);
  }

  // 搜索列表
  Widget _searchListWidget() {
    return MSXFinanceCoinListWidget(
      isLoading: _isLoadingAllData,
      expandedChild: _expandedListWidget(),
      listData: _searchListData,
      onTapIndex: (p0) {
        ref.read(_coinIndexProVider.notifier).update((state) => p0);
      },
    );
  }

  Widget _expandedListWidget() {
    return Consumer(
      builder: (context, ref, child) {
        final index = ref.watch(_coinIndexProVider) ?? 0;
        final m = _searchListData.elementAt(index);
        return MSXFinanceExpandedListWidget(productGroup: m);
      },
    );
  }

  // 顶部banner
  FlickManager? flickManager;
  Widget _topBannerWidget() {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return Container(
      width: kJCScreenUtil.screenWidth - 32,
      height: 100,
      padding: const EdgeInsets.only(bottom: 1, right: 6, left: 16),
      margin: const EdgeInsets.only(top: 8, right: 16, left: 16, bottom: 8),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: context.cvColors().bgStrokeTertiaryLine, width: 0.6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: kJCScreenUtil.screenWidth - 175,
                child: AutoSizeText(
                    context.l10n().finance_management_benefit, //
                    maxLines: 2,
                    style: context.size16Color1D1D1F().copyWith(
                      height: 1,
                      fontWeight: FontWeight.w600,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )),
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      final lan = mapToZendeskLang(
                          MSXAppInfoManager().appInfo?.lang ?? 'en');
                      // final url =
                      //     "https://jcwork.zendesk.com/hc/$lan/articles/31782903707289";
                      final url =
                      MSXZendeskHelper.getZendeskPathUrlWith(
                          MSXZendeskHelper.managerMoneyProduct);
                      pushToWebView(url: url);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.only(
                          left: 6, right: 6, top: 2, bottom: 2),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgThird,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                          context
                              .l10n()
                              .finance_product_introduction, // "产品介绍",
                          style: context.h4().copyWith(
                                height: 1,
                                color: context.cvColors().textFirst,
                              ),
                          strutStyle: const StrutStyle(
                            forceStrutHeight: true,
                          )),
                    ),
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  //暂时去掉视频
                  Visibility(
                      visible: false,
                      child: InkWell(
                        onTap: () async {
                          flickManager = initPlayManager();
                          flickManager?.flickControlManager
                              ?.play()
                              .then((value) {
                            showVideoGuid();
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.only(
                              left: 6, right: 6, top: 2, bottom: 2),
                          decoration: BoxDecoration(
                            color: context.cvColors().bgThird,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child:
                              Text(context.l10n().finance_video_guid, // "产品介绍",
                                  style: context.h4().copyWith(
                                        height: 1,
                                        color: context
                                            .cvColors()
                                            .textFirst,
                                      ),
                                  strutStyle: const StrutStyle(
                                    forceStrutHeight: true,
                                  )),
                        ),
                      )),
                ],
              ),
            ],
          ),
          Container(
            height: double.infinity,
            alignment: Alignment.bottomCenter,
            child: SvgPicture.asset(
                  isDark
                      ? MsximageAsset.assetSvgMsxFinancePosImageNewDark
                      : MsximageAsset.assetSvgMsxFinancePosImageNew,
              width: 110,
              height: 89,
            ),
          )
        ],
      ),
    );
  }

  showVideoGuid() {
    showBasicDialog(
        barrierDismissible: false,
        context: context,
        customContent: SizedBox(
          height: 228,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "JC ${context.l10n().jc_pledge_mine}",
                    style: context.h1(),
                  ),
                  InkWell(
                    onTap: () {
                      flickManager?.flickControlManager?.pause();
                      context.pop();
                    },
                    child: Image(
                      image: AssetImage(
                          context.asset(MsximageAsset.assetPngMsxIconsClosePopup)),
                      width: 18,
                      height: 18,
                    ),
                  )
                ],
              ),
              const SizedBox(
                height: 20,
              ),
              SizedBox(
                width: 310,
                height: 180,
                child: FlickVideoPlayer(
                  flickManager: flickManager!,
                  flickVideoWithControls: const FlickVideoWithControls(
                    videoFit: BoxFit.contain,
                    // closedCaptionTextStyle: TextStyle(fontSize: 8),
                    controls: FlickPortraitControls(),
                  ),
                  flickVideoWithControlsFullscreen:
                  const FlickVideoWithControls(
                    videoFit: BoxFit.contain,
                    controls: FlickLandscapeControls(),
                  ),
                ),
              )
            ],
          ),
        ));
  }
}
