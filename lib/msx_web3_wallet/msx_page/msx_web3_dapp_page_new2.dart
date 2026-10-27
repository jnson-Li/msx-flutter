import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_error_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_router/msx_route_navigator.dart';
import 'package:msx/msx_widgets/msx_web3_jc_custom_indicator.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_model/dapp_type_model.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_dapp_has_collect_model.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_dapp_banner.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_loading_widget.dart';

enum MSXTabType{
  hot, //热门
  recommend, // 推荐
  collect; //我的收藏

}

// ui重构的 dapp
class MSXWeb3DappPageNew2 extends StatefulWidget {
  const MSXWeb3DappPageNew2({super.key});

  @override
  State<MSXWeb3DappPageNew2> createState() => MSX_Web3DappPageNew2State();
}

class MSX_Web3DappPageNew2State
    extends MSXWalletBaseState<MSXWeb3DappPageNew2, DappController>
    with TickerProviderStateMixin {
  // final testDAppUrl = "https://metamask.github.io/test-dapp/";
  // final testDAppUrl2 = "https://opensea.io/";
  // final testDAppUrl3 = "https://app.1inch.io/#/1/simple/swap/1:ETH";
  // final testDappUrl4 = "https://pancakeswap.finance/";


  TabController? _tabController;

  late TabController mainTabController;
  late TabController mySubTabController;

  @override
  bool get wantKeepAlive => true;

  @override
  void onInit(){
    super.onInit();
    mainTabController = TabController(length: 3, vsync: this,initialIndex: 0);
    mySubTabController = TabController(length: 2, vsync: this,initialIndex: 0);
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return const MSXJCAppBar(
      title: "DApp",
      backIconShow: false,
      titleWidget: null,
    );
  }

  @override
  void onReady() {
    super.onReady();
    controller.myTabList.clear();
    controller.myTabList.add(context.l10n().recent_used);
    controller.myTabList.add(context.l10n().my_collect);
    initAllDataView();
  }

  Future initAllDataView({bool needLoading = false, isRefresh = false}) async {

    // controller.getHotListData();

    // var netResponse = await controller.getAllTabData(
    //     context, needLoading: needLoading);
    await Future.wait([
      controller.getHotListData(isRefresh: isRefresh),
      controller.getAllTabData(context, needLoading: needLoading)
    ]);

    // controller.currentTabIndex.value = netResponse.isEmpty ? 0 : 1;

    _tabController = TabController(
        length: controller.dappTabListNew.length,
        vsync: this,
        initialIndex: 0);

    _tabController?.addListener(() {
      if (_tabController!.index != controller.currentTabIndex.value) {
        controller.currentTabIndex.value = _tabController!.index;

        controller.getEachListItem(context,
            selectTabIndex: controller.currentTabIndex.value,
            netResponse: controller.dappTabListNew,
            needLoading: true);
      }
    });

    controller.getEachListItem(context,
        selectTabIndex: controller.currentTabIndex.value,
        netResponse: controller.dappTabListNew, needLoading: needLoading);
  }


  @override
  Widget buildBody(BuildContext context) {
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: context
                    .cvColors()
                    .bgSecond,
                borderRadius: BorderRadius.circular(18),
              ),
              height: 36,
              child: Row(
                children: [
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxThirdIcThirdPaySeach,
                    colorFilter: ColorFilter.mode(context
                        .cvColors()
                        .iconFillColor, BlendMode.srcATop),
                    width: MSXUIConstants.px_16,
                    height: MSXUIConstants.px_16,
                  ).extStyle(margin: const EdgeInsets.fromLTRB(12, 10, 8, 10)),
                  Text(
                    context
                        .l10n()
                        .web3_dapp_search_placeholder,
                    style: context.font16().copyWith(color: context
                        .cvColors()
                        .textDisable),
                  )
                ],
              ),
            ).onTap(() {
              context.push(MSXWeb3WalletsRouters.web3WalletDAppSearch,
                  extra: {
                    MSXWeb3WalletsRouters.SELECT_TAB_INDEX: controller
                        .currentTabIndex.value,
                  });
            }),
          ),

          Obx(() {
            if(controller.dappBannerList.isEmpty){
              return const SizedBox();
            }
            return MSXDappBanner(
              imageUrls: controller.dappBannerList.map((banner) =>
              banner.img ?? '').toList(),
              // height: 150,
              onImageTap: (index) {
                var clickUrl = controller.dappBannerList[index].url;
                if (controller.dappBannerList[index].endTime != null &&
                    controller.dappBannerList[index].endTime! >=
                        DateTime.now().millisecondsSinceEpoch) {
                  if(clickUrl != null){
                    if (clickUrl.startsWith("http") ||
                        clickUrl.startsWith("https")) {
                      pushToWebView(url: clickUrl);
                    } else {
                      MSXRouteNavigator.pushWithUri(clickUrl);
                    }
                  }
                }else{
                  XCMToast.error(context.l10n().link_time_out);
                }
              },
            );
          }),
          _buildMainTabWidget(),
        ],
      );

  }


  Widget _buildMainTabWidget() {
      return Expanded(
        child: Column(
          children: [
            // 热门、推荐、我的
            _buildMainTabBar(),
            Container(
              height: 0.5,
              color: context
                  .cvColors()
                  .divideSecondLine,
            ),
            // 主Tab内容
            Obx((){
              return Expanded(
                child: IndexedStack(
                  index: controller.mainTabIndex.value,
                  children: [
                    // 热门Tab
                    _buildHotTab(),
                    // 推荐Tab
                    _buildLevelOneWidget(),
                    // 我的Tab
                    _buildMyTab(),
                  ],
                ),
              );
            }),
          ],
        ),
      );
  }

