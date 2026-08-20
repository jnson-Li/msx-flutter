import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_dapp_search_page.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_error_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_model/dapp_type_model.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_dapp_banner.dart';


class MSXWeb3DappPageNew extends StatefulWidget {
  const MSXWeb3DappPageNew({super.key});

  @override
  State<MSXWeb3DappPageNew> createState() => MSX_Web3DappPageNewState();
}

class MSX_Web3DappPageNewState extends MSXWalletBaseState<MSXWeb3DappPageNew, DappController>  with TickerProviderStateMixin {
  final testDAppUrl = "https://metamask.github.io/test-dapp/";
  final testDAppUrl2 = "https://opensea.io/";
  final testDAppUrl3 = "https://app.1inch.io/#/1/simple/swap/1:ETH";
  final testDappUrl4 = "https://pancakeswap.finance/";


  TabController? _tabController;
  // bool _isInitializing = false; // 新增标志位

  @override
  bool get wantKeepAlive => true;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: "DApp",
      backIconShow: false,
      titleWidget: null,
    );
  }


  @override
  void onReady() {
    super.onReady();
    initAllDataView();
  }

  Future initAllDataView({bool needLoading = false}) async{

    var netResponse =  await controller.getAllTabData(context,needLoading: needLoading);

    controller.currentTabIndex.value = netResponse.isEmpty ? 0 : 1;

    _tabController = TabController(
        length: controller.dappTabListNew.length,
        vsync: this,
        initialIndex: controller.currentTabIndex.value);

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
        netResponse:  controller.dappTabListNew,needLoading: needLoading);

  }


  @override
  Widget buildBody(BuildContext context) {
    return  Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 20, right: 20),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(18),
            ),
            height: 36,
            child: Row(
              children: [
                SvgPicture.asset(
                  MsximageAsset.assetSvgMsxThirdIcThirdPaySeach,
                  colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                ).extStyle(margin: const EdgeInsets.fromLTRB(12, 10, 8, 10)),
                Text(
                  context.l10n().web3_dapp_search_placeholder,
                  style: context.font16().copyWith(color: context.cvColors().textDisable),
                )
              ],
            ),
          ).onTap(() {
            context.push(MSXWeb3WalletsRouters.web3WalletDAppSearch,
                extra: {MSXWeb3WalletsRouters.SELECT_TAB_INDEX: controller.currentTabIndex.value,});
          }),
        ),

        Padding(
          padding: const EdgeInsets.only(left: 20, right: 20),
          child: GestureDetector(
            onTap: () async{
              //这个逻辑应该没用了
              // controller.fetchDappInfo();
            },
            child: Text(
              context.l10n().dapp_recommond,
              style: context.font20()
                  .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight600),
            ).extStyle(margin: const EdgeInsets.only(top: 16)),
          ),
        ),
        //
        Obx(() {
          return _buildLevelOneWidget();
        }),
      ],
    );
  }



  //tab的不同状态
  Widget _buildLevelOneWidget() {
    if (controller.isTypeErrorNew.value) {
      return Expanded(
          child: Container(
            child:  MSXCommonListErrorWidget(
              onClick: () async{
                await initAllDataView(needLoading: true);
              },
            ),
          )
      ) ;
    } else if (controller.isTypeEmptyNew.value) {
      return Expanded(
          child: SmartRefresher(
        controller: controller.levelOneRefreshControllerNew,
        enablePullUp: false,
        enablePullDown: true,
        onRefresh: () async {
          await initAllDataView();
        },
        child: MSXCommonListEmptyWidget(
          emptyContent: "",
          emptyTitle: "",
        ),
      ));
    } else {
      return Expanded(child:(controller.dappTabListNew.isEmpty || _tabController == null)
          ? MSXCommonListEmptyWidget(
        emptyContent:  "",
        emptyTitle: "",
      )
          : _buildLevelOneListView(),
      );
    }
  }

  //tab的item
  Widget _buildTabItem(DappTypeModelData model, bool isSelected, bool isLast){
    return Tab(
      child: AnimatedContainer(
        duration: Duration(milliseconds: 100),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        margin: EdgeInsets.only(right: isLast ? 0 : 10),
        decoration: isSelected? BoxDecoration(
          color: context.cvColors().bgInput,
          borderRadius: BorderRadius.circular(4),
        ) : null ,
        child: Text(
          model.name ?? '',
          style: context.font12().copyWith(
              color: isSelected
                  ? context.cvColors().textFirst
                  : context.cvColors().textThird,
            fontWeight: FontWeight.w500
          ),
        ),
      ),
    );
  }

  //tab的
  Widget _buildLevelOneListView() {
    return Column(
      children: [
        Container(
            padding: const EdgeInsets.only(top: 10),
            child: TabBar(
                controller: _tabController,
                isScrollable: true,
                indicator: BoxDecoration(),
                labelPadding: EdgeInsets.symmetric(horizontal: 1),
                tabs: List.generate(controller.dappTabListNew.length, (index) {
                  return Obx(() {
                    return _buildTabItem(
                      controller.dappTabListNew[index],
                      index == controller.currentTabIndex.value,
                      index == controller.dappTabListNew.length - 1,
                    );
                  });
                }))),
        Expanded(
            child: IndexedStack(
          index: controller.currentTabIndex.value,
          children: List.generate(controller.dappTabListNew.length, (index) {
            return SmartRefresher(
              controller: controller.listRefreshController[index],
              enablePullDown: true,
              enablePullUp: false,
              onRefresh: () async {
                 controller.getEachListItem(context,
                    selectTabIndex: index,
                    netResponse:  controller.dappTabListNew,
                    isPullRefresh: true);
              },
              child: _buildLevelTwoWidget()

              // ListView.builder(
              //   itemCount: controller.dappListNew.length,
              //   itemBuilder: (_, index) => _buildRowItem(controller.dappListNew[index], index: index),
              // )
            );
          }),
        )),
      ],
    );
  }

  Widget _buildLevelTwoWidget() {
    switch (controller.loadState.value) {
      case MSXLoadState.empty:
        return MSXCommonListEmptyWidget(
          emptyContent: controller.is60DayEmpty.value ? context.l10n().recent_emtpy_content : "",
          emptyTitle: "",
        );
      case MSXLoadState.error:
        return MSXCommonListErrorWidget(onClick: () {
          controller.getEachListItem(context,
              selectTabIndex: controller.currentTabIndex.value,
              netResponse: controller.dappTabListNew,
              needLoading: true);
        });
      case MSXLoadState.loading:
      case MSXLoadState.success:
      case MSXLoadState.loadingMore:
        return Padding(
          padding: const EdgeInsets.only(left: 20, right: 20),
          child: ListView.builder(
            itemCount: controller.dappListNew.length,
            itemBuilder: (_, index) => _buildRowItem(controller.dappListNew[index], index: index),
          ),
        );
    }
  }

  //列表的item
  Widget _buildRowItem(DappTypleListModel model, {required int index}) {
    return Container(
      padding: EdgeInsets.only(top: 10, bottom: 10),
      margin: EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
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
          SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  model.name ?? "",
                  style: context
                      .font16()
                      .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight500),
                ),
                const SizedBox(
                  width: 2,
                ),
                Text(model.intro ?? "",
                    style: context
                        .font11()
                        .copyWith(color: context.cvColors().textThird, fontWeight: MSXUIConstants.fontWeight400))
              ],
            ),
          )
        ],
      ).onTap(() {
        var chain = MSXWeb3AccountService.ins.getCurrentChain();
        var entity = DappModel(url: model.url ?? "", name: model.name ?? "", icon: model.logo ?? "");

        controller.saveDappDBNew(context,model: model);
        controller.openDapp(context, dAppModel: entity, chainInfo: chain,connectType: index == 0 ? MSXOpenDappType.hotlist.value : MSXOpenDappType.recommended.value);
      }),
    );
  }


  @override
  DappController createController() {
    return DappController();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _tabController = null;
    controller.levelOneRefreshControllerNew.dispose();
    for (var controller in controller.listRefreshController) {
      controller.dispose();
    }
    super.dispose();
  }
}
