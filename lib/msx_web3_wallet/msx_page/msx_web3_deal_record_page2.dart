import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_hover_refresh_widget.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_deal_record_controller2.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_deal_history_type.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_accelerate_deal_widget_new.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_cancel_deal_widget_new.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_change_chain_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_deal_history_item_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_render_img_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_single_select_item.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_loading_widget.dart';

class MSXWeb3DealRecordPage2 extends StatefulWidget {
  const MSXWeb3DealRecordPage2({super.key});

  @override
  State<MSXWeb3DealRecordPage2> createState() => MSX_Web3DealRecordPage2State();
}

class MSX_Web3DealRecordPage2State
    extends MSXWalletBaseState<MSXWeb3DealRecordPage2, MSXWeb3DealRecordController2>
    with TickerProviderStateMixin {
  late ScrollController _scrollController;
  late RefreshController _emptyRefreshController;
  late RefreshController _refreshController;
  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().recent_deal_record,
      actions: [titleChangeChainWidget()],
    );
  }

  Widget titleChangeChainWidget() {
    return InkWell(onTap: () {
      showChangeChainWidget(
        context,
        selectChainId: controller.selectChain.value?.chainId ?? -1,
      ).then((chainId) {
        if (chainId != null) {
          controller.changeDiffChain(context, chainId);
        }
      });
    }, child: Obx(() {
      return MSXRenderImgWidget(imgPath: controller.selectChain.value?.icon);
    }));
  }

  @override
  void onInit() {
    super.onInit();
    MSXWeb3EventsTrackUtil.trackTransactionHistory();
    // _scrollController.addListener(_scrollListener);
  }

  // void _scrollListener() {
  //   if (_scrollController.position.pixels ==
  //       _scrollController.position.maxScrollExtent) {
  //     controller.getInitAllData(context, isLoadMore: true);
  //   }
  // }

  @override
  void onReady() {
    super.onReady();
    controller.setDealHistoryBean(context);
    controller.getInitAllData(context, showLoading: true, isInit: true);
  }

  @override
  Widget buildBody(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.only(left: 20, right: 20),
        child: Obx(() {
          return _buildContent();
        }));
  }

  Widget _buildContent() {
    switch (controller.loadState.value) {
      case MSXLoadState2.loading:
        MSXLoading.show();
        return _buildLoadingView();
      case MSXLoadState2.empty:
        MSXLoading.dismiss();
        _emptyRefreshController = RefreshController();
        return _emptyItem(_emptyRefreshController);
      case MSXLoadState2.error:
        MSXLoading.dismiss();
        return _buildErrorView();
      case MSXLoadState2.refresh:
      case MSXLoadState2.loadFail:
      case MSXLoadState2.success:
      case MSXLoadState2.loadingMore:
        MSXLoading.dismiss();
        _scrollController = ScrollController();

        _scrollController.addListener(() {
          if (_scrollController.position.pixels ==
              _scrollController.position.maxScrollExtent) {
            controller.getInitAllData(context, isLoadMore: true);
          }
        });
        _refreshController = RefreshController();

        return _buildListView(_refreshController, _scrollController);
    }
  }

  Widget _buildListView(
      RefreshController refreshController, ScrollController _scrollController) {
    return MSXAppHoverRefreshWidget(
      child: SmartRefresher(
          controller: refreshController,
          enablePullUp: false,
          enablePullDown: true,
          onRefresh: () async {
            await controller.getInitAllData(context, isRefresh: true);
            refreshController.refreshCompleted();
          },
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              for (int i = 0; i < controller.allData.length; i++)
                SliverStickyHeader(
                  header: _buildHeader(controller.allData[i]['type']),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      // 如果是当前组的最后一项

                      if (index < controller.allData[i]['items'].length) {
                        final isLastItem =
                            index == controller.allData[i]['items'].length - 1;
                        final isLastGroup = i == controller.allData.length - 1;

                        return Column(
                          children: [
                            _buildItem(controller.allData[i]['items'][index]),
                            if (isLastItem && !isLastGroup)
                              Container(
                                margin:
                                    const EdgeInsets.only(top: 20, bottom: 20),
                                height: 0.5,
                                color: context.cvColors().divideSecondLine,
                              ),
                          ],
                        );
                      }
                      // 加载更多项（只在最后一组显示）
                      else if (i == controller.allData.length - 1) {
                        return controller.loading.value
                            ? _buildLoader()
                            : _buildLoadMorePrompt();
                      }
                      return null;
                    },
                        // childCount: controller.allData[i]['items'].length,

                        // childCount: (controller.allData[i]['items'].isNotEmpty &&
                        //     controller.allData[i]['items'].length < 20)
                        //     ? controller.allData[i]['items'].length
                        //     : controller.allData[i]['items'].length +
                        //     ((i == controller.allData.length - 1 && controller.hasMore.value) ? 1 : 0),

                        childCount: controller.hasMore.value
                            ? controller.allData[i]['items'].length + 1
                            : controller.allData[i]['items'].length),
                  ),
                ),
            ],
          )),
    );
  }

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
              controller.getInitAllData(context, showLoading: true);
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

  Widget emptyWidget() {
    return Column(
      children: [
        const SizedBox(
          height: 120,
        ),
        SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxWalletsWeb3EmptyList, noDark: true),
          width: 88,
          height: 88,
        ),
        Text(
          context.l10n().has_not_deal,
          style:
              context.font14().copyWith(color: context.cvColors().textThird),
        ),
        const SizedBox(
          height: 12,
        ),
        Container(
          padding: const EdgeInsets.only(left: 20, right: 20),
          child: Text(
            context.l10n().had_not_deal_content,
            textAlign: TextAlign.center,
            style: context
                .font14()
                .copyWith(color: context.cvColors().textThird),
          ),
        ),
      ],
    );
  }

  //这是选状态的，不要了
  Widget _stickHeader() {
    return InkWell(
      onTap: () {
        controller.isRotated.value = !controller.isRotated.value;
        showCommonSelfWidgetDialog(
            context,
            MSXSingleSelectItem<MSXDealHistoryType>(
              title: context.l10n().account_address,
              items: controller.selectTypeList,
              textBuilder: (item) => item.name,
              isSelected: (item) => item.isSelect.value,
              onItemTap: (item, index) {
                for (var element in controller.selectTypeList) {
                  element.isSelect.value = false;
                }
                item.isSelect.value = true;
                controller.selectTypeItem.value = item;
                context.pop();
              },
            ),
            isInputWidget: false, onDismissed: () {
          controller.isRotated.value = !controller.isRotated.value;
        });
      },
      child: SizedBox(
        child: Row(
          children: [
            Text(
              controller.selectTypeItem.value?.name ?? "",
              style: context.font14(),
            ),
            const SizedBox(
              width: 4,
            ),
            AnimatedRotation(
              duration: const Duration(milliseconds: 300),
              turns: controller.isRotated.value ? 0.5 : 0,
              child: SvgPicture.asset(
                width: 12,
                height: 12,
                context.asset(MsximageAsset.assetSvgMsxC2cTriangleDown,
                    noDark: true),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Container(
      height: 20,
      color: context.cvColors().bgFirst,
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: context.font12().copyWith(color: context.cvColors().textFirst),
      ),
    );
  }

  Widget _buildItem(Web3DealRecordDataList item) {
    return MSXDealHistoryItemWidget(
      entity: item,
      itemClickCallback: () {
        context.push(MSXWeb3WalletsRouters.WEB3_DEAL_DETAIL, extra: {
          MSXWeb3WalletsRouters.SELECT_DEAL_DATA: item,
          MSXWeb3WalletsRouters.CHAIN_LINE_INFO: controller.selectChain.value
        });
      },
      accelerateCallback: () async {
        // controller.getInitAllData(context,showLoading: true);
        TxEntity? clickItem = controller.txPendingList.firstWhere(
            (entity) => entity?.txHash == item.txHash,
            orElse: () => null);
        if (clickItem != null) {
          _onTapFast(clickItem);
        }
      },
      cancelDealCallback: () async {
        TxEntity? clickItem = controller.txPendingList.firstWhere(
            (entity) => entity?.txHash == item.txHash,
            orElse: () => null);
        if (clickItem != null) {
          _onTapCancel(clickItem);
        }
      },
    );
  }

  _onTapCancel(TxEntity items) {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXCancelDealWidgetNew(
            title: context.l10n().web3_transation_cancel_deal,
            selectData: items,
            cancelCallback: () async {
              await controller.getInitAllData(context, showLoading: true);
            },
            errorCallback: () async {
              await controller.getInitAllData(context, showLoading: true);
              context.pop();
            }));
  }

  _onTapFast(TxEntity items) {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXAccelerateDealWidgetNew(
          title: context.l10n().web3_transation_fast_deal,
          selectData: items,
          accelerateCallback: () async {
            controller.getInitAllData(context, showLoading: true);
          },
          errorCallback: () async {
            await controller.getInitAllData(context, showLoading: true);
            context.pop();
          },
        ));
  }

  Widget _emptyItem(RefreshController refreshController) {
    return SmartRefresher(
      controller: refreshController,
      enablePullUp: false,
      enablePullDown: true,
      onRefresh: () async {
        await controller.getInitAllData(context, isRefresh: true);
        refreshController.refreshCompleted();
      },
      child: Column(
        children: [
          MSXCommonListEmptyWidget(
            emptyContent: "",
            callback: () {
              Get.find<MSXWalletController>().changeTab(2);
              context.pop();
            },
            childWidget: diffAccountLastWidget(),
          ),
        ],
      ),
    );
  }

  Widget diffAccountLastWidget() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: 28,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: context.cvColors().textThird,
            width: 1.0,
          ),
        ),
        child: Text(
          context.l10n().explore_dapp,
          style: context.font14(),
        ),
      ),
    );
  }

  @override
  MSXWeb3DealRecordController2 createController() {
    return MSXWeb3DealRecordController2();
  }

  @override
  void onClose() {
    super.onClose();
    _refreshController.dispose();
    _emptyRefreshController.dispose();
    _scrollController.dispose();
  }
}
