import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_error_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_web3_jc_custom_indicator.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_constant.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_deal_record_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_deposit_record_item_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_withdraw_record_item_widget.dart';

class MSXSafetyDealRecordPage extends StatefulWidget {
  const MSXSafetyDealRecordPage({super.key});

  @override
  State<MSXSafetyDealRecordPage> createState() => MSX_SafetyDealRecodePageState();
}

class MSX_SafetyDealRecodePageState
    extends MSXWalletBaseState<MSXSafetyDealRecordPage, MSXSafetyDealRecordController>
    with TickerProviderStateMixin {

  late TabController mySubTabController;
  bool _depositLoaded = false;
  bool _withdrawLoaded = false;

  late RefreshController depositRefreshController ;
  late RefreshController withdrawRefreshController;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().safety_wallet_transation_history,
    );
  }

  @override
  void onInit() {
    super.onInit();
    depositRefreshController = RefreshController();
    withdrawRefreshController = RefreshController();
    mySubTabController = TabController(length: 2, vsync: this, initialIndex: 0);
    mySubTabController.addListener(_handleTabSelection);
  }


  void _handleTabSelection() {
    if (mySubTabController.index != controller.mySubTabIndex.value) {
      controller.mySubTabIndex.value = mySubTabController.index;
    }


    if (mySubTabController.index == 0 && !_depositLoaded) {

      _depositLoaded = true;
      controller.getDepositData(isLoading: true);
    } else if (mySubTabController.index == 1 && !_withdrawLoaded) {

      _withdrawLoaded = true;
      controller.getWithdrawalData(isLoading: true);
    }
  }

  @override
  void onReady() {
    super.onReady();
    controller.tabList.clear();
    controller.tabList.add(context.l10n().safety_wallet_deposit);
    controller.tabList.add(context.l10n().safety_wallet_withdraw);
    _depositLoaded = true;
    controller.getDepositData(isLoading: true);
  }

  @override
  Widget buildBody(BuildContext context) {
    return _buildMyTab();
  }

  Widget _buildMyTab() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(
              top: MSXUIConstants.px_10,
              left: MSXUIConstants.px_20,
              right: MSXUIConstants.px_20),
          child: Obx((){
            return controller.tabList.length > 0 ? TabBar(
              controller: mySubTabController,
              dividerHeight: 0,
              tabAlignment: TabAlignment.start,
              isScrollable: true,
              padding: EdgeInsets.zero,
              labelPadding: const EdgeInsets.fromLTRB(0, 0, MSXUIConstants.px_16, 0),
              indicator: MSXWeb3JCCustomIndicator(radius: 4),
              labelColor: context.cvColors().textFirst,
              labelStyle: context.font16().copyWith(fontWeight: FontWeight.w600),
              unselectedLabelColor: context.cvColors().textThird,
              unselectedLabelStyle:
              context.font16().copyWith(fontWeight: FontWeight.w600),
              tabs: List.generate(controller.tabList.length, (index) {
                return Tab(
                  child: Text(controller.tabList[index]) ,
                );
              }),
            ): const SizedBox();
    }),
        ),
        Container(
          height: 0.5,
          color: context.cvColors().divideSecondLine,
        ),
        Expanded(
          child: TabBarView(
            controller: mySubTabController,
            children: [
              // deposit
              buildDeposit(),
              // withdraw
              buildWithDraw()
            ],
          ),
        ),
      ],
    );
  }

  //Deposit
  Widget buildDeposit() {
    return Obx(() {
      // 错误状态
      if (controller.depositLoadState.value == MSXLoadState2.error) {
        return MSXCommonListErrorWidget(onClick: () {
          controller.getDepositData(isLoading: true, isRefresh: true);
        });
      }

      // 加载状态
      if (controller.depositLoadState.value == MSXLoadState2.loading &&
          controller.listDeposit.isEmpty) {
        return _buildLoadingView();
      }

      if (controller.listDeposit.isEmpty) {
        return SmartRefresher(
          controller: depositRefreshController,
          enablePullDown: true,
          enablePullUp: false,
          onRefresh: () async {
            await controller.getDepositData(isRefresh: true);
            depositRefreshController.refreshCompleted();
          },
          child: const Center(
            child: MSXCommonListEmptyWidget(
              emptyContent: "",
            ),
          ),
        );
      }

      return SmartRefresher(
        controller: depositRefreshController,
        enablePullDown: true,
        enablePullUp: controller.depositHasMore.value,
        onRefresh: () async {
          await controller.getDepositData(isRefresh: true);
          depositRefreshController.refreshCompleted();
          depositRefreshController.loadComplete();
        },
        onLoading: () async {

          if (!controller.depositHasMore.value) {
            depositRefreshController.loadNoData();
            return;
          }
          await controller.getDepositData(isLoadMore: true);

          if (controller.depositHasMore.value) {
            depositRefreshController.loadComplete();
          } else {
            depositRefreshController.loadNoData();
          }
        },
        child: ListView.builder(
          itemCount: controller.listDeposit.length,
          itemBuilder: (_, index) => MSXSafetyDepositRecordItemWidget(

            model: controller.listDeposit[index],
              itemClick: (model) {
                context
                    .push(MSXWalletMainRouters.walletSpotSafetyDepositDetailPagePath, extra: {
                  MSXConstant.depositDetailIdKey: model.withdrawId.toString(),
                });
              }
          ),
        ),
      );
    });
  }

  Widget _buildLoadingView() {
    return const Center(child: SizedBox());
  }