// 主Tab
  Widget _buildMainTabBar() {
    return Obx((){
      return Container(
        padding: const EdgeInsets.only(top: 10),
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.only(left: 16),
          child: TabBar(
            controller: mainTabController,
            dividerHeight: 0,
            tabAlignment: TabAlignment.start,
            isScrollable: true,
            indicatorWeight: 2,
            padding: EdgeInsets.zero,
            labelPadding: const EdgeInsets.symmetric(horizontal: 10),
            indicator: MSXWeb3JCCustomIndicator(
              radius: 4,
            ),
            onTap: (index) {
              controller.mainTabIndex.value = index;
              if (index == 2) {
                controller.initMyTabData();
              }
            },
            tabs: [
              Tab(child: Text(context.l10n().wallet_select_coin_hot, style: _getTabTextStyle(0))),
              Tab(child: Text(context.l10n().dapp_recommond, style: _getTabTextStyle(1))),
              Tab(child: Text(context.l10n().my, style: _getTabTextStyle(2))),
            ],
          ),
        ),
      );
    });
  }

  TextStyle _getTabTextStyle(int tabIndex) {
    final isSelected = tabIndex == controller.mainTabIndex.value;
    return context.font16().copyWith(
      color: isSelected
          ? context.cvColors().textFirst
          : context.cvColors().textThird,
      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w600,
    );
  }


