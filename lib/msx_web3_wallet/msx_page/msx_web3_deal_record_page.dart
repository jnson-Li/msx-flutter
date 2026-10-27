import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_deal_record_controller.dart';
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

class MSXWeb3DealRecordPage extends StatefulWidget {
  const MSXWeb3DealRecordPage({super.key});

  @override
  State<MSXWeb3DealRecordPage> createState() => MSX_Web3DealRecordPageState();
}

class MSX_Web3DealRecordPageState
    extends MSXWalletBaseState<MSXWeb3DealRecordPage, MSXWeb3DealRecordController> {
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
      ).then((chainId) async {
        if (chainId != null) {
          controller.changeDiffChain(context, chainId);
        }
      });
    }, child: Obx(() {
      return MSXRenderImgWidget(imgPath: controller.selectChain.value?.icon);
    }));
  }

  @override
  void onReady() {
    super.onReady();
    controller.setDealHistoryBean(context);
    controller.getInitAllData(context, showLoading: true);
  }

  @override
  Widget buildBody(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.only(left: 20, right: 20),
        child: Obx(() {
          if (controller.loadState == MSXLoadState.loading) {
            return const SizedBox();
          }

          if (controller.showEmptyView.value) {
            return _emptyItem();
          } else {
            return Column(
              children: [
                const SizedBox(
                  height: 16,
                ),
                // Obx(() {
                //   return _stickHeader();
                // }),
                // const SizedBox(
                //   height: 24,
                // ),
                Expanded(
                    child: SmartRefresher(
                        controller: controller.refreshController,
                        enablePullUp: true,
                        enablePullDown: true,
                        onRefresh: () async {
                          controller.lastCursor.value = "";
                          await controller.getInitAllData(context,
                              isRefresh: true);
                        },
                        onLoading: () async {
                          await controller.getInitAllData(context,
                              isLoadMore: true);
                        },
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        footer: ClassicFooter(
                            idleText: context.l10n().pull_up_load_more,
                            loadingText: context.l10n().refresh_loading,
                            noDataText: "",
                            failedText: '',
                            canLoadingText: ''),
                        child: CustomScrollView(
                          slivers: [
                            for (int i = 0;
                                i < controller.allData.length;
                                i++)
                              SliverStickyHeader(
                                header: _buildHeader(
                                    controller.allData[i]['type']),
                                sliver: SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final isLastItem = index ==
                                          controller.allData[i]['items']
                                                  .length -
                                              1;
                                      final isLastGroup = i ==
                                          controller.allData.length - 1;
                                      return Column(
                                        children: [
                                          _buildItem(controller.allData[i]
                                              ['items'][index]),
                                          if (isLastItem && !isLastGroup)
                                            Container(
                                              margin:
                                                  const EdgeInsets.only(
                                                      top: 20, bottom: 20),
                                              height: 0.5,
                                              color: context
                                                  .cvColors()
                                                  .divideSecondLine,
                                            ),
                                        ],
                                      );
                                    },
                                    childCount: controller
                                        .allData[i]['items'].length,
                                  ),
                                ),
                              ),
                          ],
                        ))),
              ],
            );
          }
        }));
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
        style: context.font12(),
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

  Widget _emptyItem() {
    return SmartRefresher(
      controller: controller.emptyRefreshController,
      enablePullUp: false,
      enablePullDown: true,
      onRefresh: () async {
        await controller.getInitAllData(context, isRefresh: true);
        controller.emptyRefreshController.refreshCompleted();
      },
      child: Column(
        children: [
          MSXCommonListEmptyWidget(
            emptyContent: "",
            callback: () {
              Get.find<MSXWalletController>().changeTab(1);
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
  MSXWeb3DealRecordController createController() {
    return MSXWeb3DealRecordController();
  }
}
