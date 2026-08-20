import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_bottom_row_two_button.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_error_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_constant.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_model/saftey_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_controller/msx_safety_wallet_deposit_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_saftey_wallet_manger.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_deal_record_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_home_asset_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_single_coin_deal_record_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_coin_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_deposit_record_item_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_withdraw_record_item_widget.dart';

class MSXSafetySingleCoinDealRecordPage extends StatefulWidget {
  final MSXSafetyCoinModel coinModel;
  final SafetyWalletInfo walletSafetyInfo;
  final List<MSXSafetyCoinListData>? vaultHomeAssetList;
  final MSXSafetyCoinListData? selectItem;


  const MSXSafetySingleCoinDealRecordPage({
    super.key,
    required this.coinModel,
    required this.walletSafetyInfo,
    required this.vaultHomeAssetList,
    required this.selectItem,
  });

  @override
  State<MSXSafetySingleCoinDealRecordPage> createState() =>
      MSX_SafetyDealRecodePageState();
}

class MSX_SafetyDealRecodePageState extends MSXWalletBaseState<
    MSXSafetySingleCoinDealRecordPage,
    MSXSafetySingleCoinDealRecordController>
    with TickerProviderStateMixin {


  late RefreshController depositRefreshController;

  late RefreshController withdrawRefreshController;

  late final MSXSafetyWalletDepositController depositController;

  late TabController mySubTabController;
  bool _depositLoaded = false;
  bool _withdrawLoaded = false;


  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      titleWidget: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          MSXRoundedNetworkImage(
            context: context,
            imageUrl: widget.coinModel.icon,
            width: 20,
            height: 20,
          ),
          const SizedBox(
            width: 12,
          ),
          Text("${widget.coinModel.symbol} ${context.l10n().vault}",
            style: context.cvColors().textFirst.s18W600,
          )
        ],
      ),
    );
  }


  @override
  Widget? buildBottomNavigationBar(BuildContext context){
    return MSXBottomRowTwoButton(
      leftTxt: context.l10n().safety_wallet_withdraw,
      rightTxt: context.l10n().safety_wallet_deposit,
      leftBoxDecoration: BoxDecoration(
        border: Border.all(
            color: context.cvColors().borderStrong
        ),
        borderRadius: BorderRadius.circular(100),
      ),
      leftClick: (){
        if (isSafetyWalletGuarding() == false) {
          XCMToast.message(context.l10n().safewallet_withdraw_open_vault_tips);
          return;
        }
        final current = widget.selectItem;

        if (current == null || widget.selectItem?.depositWithdrawEnabled == 0) {
          XCMToast.message(context.l10n().safety_wallet_without_start);
          return;
        }


        if (current.currencyId == null) return;
        EasyThrottle.throttle("_withdrawClick_${current.currencyId}", const Duration(milliseconds: 800), () async {

          if (!_checkAndPromptCreateLoginPassword()) {
            return;
          }


          String? address = await MSXSafetyWalletManger.instance.getSpotDepositAddress(current.currencyId.toString());
          if (address != null && widget.vaultHomeAssetList!=null) {
            context.push(
              MSXWalletMainRouters.walletSpotSafetyWalletWithdrawPagePath,
              extra: {
                "balance": current,
                "vaultHomeAssetList": widget.vaultHomeAssetList!,
                "vaultAddress": controller.walletAddress.value,
                "spotAddress": address,
              },
            );
          } else {
            XCMToast.error(context.l10n().safety_wallet_cant_withdraw);
          }
        });

      },
      rightClick: (){
        if (isSafetyWalletGuarding() == false) {

          XCMToast.message(context.l10n().safewallet_withdraw_open_vault_tips);
          return;
        }

        final current = widget.selectItem;

        if (current ==null || current.depositWithdrawEnabled == 0) {
          XCMToast.message(context.l10n().safety_wallet_without_start);
          return;
        }
        if (current.currencyId != null) {

          EasyThrottle.throttle("_singleCoinDeposit_${current.currencyId}", const Duration(milliseconds: 800), () {
            _singleCoinDeposit(current.currencyId.toString(), current);
          });
        }
      },
    );
  }

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<MSXSafetyWalletDepositController>()) {
      depositController = Get.find<MSXSafetyWalletDepositController>();
    } else {
      depositController = Get.put(MSXSafetyWalletDepositController());
    }
    depositRefreshController = RefreshController();
    withdrawRefreshController = RefreshController();
    controller.currencyId.value = widget.coinModel.currencyId??"";
    controller.contract.value = widget.coinModel.contract??"";
    controller.currentAmount.value = widget.coinModel.amount??"--";
    controller.currentAccountAssets.value = widget.coinModel.usdtPrice??"--";
    controller.walletAddress.value =  Get.find<MSXSafetyHomeAssetController>().walletAddress.value;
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
      controller.getWithdrawData(isLoading: true);
    }
  }

  @override
  void onReady() {
    super.onReady();
    controller.tabList.clear();
    controller.tabList.add(context.l10n().safety_wallet_deposit);
    controller.tabList.add(context.l10n().safety_wallet_withdraw);
    controller.getDepositData(isLoading: true);
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: MSXUIConstants.px_24,
        ),
        Padding(
          padding: const EdgeInsets.only(
              left: MSXUIConstants.px_20, right: MSXUIConstants.px_20),
          child: Row(
            children: [
              Obx(() {
                return Text(
                  openOrClose(MSXCommonUtils.formatLongString(
                      controller.walletAddress.value)),
                  style: context.font14(),
                );
              }),
              const SizedBox(
                width: MSXUIConstants.px_6,
              ),
              InkWell(
                onTap: () {
                  Clipboard.setData(
                      ClipboardData(text: controller.walletAddress.value));
                  XCMToast.success(context
                      .l10n()
                      .copy_success);
                },
                child: SvgPicture.asset(
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                  context.asset(MsximageAsset.assetSvgMsxSpotCopyIcon,
                      noDark: true),
                  colorFilter: ColorFilter.mode(
                    context
                        .cvColors()
                        .textFirst,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(
                width: MSXUIConstants.px_6,
              ),
              Obx(() {
                return InkWell(
                  onTap: () {
                    controller.visView.value = !controller.visView.value;
                  },
                  child: SvgPicture.asset(
                    width: MSXUIConstants.px_16,
                    height: MSXUIConstants.px_16,
                    context.asset(
                        controller.visView.value
                            ? MsximageAsset.assetSvgMsxSecurityEyeOpen
                            : MsximageAsset.assetSvgMsxSecurityEyeClose,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                      context
                          .cvColors()
                          .textFirst,
                      BlendMode.srcIn,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(
          height: MSXUIConstants.px_10,
        ),
        Obx(() {
          return Padding(
            padding: const EdgeInsets.only(left: 20, right: 20),
            child: Text(
              openOrClose(controller.currentAmount.value),
              style: context
                  .cvColors()
                  .textFirst
                  .s32W600,
            ),
          );
        }),
        Padding(
          padding: const EdgeInsets.only(left: 20, right: 20),
          child: Obx(() {
            return RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: openOrClose(
                        "≈${MSXNumberUtils.visSymbol(controller
                            .currentAccountAssets.value) ? "\$" : ""}"
                            "${MSXNumberUtils.totalAsset(
                            controller.currentAccountAssets.value)}"),
                    style: context.font12().copyWith(
                        fontWeight: FontWeight.w400,
                        color: context
                            .cvColors()
                            .textThird),
                  ),
                  const WidgetSpan(
                    child: SizedBox(
                      width: 5,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(
          height: MSXUIConstants.px_22,
        ),
        Container(
          height: 0.5,
          color: context
              .cvColors()
              .borderGutter,
        ),
        Expanded(child: _buildMyTab()),
      ],
    );
  }

  Widget _buildMyTab() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
          child: Text(
            context.l10n().safety_wallet_financial_records,
            style: context
                .cvColors()
                .textFirst
                .s16W500,
          ),
        ),
        Container(
          padding: const EdgeInsets.only(
              top: MSXUIConstants.px_10,
              left: MSXUIConstants.px_20,
              right: MSXUIConstants.px_20),
          child: Obx(() {
            return controller.tabList.length > 0 ? TabBar(
              controller: mySubTabController,
              isScrollable: true,
              indicator: BoxDecoration(),
              labelPadding: EdgeInsets.symmetric(horizontal: 1),
              onTap: (index) {
                controller.mySubTabIndex.value = index;
              },
              tabs: List.generate(controller.tabList.length, (index) {
                return _buildMyTabItem(
                  controller.tabList[index],
                  index == controller.mySubTabIndex.value,
                  index == controller.tabList.length - 1,
                );
              }),
            ) : SizedBox();
          }),
        ),
        Obx(() {
          return Expanded(
            child: IndexedStack(
              index: controller.mySubTabIndex.value,
              children: [buildDeposit(), buildWithDraw()],
            ),
          );
        })
        ,
      ],
    );
  }

  Widget _buildMyTabItem(String name, bool isSelected, bool isLast) {
    return Tab(
      child: AnimatedContainer(
        duration: Duration(milliseconds: 100),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: isSelected
            ? BoxDecoration(
          color: context
              .cvColors()
              .bgInput,
          borderRadius: BorderRadius.circular(100),
        )
            : null,
        child: Text(
          name,
          style: context.font12().copyWith(
            color: isSelected
                ? context
                .cvColors()
                .textFirst
                : context
                .cvColors()
                .textThird,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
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
        MSXLoading.show();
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
          child: Center(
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
          itemBuilder: (_, index) =>
              MSXSafetyDepositRecordItemWidget(
                  model: controller.listDeposit[index],
                  itemClick: (model) {
                    context
                        .push(MSXWalletMainRouters.walletSpotSafetyDepositDetailPagePath, extra: {
                      MSXConstant.depositDetailIdKey: model.withdrawId.toString(),
                    });
                  }),
        ),
      );
    });
  }

  Widget _buildLoadingView() {
    return Center(child: SizedBox());
  }

// WithDraw
  Widget buildWithDraw() {
    return Obx(() {
      // 错误状态
      if (controller.withdrawLoadState.value == MSXLoadState2.error) {
        return MSXCommonListErrorWidget(onClick: () {
          controller.getWithdrawData(isLoading: true, isRefresh: true);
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
            await controller.getWithdrawData(isRefresh: true);
            withdrawRefreshController.refreshCompleted();
          },
          child: Center(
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
          await controller.getWithdrawData(isRefresh: true);
          withdrawRefreshController.refreshCompleted();
          withdrawRefreshController.loadComplete();
        },
        onLoading: () async {

          if (!controller.withdrawHasMore.value) {
            withdrawRefreshController.loadNoData();
            return;
          }
          await controller.getWithdrawData(isLoadMore: true);

          if (controller.withdrawHasMore.value) {
            withdrawRefreshController.loadComplete();
          } else {
            withdrawRefreshController.loadNoData();
          }

        },
        child: ListView.builder(
          itemCount: controller.listWithdrawal.length,
          itemBuilder: (_, index) =>
              MSXSafetyWithdrawRecordItemWidget(
                model: controller.listWithdrawal[index],
                itemClick: (model) {
                  context
                      .push(
                      MSXWalletMainRouters.walletSpotSafetyDealDetailPagePath,
                      extra: {
                        MSXConstant.singleCoinDealListKey: model,
                        MSXConstant.dealDetailType: controller.mySubTabIndex.value
                      });
                },
              ),
        ),
      );
    });
  }

  String openOrClose(String txt) {
    if (controller.visView.value) {
      return txt;
    } else {
      return "******";
    }
  }



  Future<void> _singleCoinDeposit(String currencyId, MSXSafetyCoinListData data) async {
    // 检查账户安全等级
    MSXSecurityCheckFaManager().checkSecurity(context, () async {
      if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
        showBasicDialog(
            context: context,
            title: context.l10n().tips,
            content: context.l10n().creat_password_tips,
            negativeText: context.l10n().cancel,
            positiveText: context.l10n().go_create,
            positiveOnPressed: () {
              context.popHybrid();
              MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
            });
        return;
      }
      try {
        MSXLoading.show();
        //检查是否支持该币种
        final coin = await depositController.getSingleCoinDeposit(currencyId);
        if (coin == null) {
          MSXLoading.dismiss();
          XCMToast.error(context.l10n().wallet_network_china_suspended);
          return;
        }

        if (data.withdrawStatus == 0 || data.relationWithdrawStatus == 0) {
          MSXLoading.dismiss();
          XCMToast.error(context.l10n().wallet_network_china_suspended);
          return;
        }

        //检查币种对应网络
        var chain = await depositController.requestCoinChain(coin.coinId ?? '', forceRefresh: false);
        if (chain == null) {
          MSXLoading.dismiss();
          XCMToast.error(context.l10n().wallet_network_china_suspended);
          return;
        }

        MSXLoading.dismiss();
        context.push(MSXWalletMainRouters.walletSpotSafetyWalletDepositPagePath,
            extra: {
              MSXConstant.depositCoinKey: coin,
              MSXConstant.depositChainKey: chain,
            });
      } catch (e) {
        MSXLoading.dismiss();
      }
    });
  }

  ///是否是守护状态 openStatus == 1 且 bindStatus == 1
  bool isSafetyWalletGuarding() {
    return widget.walletSafetyInfo?.openStatus == 1 && widget.walletSafetyInfo?.bindStatus == 1;
  }



  bool _checkAndPromptCreateLoginPassword() {
    if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
      showBasicDialog(
          context: context,
          title: context.l10n().tips,
          content: context.l10n().creat_password_tips,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().go_create,
          positiveOnPressed: () {
            context.popHybrid();
            MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
          });
      return false;
    }
    return true;
  }

  @override
  createController() {
    return MSXSafetySingleCoinDealRecordController();
  }

  @override
  void onClose() {
    super.onClose();
    if (Get.isRegistered<MSXSafetyWalletDepositController>()) {
      Get.delete<MSXSafetyWalletDepositController>();
    }
    mySubTabController.removeListener(_handleTabSelection);
    mySubTabController.dispose();
    depositRefreshController.dispose();
    withdrawRefreshController.dispose();
  }
}