// 热门Tab内容
  Widget _buildHotTab() {
    return Obx((){
      return _buildHotContent();
    });
  }

  //热门

  Widget _buildLoader() {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 30),
      child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                context.l10n().refresh_loading,
                style: context
                    .font12()
                    .copyWith(color: context.cvColors().textThird),
              ),
              const SizedBox(
                width: 5,
              ),
              MSXWeb3LoadingWidget(),
            ],
          )),
    );
  }

  Widget _buildLoadingView() {
    return const Center(child: SizedBox());
  }

  Widget _buildLoadMorePrompt() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
          child: Text(context.l10n().pull_up_load_more,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textThird))),
    );
  }


  Widget _buildListView() {
    Offset? _startOffset;
    Offset? _endOffset;
    return Listener(
      onPointerDown: (event) {
        _startOffset = event.position;
      },
      onPointerUp: (event) {
        _endOffset = event.position;

        if (_startOffset != null && _endOffset != null) {
          final double totalDelta = _endOffset!.dy - _startOffset!.dy;

          if (totalDelta < -100) {
            controller.getHotListData(isLoadMore:true,lastId: controller.hotLastId.value);
          }
        }

        _startOffset = null;
        _endOffset = null;
      },
      child: SmartRefresher(
          controller: controller.hotRefreshController,
        enablePullUp: false,
        onRefresh: () async {
          await controller.getHotListData(isRefresh:true);
          controller.hotRefreshController.refreshCompleted();
          controller.getBannerList();
        },
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    if (index >= controller.dappHotListHasCollect.length) {
                      return controller.loading.value
                          ? _buildLoader()
                          : _buildLoadMorePrompt();
                    }

                    return _buildRowItem(
                      controller.dappHotListHasCollect[index],
                      index: index,
                      tabType: MSXTabType.hot,
                    );
                  },
                  childCount: controller.hotHasMore.value
                      ? controller.dappHotListHasCollect.length + 1
                      : controller.dappHotListHasCollect.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildHotContent() {
    switch (controller.hotLoadState.value) {
      case MSXLoadState2.loading:
        MSXLoading.show();
        return _buildLoadingView();
      case MSXLoadState2.empty:
        MSXLoading.dismiss();
        return const Center(
          child: MSXCommonListEmptyWidget(emptyContent: "", emptyTitle: "")
        );
      case MSXLoadState2.error:
        MSXLoading.dismiss();
        return Center(
          child: MSXCommonListErrorWidget(onClick: () {
            controller.hotLastId.value = 0;
            controller.getHotListData(showLoading: true,isRefresh: true);
          }),
        );
      case MSXLoadState2.refresh:
      case MSXLoadState2.loadFail:
      case MSXLoadState2.success:
      case MSXLoadState2.loadingMore:
        MSXLoading.dismiss();
        return _buildListView();
    }
  }


  Widget _buildLevelOneWidget() {
    if (controller.isTypeErrorNew.value) {
      return Center(
        child:  MSXCommonListErrorWidget(
          onClick: () async{
            await initAllDataView(needLoading: true);
          },
        ),
      ) ;
    } else if (controller.isTypeEmptyNew.value) {
      return SmartRefresher(
        controller: controller.levelOneRefreshControllerNew,
        enablePullUp: false,
        enablePullDown: true,
        onRefresh: () async {
          await initAllDataView();
        },
        child: const MSXCommonListEmptyWidget(
          emptyContent: "",
          emptyTitle: "",
        ),
      );
    } else {
      return
      (controller.dappTabListNew.isEmpty || _tabController == null) ? const Center(
        child: MSXCommonListEmptyWidget(
          emptyContent:  "",
          emptyTitle: "",
        ),
      ) : _buildRecommendTab();

    }
  }


  Widget _buildRecommendTab() {
    // if (controller.dappTabListNew.isEmpty || _tabController == null) {
    //   return  MSXCommonListEmptyWidget(emptyContent: "", emptyTitle: "");
    // }
    return Column(
      children: [
        // 推荐页面的二级Tab
        Container(
          padding: const EdgeInsets.only(top: 10),
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicator: const BoxDecoration(),
            labelPadding: const EdgeInsets.symmetric(horizontal: 1),
            padding: const EdgeInsets.only(left: 16, right: 16),
            indicatorPadding: EdgeInsets.zero,
            onTap: (index) {
              controller.currentTabIndex.value = index;
            },
            tabs: List.generate(controller.dappTabListNew.length, (index) {
              return _buildTabItem(
                controller.dappTabListNew[index],
                index == controller.currentTabIndex.value,
                index == controller.dappTabListNew.length - 1,
              );
            }),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: controller.currentTabIndex.value,
            children: List.generate(controller.dappTabListNew.length, (index) {
              return buildRecommendLevelTwoWidget(index);
            }),
          ),
        ),
      ],
    );
  }

// 我的Tab内容
  Widget _buildMyTab() {
    return Obx((){
      if(controller.myTabList.isEmpty){
        return const SizedBox();
      }
      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 我的页面的二级Tab
          Container(
            padding: const EdgeInsets.only(top: 10),
            child: TabBar(
              controller: mySubTabController,
              isScrollable: true,
              indicator: const BoxDecoration(),
              labelPadding: const EdgeInsets.symmetric(horizontal: 1),
              padding: const EdgeInsets.only(left: 16, right: 16),
              indicatorPadding: EdgeInsets.zero,
              onTap: (index) {
                controller.mySubTabIndex.value = index;
              },
              tabs: List.generate(controller.myTabList.length, (index) {
                return Obx(() {
                  return _buildMyTabItem(
                    controller.myTabList[index],
                    index == controller.mySubTabIndex.value,
                    index == controller.myTabList.length - 1,
                  );
                });
              }),

            ),
          ),
          Expanded(
            child: IndexedStack(
              index: controller.mySubTabIndex.value,
              children: [
                // 最近使用
                _buildRecentDapps(),
                // 我的收藏
                _buildCollectDapps(),
              ],
            ),
          ),
        ],
      );
    });
  }