// WithDraw
  Widget buildWithDraw() {
    return Obx(() {
      // 错误状态
      if (controller.withdrawLoadState.value == MSXLoadState2.error) {
        return MSXCommonListErrorWidget(onClick: () {
          controller.getWithdrawalData(isLoading: true, isRefresh: true);
        });
      }

      // 加载状态
      if (controller.withdrawLoadState.value == MSXLoadState2.loading &&
          controller.listWithdrawal.isEmpty) {
        MSXLoading.show();
        return _buildLoadingView();
      }

      if (controller.listWithdrawal.isEmpty) {
        return SmartRefresher(
          controller: withdrawRefreshController,
          enablePullDown: true,
          enablePullUp: false,
          onRefresh: () async {
            await controller.getWithdrawalData(isRefresh: true);
            withdrawRefreshController.refreshCompleted();
          },
          child: const Center(
            child: MSXCommonListEmptyWidget(
              emptyContent: "",
            ),
          ),
        );
      }

      return SmartRefresher(
        controller: withdrawRefreshController,
        enablePullDown: true,
        enablePullUp: controller.withdrawHasMore.value,
        onRefresh: () async {
          await controller.getWithdrawalData(isRefresh: true);
          withdrawRefreshController.refreshCompleted();
          withdrawRefreshController.loadComplete();
        },
        onLoading: () async {

          if (!controller.withdrawHasMore.value) {
            withdrawRefreshController.loadNoData();
            return;
          }
          await controller.getWithdrawalData(isLoadMore: true);

          if (controller.withdrawHasMore.value) {
            withdrawRefreshController.loadComplete();
          } else {
            withdrawRefreshController.loadNoData();
          }

        },
        child: ListView.builder(
          itemCount: controller.listWithdrawal.length,
          itemBuilder: (_, index) => MSXSafetyWithdrawRecordItemWidget(
             model: controller.listWithdrawal[index],
            itemClick: (model) {
              context
                  .push(MSXWalletMainRouters.walletSpotSafetyDealDetailPagePath, extra: {
                MSXConstant.singleCoinDealListKey: model
              });
            },
          ),
        ),
      );
    });
  }



  @override
  createController() {
    return MSXSafetyDealRecordController();
  }

  @override
  void onClose() {
    super.onClose();
    mySubTabController.removeListener(_handleTabSelection);
    mySubTabController.dispose();
    depositRefreshController.dispose();
    withdrawRefreshController.dispose();
  }
}
