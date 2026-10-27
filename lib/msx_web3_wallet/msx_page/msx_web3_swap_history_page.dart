import 'package:flutter/foundation.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_history_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_swap_detail_entity.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_render_img_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap/msx_web3_swap_history_change_chain_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap/msx_web3_swap_history_item_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';

class MSXWeb3SwapHistoryPage extends StatefulWidget {
  const MSXWeb3SwapHistoryPage({super.key});

  @override
  State<MSXWeb3SwapHistoryPage> createState() => MSX_Web3SwapHistoryPageState();
}

class MSX_Web3SwapHistoryPageState
    extends MSXWalletBaseState<MSXWeb3SwapHistoryPage, MSXWeb3SwapHistoryController>
    with TickerProviderStateMixin {
  late RefreshController _refreshController;
  late RefreshController _emptyRefreshController;

  RxList<Web3SwapDetailEntity> historyList = <Web3SwapDetailEntity>[].obs;
  RxString chainLogUrl = MsximageAsset.assetSvgMsxWalletsWeb3SwapEarthIcon.obs;

  @override
  void onInit() {
    _refreshController = RefreshController(initialRefresh: false);
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().deal_record,
      actions: buildAppBarWidgets(),
      backIconShow: true,
      titleWidget: null,
    );
  }

  @override
  void onReady() {
    super.onReady();

    controller.requestData(context, showLoading: true, isRefresh: true);
  }

  List<Widget> buildAppBarWidgets() {
    List<Widget> appBarWidgetList = [];
    Widget moreWidget = InkWell(
        onTap: () {
          showChangeChainDialog();
        },
        child: Obx(() {
          return MSXRenderImgWidget(
              imgPath: chainLogUrl.value,
              width: 26,
              height: 26);
        }));

    Widget widget = Row(
      children: [
        moreWidget,
        const SizedBox(width: 16),
      ],
    );

    appBarWidgetList.add(widget);
    return appBarWidgetList;
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx(() {
      return _buildContent();
    });
  }

  Widget _buildContent() {
    swapHistoryLog('HasMore ${controller.hasMore.value}');

    if (controller.loadState.value == MSXLoadState2.empty) {
      _emptyRefreshController = RefreshController();
      return _emptyItem(_emptyRefreshController);
    } else if (controller.loadState.value == MSXLoadState2.error) {
      return _buildErrorView();
    } else {
      return Column(
        children: [
          Expanded(
              child: SmartRefresher(
                enablePullUp: true,
                enablePullDown: true,
                onRefresh: _onRefresh,
                onLoading: _onLoadMore,
                controller: _refreshController,
                child: CustomScrollView(slivers: [historyListWidget()]),
              )),
        ],
      );
    }
  }

  Widget _emptyItem(RefreshController refreshController) {
    return SmartRefresher(
      controller: refreshController,
      enablePullUp: false,
      enablePullDown: true,
      onRefresh: () async {
        _onRefresh();
      },
      child: Column(
        children: [
          MSXCommonListEmptyWidget(
            emptyContent: context.l10n().no_data,
            callback: () {
              context.pop();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxWeb3IcWeb3Error,
            width: 100,
            height: 100,
          ),
          Text(
            context.l10n().load_error,
            style: context.color3Size12(),
          ),
          const SizedBox(
            height: 32,
          ),
          InkWell(
            onTap: () {
              _onReload();
            },
            child: Container(
              padding: const EdgeInsets.only(
                  left: 40, right: 40, top: 10, bottom: 10),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                context.l10n().reload_again,
                style: context.font15(),
              ),
            ),
          )
        ],
      ),
    );
  }

  SliverList historyListWidget() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (controller.loadState.value == MSXLoadState2.loading) {
            return const SizedBox();
          }

          return Padding(
              padding: const EdgeInsets.only(left: 16, right: 16),
              child: controller.allData.isNotEmpty
                  ? MSXWeb3SwapHistoryItemWidget(
                      entity: controller.allData[index],
                      itemClickAction: () {
                        Web3SwapDetailEntity entity = controller.allData[index];
                        context
                            .push(MSXWeb3WalletsRouters.WEB3_SWAP_DETAIL, extra: {
                          MSXWeb3WalletsRouters.SWAP_SELECT_DEAL_DATA: entity,
                        });
                      },
                      isFirst: index == 0,
                      isLast: index == controller.allData.length - 1,
                    )
                  : const SizedBox());
        },
        childCount: controller.loadState.value == MSXLoadState2.loading
            ? 1
            : controller.allData.isEmpty
                ? 1
                : controller.allData.length,
      ),
    );
  }

  void _onRefresh() async {
    await controller.requestData(context, isRefresh: true);
    _refreshController.refreshCompleted();
    updateHasMore();
  }

  void _onLoadMore() async {
    // 在这里执行上拉加载更多的操作，比如请求更多数据
    // 完成后，调用_refreshController.loadComplete()来结束加载更多
    // 如果没有更多数据可加载，可以使用_refreshController.loadNoData()来标记没有更多数据
    await controller.requestData(context, isRefresh: false);
    _refreshController.loadComplete();
    updateHasMore();
  }

  void updateHasMore() {
    swapHistoryLog('HasMore ${controller.hasMore.value}');
    if (!controller.hasMore.value) {
      swapHistoryLog('No More');
      _refreshController.loadNoData();
    } else {
      _refreshController.resetNoData();
    }
  }

  void showChangeChainDialog() {
    showCommonSelfWidgetDialog(
      context,
      MSXWeb3SwapHistoryChangeChainWidget(
        list: controller.chainListWithAll,
        selectChainId: controller.selectedChainId,
        onConfirm: (chainInfo) {
          changeChain(chainInfo);
        },
      ),
      maxHeightPercent: 0.35,
      isInputWidget: false,
    );
  }

  void changeChain(ChainInfo chain) {
    int chainId = chain.chainId;
    swapHistoryLog('change to chainId: ${chainId}');
    // 未变化不请求
    if (chainId == controller.selectedChainId) {
      swapHistoryLog('same chainId, do nothing');
      return;
    }

    chainLogUrl.value = chain.icon;

    controller.updateSelectedChainId(chainId);
    _onReload();
  }

  void _onReload() async {
    await controller.requestData(context, showLoading: true, isRefresh: true);
    _refreshController.refreshCompleted();
    updateHasMore();
  }

  @override
  MSXWeb3SwapHistoryController createController() {
    return MSXWeb3SwapHistoryController();
  }

  @override
  void onClose() {
    super.onClose();

    _refreshController.dispose();
  }

  void swapHistoryLog(String log) {
    if(kDebugMode) {
    }
  }
}