// 最近使用列表
  Widget _buildRecentDapps() {
    return Obx(() {
      if (controller.recentDapps.isEmpty) {
        return Container(
          width: double.infinity,
          child: MSXCommonListEmptyWidget(
            emptyContent: context.l10n().with_out_recent_used,
            emptyTitle: "",
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(left: 20, right: 20),
        child: ListView.builder(
          itemCount: controller.recentDapps.length,
          itemBuilder: (_, index) =>
              _buildRecentScanRowItem(controller.recentDapps[index]),
        ),
      )
      ;
    });
  }

// 我的收藏列表
  Widget _buildCollectDapps() {
    return Obx(() {
      if (controller.collectDapps.isEmpty) {
        return Container(
          width: double.infinity,
          child: MSXCommonListEmptyWidget(
            emptyContent: context.l10n().with_out_collect,
            emptyTitle: "",
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(left: 20, right: 20),
        child: ListView.builder(
          itemCount: controller.collectDapps.length,
          itemBuilder: (_, index) => _buildRowItem(
              controller.collectDapps[index],
              index: index,
              tabType: MSXTabType.collect),
        ),
      );
    });
  }

// TabItem组件保持不变
  Widget _buildTabItem(DappTypeModelData model, bool isSelected, bool isLast) {
    return Tab(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        margin: EdgeInsets.only(right: isLast ? 0 : 10),
        decoration: isSelected ? BoxDecoration(
          color: context
              .cvColors()
              .bgInput,
          borderRadius: BorderRadius.circular(100),
        ) : null,
        child: Text(
          model.name ?? '',
          style: context.font12().copyWith(
            color: isSelected
                ? context.cvColors().textFirst
                : context.cvColors().textThird,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildMyTabItem(String name, bool isSelected, bool isLast) {
    return Tab(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: isSelected ? BoxDecoration(
          color: context
              .cvColors()
              .bgInput,
          borderRadius: BorderRadius.circular(100),
        ) : null,
        child: Text(
          name,
          style: context.font12().copyWith(
            color: isSelected
                ? context.cvColors().textFirst
                : context.cvColors().textThird,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

// 热门/推荐/我的收藏列表item  tabType 0 是热门，1是推荐，2是我的收藏
  Widget _buildRowItem(MSXDappHasCollectModel model,{required int index,required MSXTabType tabType}) {
    return Container(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
              child: Row(
                children: [
                  MSXRoundedNetworkImage(
                    context: context,
                    imageUrl: model.logo,
                    width: 40,
                    height: 40,
                    borderRadius: 12,
                    errorWidget: Image.asset(
                      MsximageAsset.assetPngMsxWeb3DappEmptyIcon,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                    placeholder: Image.asset(
                      MsximageAsset.assetPngMsxWeb3DappEmptyIcon,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                    hasBorder: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          model.name ?? "",
                          style: context.font16().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: MSXUIConstants.fontWeight500,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Visibility(
                          visible: tabType != MSXTabType.collect,
                            child: Text(
                              model.intro ?? "",
                              style: context.font11().copyWith(
                                color: context
                                    .cvColors()
                                    .textThird,
                                fontWeight: MSXUIConstants.fontWeight400,
                              ),
                            )
                        )
                        ,
                      ],
                    ),
                  ),
                ],
              )
          ),
          Obx((){
            return InkWell(
              onTap: () async{
                if(model.hasCollect == true){
                  model.hasCollect.value = false;
                  await controller.unCollectDapp(model).then((value){
                    if(value){
                      XCMToast.success(context.l10n().canceled_successfully);
                    }else{
                      XCMToast.success(context.l10n().cancel_failed);
                    }

                  });
                }else{
                  model.hasCollect.value = true;
                  await controller.collectDapp(model).then((value){
                    if(value){
                      XCMToast.success(context.l10n().collect_success);
                    }else{
                      XCMToast.success(context.l10n().collect_fail);
                    }
                  });
                }
                //tab 切换刷新热门
                await controller.setHasCollectListItem(controller.dappHotListNew,viewList: controller.dappHotListHasCollect);
                //tab 切换刷新推荐
                await controller.setHasCollectListItem(controller.dappListNew,viewList: controller.dappListHasCollect);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10,horizontal: 10),
                child: SvgPicture.asset(
                  context.asset(model.hasCollect.value ? MsximageAsset.assetSvgMsxWeb3CollectImg : MsximageAsset.assetSvgMsxWeb3UnCollectImg,noDark: true),
                ),
              )
            );
          })
        ],
      ).onTap(() {
        var chain = MSXWeb3AccountService.ins.getCurrentChain();
        var entity = DappModel(
          url: model.url ?? "",
          name: model.name ?? "",
          icon: model.logo ?? "",
        );


        if(tabType == MSXTabType.collect){ //我的收藏

         var myCollectModel= controller.collectDapps.firstWhere(
                (dapp) => dapp.id == model.id,
          );

          var saveModel = DappTypleListModel(
              id: myCollectModel.id,
              chainId: myCollectModel.chainId,
              name: myCollectModel.name,
              url: myCollectModel.url,
              intro: myCollectModel.intro,
              logo: myCollectModel.logo);

          controller.saveDappDBNew(context, model: saveModel);
        }else if(tabType == MSXTabType.recommend){
          controller.saveDappDBNew(context, model: controller.dappListNew[index]);
        }else {
          controller.saveDappDBNew(context, model: controller.dappHotListNew[index]);
        }
        var openType = "";
        if(tabType == MSXTabType.hot){
          openType = MSXOpenDappType.hotlist.value;
        }else if(tabType == MSXTabType.recommend){
          openType = MSXOpenDappType.recommended.value;
        }else{
          openType = MSXOpenDappType.manual_input.value;
        }
        controller.openDapp(context, dAppModel: entity, chainInfo: chain,connectType: openType);
      }),
    );
  }

  //最近浏览过的列表
  Widget _buildRecentScanRowItem(DappTypleListModel model) {
    return  Container(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
              child: Row(
                children: [
                  MSXRoundedNetworkImage(
                    context: context,
                    imageUrl: model.logo,
                    width: 40,
                    height: 40,
                    borderRadius: 12,
                    errorWidget: Image.asset(
                      MsximageAsset.assetPngMsxWeb3DappEmptyIcon,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                    placeholder: Image.asset(
                      MsximageAsset.assetPngMsxWeb3DappEmptyIcon,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                    hasBorder: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      model.name ?? "",
                      style: context.font16().copyWith(
                        color: context
                            .cvColors()
                            .textFirst,
                        fontWeight: MSXUIConstants.fontWeight500,
                      ),
                    ),
                  ),
                ],
              )
          ),
        ],
      ).onTap(() {
        var chain = MSXWeb3AccountService.ins.getCurrentChain();
        var entity = DappModel(
          url: model.url ?? "",
          name: model.name ?? "",
          icon: model.logo ?? "",
        );

        controller.saveDappDBNew(context, model: model);
        controller.openDapp(context, dAppModel: entity, chainInfo: chain,connectType: MSXOpenDappType.manual_input.value);
      }),
    );
  }


  //推荐下面的列表
  Widget buildRecommendLevelTwoWidget(int index) {
    switch (controller.recommendLoadState.value) {
      case MSXLoadState.empty:
        return const Center(
          child: MSXCommonListEmptyWidget(
            emptyContent: "",
            emptyTitle: "",
          ),
        );
      case MSXLoadState.error:
        return Center(
          child: MSXCommonListErrorWidget(onClick: () {
            controller.getEachListItem(context,
                selectTabIndex: controller.currentTabIndex.value,
                netResponse: controller.dappTabListNew,
                needLoading: true);
            controller.getBannerList();
          }),
        );
      // case MSXLoadState.loading:
      //   return Center(child: CircularProgressIndicator());
      default:
        return SmartRefresher(
          controller: controller.recommendListRefreshController[index],
          enablePullDown: true,
          enablePullUp: false,
          onRefresh: () async {
            controller.getEachListItem(
              context,
              selectTabIndex: controller.currentTabIndex.value,
              netResponse: controller.dappTabListNew,
              isPullRefresh: true,
            );
            controller.getBannerList();
          },
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) => _buildRowItem(
                      controller.dappListHasCollect[index],
                      index: index,
                      tabType: MSXTabType.recommend,
                    ),
                    childCount: controller.dappListNew.length,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }


  @override
  DappController createController() {
    return DappController();
  }

  @override
  void dispose() {
    mainTabController.dispose();
    mySubTabController.dispose();
    _tabController?.dispose();
    _tabController = null;
    controller.levelOneRefreshControllerNew.dispose();



    for (var controller in controller.listRefreshController) {
      controller.dispose();
    }
    for (var controller in controller.recommendListRefreshController) {
      controller.dispose();
    }

    controller.hotRefreshController.dispose();
    controller.hotEmptyRefreshController.dispose();
    // controller.dappRefreshController.dispose();
    super.dispose();
  }
}
