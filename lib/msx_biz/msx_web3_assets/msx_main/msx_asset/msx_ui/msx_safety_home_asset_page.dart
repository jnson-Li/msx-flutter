import 'dart:async';

import 'package:flick_video_player/flick_video_player.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_home_asset_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_ui/msx_safety_wallet_deposit_currency_list.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:easy_debounce/easy_throttle.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_constant.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_utils/msx_immersive_helper.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_saftey_wallet_manger.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_auto_invest_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_asset_2fa_result.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_coin_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_active_auto_deposit_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_enable_vault_dialog_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_asset_list_item_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_controller/msx_safety_wallet_deposit_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_asset_logo.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_assets_rive_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_select_crypto_dialog.dart';

class MSXSafetyHomeAssetPage extends StatefulWidget {
  const MSXSafetyHomeAssetPage({super.key});

  @override
  State<MSXSafetyHomeAssetPage> createState() => MSX_SafetyHomeAssetPageState();
}

class MSX_SafetyHomeAssetPageState
    extends MSXWalletBaseState<MSXSafetyHomeAssetPage, MSXSafetyHomeAssetController> {
  late RefreshController refreshController;
  late final MSXSafetyWalletDepositController depositController;
  StreamSubscription<MSXSafetyAsset2faResult>? _eventSubscription;
  @override
  void onInit() {
    super.onInit();

    refreshController = RefreshController();
    if (Get.isRegistered<MSXSafetyWalletDepositController>()) {
      depositController = Get.find<MSXSafetyWalletDepositController>();
    } else {
      depositController = Get.put(MSXSafetyWalletDepositController());
    }
    _setupEventBusListener();
    flickManager = initPlayManager();
    flickManager?.flickControlManager?.play();
  }



  //bus 流防治 重复接受
  void _setupEventBusListener() {
    _eventSubscription?.cancel();

    _eventSubscription = eventBus.on<MSXSafetyAsset2faResult>().listen((event) async {
      _eventSubscription?.cancel();
      if (event.success && event.faResId != null && event.faResId!.isNotEmpty) {
        if (controller.walletSafetyInfo.value != null &&
            controller.walletSafetyInfo.value!.id != null) {
          try {
            var value = await controller.openAutoDepositFunction(faResId: event.faResId!);
            await controller.getSafetyStatus();
            if (value) {
              context.pop();
              context.push(MSXWalletMainRouters.walletSpotSafetyAutoInvestSettingPage,
                  extra: {
                    MSXConstant.autoInvestPageIdKey: controller.walletSafetyInfo.value!.id ?? 0,
                  });
            } else {
              XCMToast.error(context.l10n().safety_wallet_open_fail);
            }
          } catch (_) {
            XCMToast.error(context.l10n().safety_wallet_open_fail);
          }

        } else {
          XCMToast.error(context.l10n().network_error_and_retry);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(),
        body: _buildBody(),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top,
        ),
        child: SizedBox(
          height: kToolbarHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 0,
                child: InkWell(
                  onTap: (){
                    context.pop();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
                    child: SvgPicture.asset(
                      MsximageAsset.assetSvgMsxIconsIconBack,
                      colorFilter: ColorFilter.mode(context.cvColors().white, BlendMode.srcATop),
                      width: MSXUIConstants.px_24,
                      height: MSXUIConstants.px_24,
                    ),
                  ),
                ),
              ),

              Text(
                context.l10n().safety_wallet_msx_vault,
                style: context.h1().copyWith(
                      fontSize: 18,
                      fontWeight: MSXUIConstants.fontWeight700,
                  color: context.cvColors().white
                    ),
              ),

              Positioned(
                right: 0,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () {
                        context.push(
                            MSXWalletMainRouters.walletSpotSafetyWalletDealRecordPagePath);
                      },
                      child: SvgPicture.asset(
                        width: MSXUIConstants.px_24,
                        height: MSXUIConstants.px_24,
                        context.asset(MsximageAsset.assetSvgMsxWalletsSafetyAssetHistory, noDark: true),
                        colorFilter: ColorFilter.mode(
                          context.cvColors().white,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 12,
                    ),
                    InkWell(
                      onTap: () {
                        context.push(
                            MSXWalletMainRouters.walletSpotSafetySettingPagePath,
                            extra: {
                              MSXConstant.startSafetyKey: controller.enableSafety.value,
                              MSXConstant.bindSafetyKey:controller.bindSafety.value
                            }
                        );
                      },
                      child: SvgPicture.asset(
                        width: 24,
                        height: 24,
                        context.asset(MsximageAsset.assetSvgMsxWalletsSafetyAssetSetting, noDark: true),
                        colorFilter: ColorFilter.mode(
                          context.cvColors().white,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    return Stack(
      children: [
        Column(
          children: [
            Expanded(
                child: Container(
              color: const Color(0xff151517),
            )),
            Expanded(
                child: Container(
              color: context.cvColors().bgFirst,
            )),
          ],
        ),
        // 沉浸式动图
        _buildBackgroundImage(),
        Container(
          margin: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + kToolbarHeight,
          ),
          child: buildBodyNew(),
        ),
      ],
    );
  }

  FlickManager? flickManager;

  Widget _buildBackgroundImage() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 300 + MediaQuery.of(context).padding.top,
        child: FlickVideoPlayer(
          flickManager: flickManager!,
          flickVideoWithControls: const FlickVideoWithControls(
            videoFit: BoxFit.cover,
            playerLoadingFallback: SizedBox(),
            controls: null,
          ),
        ),
      ),
    );
  }

  Widget buildBodyNew() {
    return Padding(
      padding: const EdgeInsets.only(
        top: 24,
      ),
      child: SmartRefresher(
          controller: refreshController,
          enablePullUp: false,
          enablePullDown: true,
          onRefresh: () async{
            await controller.getAllData();
            refreshController.refreshCompleted();
          },
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                        left: MSXUIConstants.px_20, right: MSXUIConstants.px_20),
                    child: Row(
                      children: [
                        Obx(() {
                          return Text(
                            openOrClose(MSXCommonUtils.formatLongString(
                                controller.walletAddress.value)),
                            style: context.font14().copyWith(
                                color: const Color(0xFFA9A9A9)
                            ),
                          );
                        }),
                        const SizedBox(
                          width: MSXUIConstants.px_6,
                        ),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(
                                text: controller.walletAddress.value));
                            XCMToast.success(context.l10n().copy_success);
                          },
                          child: SvgPicture.asset(
                            width: MSXUIConstants.px_16,
                            height: MSXUIConstants.px_16,
                            context.asset(MsximageAsset.assetSvgMsxSpotCopyIcon,
                                noDark: true),
                            colorFilter: const ColorFilter.mode(
                              Color(0xFFA9A9A9),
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
                              controller.visView.value =
                              !controller.visView.value;
                              if(controller.vaultHomeAssetList.length>0){
                                for(var item in controller.vaultHomeAssetList){
                                  item.canSee.value = controller.visView.value;
                                }
                              }
                            },
                            child: SvgPicture.asset(
                              width: MSXUIConstants.px_16,
                              height: MSXUIConstants.px_16,
                              context.asset(
                                  controller.visView.value
                                      ? MsximageAsset.assetSvgMsxSecurityEyeOpen
                                      : MsximageAsset.assetSvgMsxSecurityEyeClose,
                                  noDark: true),
                              colorFilter: const ColorFilter.mode(
                                Color(0xFFA9A9A9),
                                BlendMode.srcIn,
                              ),
                            ),
                          );
                        }),
                        const Spacer(),
                        Obx(() {
                          return Visibility(
                              visible: controller.accountType.value != MSXAccountType.other,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: MSXUIConstants.px_2,
                                    horizontal: MSXUIConstants.px_8),
                                decoration: BoxDecoration(
                                  color: _getBackgroundColor(
                                      controller.accountType.value),
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: Row(
                                  children: [
                                    MSXSafetyAssetLogo(
                                      imgBgWidth: 17,
                                      imgBgHeight: 19,
                                      imgHeight: 5,
                                      imgWidth: 4,
                                      isUnableImg: controller.accountType.value == MSXAccountType.guarding ? false : true,
                                    ),
                                    const SizedBox(width: 2,),
                                    Text(
                                      _getStatusText(controller.accountType.value),
                                      style: context.font11().copyWith(
                                        fontWeight: MSXFontWeightXT.w500,
                                        color: _getTextColor(
                                            controller.accountType.value),
                                      ),
                                    )
                                  ],
                                ),
                              )
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_10,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 20, right: 20),
                    child: Obx(() {
                      return RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: openOrClose(
                                  "${MSXNumberUtils.visSymbol(controller.currentAccountAssets.value) ? "\$" : ""}"
                                      "${MSXNumberUtils.totalAsset(controller.currentAccountAssets.value)}"),
                              style: context.font30().copyWith(
                                  fontWeight: FontWeight.w600, fontSize: 32,
                                  color: context.cvColors().white
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_24,
                  ),
                  Obx((){
                    return Visibility(
                        visible: controller.walletAddress.value.startsWith("0x"),
                        child: Obx(() {
                          return exchangeWidget();
                        })
                    )
                    ;
                  }),
                ],
              ),
            ),

            SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.only(left: 16,right: 16,top: 16,bottom: 12),
                  padding: const EdgeInsets.all(MSXUIConstants.px_12),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: context.cvColors().bgOrange
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                          width: MSXUIConstants.px_24,
                          height: MSXUIConstants.px_24,
                          child: MSXSafetyAssetsRiveWidget(
                              type: MSXAppInfoManager().appInfo?.themeMode == "dark"
                                  ? MSXSafetyAssetsRiveType.coinDark
                                  : MSXSafetyAssetsRiveType.coinLight)),
                      const SizedBox(
                        width: 12,
                      ),
                      Expanded(
                        child:
                        Text(
                          context.l10n().safetywallet_assets_to_vault_tip,
                          style: context.cvColors().textFirst.s12W400,
                        ),
                      ),
                      const SizedBox(width: 15,),
                      InkWell(
                        onTap: () async{

                          if(controller.autoInvestType.value == MSXAutoInvestType.other){
                            null;
                          }else if(controller.autoInvestType.value == MSXAutoInvestType.active){

                            if(!controller.enableVault.value){
                              XCMToast.error(context.l10n().safewallet_withdraw_open_vault_tips);
                            }else{
                              showActiveDialog();
                            }

                          }else{

                            if(!controller.enableVault.value){
                              XCMToast.error(context.l10n().safewallet_withdraw_open_vault_tips);
                            }else{
                              context.push(MSXWalletMainRouters.walletSpotSafetyAutoInvestSettingPage,
                                  extra: {
                                    MSXConstant.autoInvestPageIdKey: controller.walletSafetyInfo.value!.id ?? 0,
                                  });
                            }
                          }
                        },
                        child: Obx((){
                          return autoInvestType(controller.autoInvestType.value);
                        }),
                      )
                    ],
                  ),
                ),
              ),
            ),

            Obx(() {
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (controller.loadState.value == MSXLoadState.loading) {
                      return Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 100),
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: context.cvColors().main,
                          ),
                        ),
                      );
                    }

                    return Container(
                      color: context.cvColors().bgFirst,
                      padding: const EdgeInsets.only(left: 20, right: 20),
                      child: controller.vaultHomeAssetList.isNotEmpty
                          ? MSXSafetyAssetListItemWidget(
                              model: controller.vaultHomeAssetList[index],
                              depositClick: () {
                                if (isSafetyWalletGuarding() == false) {
                                  // XCMToast.message("请启用保险库钱包后进行充提");
                                  XCMToast.message(context.l10n().safewallet_withdraw_open_vault_tips);
                                  return;
                                }
                                if (controller.vaultHomeAssetList[index].depositWithdrawEnabled == 0) {
                                  XCMToast.message(context.l10n().safety_wallet_without_start);
                                  return;
                                }
                                if (controller.vaultHomeAssetList[index].currencyId != null) {
                                  var data = controller.vaultHomeAssetList[index];
                                  EasyThrottle.throttle("_singleCoinDeposit_${data.currencyId}", const Duration(milliseconds: 800), () {
                                    _singleCoinDeposit(data.currencyId.toString(), data);
                                  });
                                }
                              },
                              withdrawClick: () async {
                                if (isSafetyWalletGuarding() == false) {
                                  //XCMToast.message("请启用保险库钱包后进行充提");
                                  XCMToast.message(context.l10n().safewallet_withdraw_open_vault_tips);
                                  return;
                                }
                                if (controller.vaultHomeAssetList[index].depositWithdrawEnabled == 0) {
                                  XCMToast.message(context.l10n().safety_wallet_without_start);
                                  return;
                                }

                                final current = controller.vaultHomeAssetList[index];
                                if (current.currencyId == null) return;
                                EasyThrottle.throttle("_withdrawClick_${current.currencyId}", const Duration(milliseconds: 800), () async {

                                  if (!_checkAndPromptCreateLoginPassword()) {
                                    return;
                                  }


                                  String? address = await MSXSafetyWalletManger.instance.getSpotDepositAddress(current.currencyId.toString());
                                  if (address != null) {
                                    context.push(
                                      MSXWalletMainRouters.walletSpotSafetyWalletWithdrawPagePath,
                                      extra: {
                                        "balance": current,
                                        "vaultHomeAssetList": controller.vaultHomeAssetList,
                                        "vaultAddress": controller.walletAddress.value,
                                        "spotAddress": address,
                                      },
                                    );
                                  } else {
                                    XCMToast.error(context.l10n().safety_wallet_cant_withdraw);
                                  }
                                });
                              },
                              detailClick: () {
                                var model = MSXSafetyCoinModel(
                                    currencyId: controller
                                        .vaultHomeAssetList[index].currencyId
                                        .toString(),
                                    icon:
                                        controller.vaultHomeAssetList[index].icon ?? "",
                                    symbol:
                                        controller.vaultHomeAssetList[index].currency ??
                                            "--",
                                  contract: controller.vaultHomeAssetList[index].contract,
                                  amount:  MSXNumberUtils.commonAmountFormatNumber(
                                      input:  controller.vaultHomeAssetList[index].amount,
                                      decimalDigits: controller.vaultHomeAssetList[index].decimal??8),
                                  usdtPrice:controller.vaultHomeAssetList[index].usdtAmount,
                                );

                                context.push(
                                    MSXWalletMainRouters
                                        .walletSpotSafetyWalletSingleCoinDealRecordPagePath,
                                    extra: {
                                      MSXConstant.singleCoinDealListKey: model,
                                      MSXConstant.safetyWalletInfo:controller.walletSafetyInfo.value,
                                      MSXConstant.safetyHomeAssetList : controller.vaultHomeAssetList,
                                      MSXConstant.safetySelectCoinItem: controller.vaultHomeAssetList[index]
                                    });
                              },
                              mainTokenClick: () {
                                if (isSafetyWalletGuarding() == false) {
                                  // XCMToast.message("请启用保险库钱包后进行充提");
                                  XCMToast.message(context.l10n().safewallet_withdraw_open_vault_tips);
                                  return;
                                }
                                if (controller.vaultHomeAssetList[index].depositWithdrawEnabled == 0) {
                                  XCMToast.message(context.l10n().safety_wallet_without_start);
                                  return;
                                }
                                if (controller.vaultHomeAssetList[index].currencyId != null) {
                                  var data = controller.vaultHomeAssetList[index];
                                  EasyThrottle.throttle("_singleCoinDeposit_${data.currencyId}", const Duration(milliseconds: 800), () {
                                    _singleCoinDeposit(data.currencyId.toString(), data);
                                  });
                                }
                              },
                            )
                          : const MSXCommonListEmptyWidget(
                              emptyTitle: "",
                              emptyContent: "",
                              margTop: 100,
                            ),
                    );
                  },
                  childCount: controller.loadState.value == MSXLoadState.loading
                      ? 1
                      : controller.vaultHomeAssetList.isEmpty
                          ? 1
                          : controller.vaultHomeAssetList.length,
                ),
              );
            }),

            SliverToBoxAdapter(
              child: Obx((){
                return Visibility(
                    visible: controller.walletAddress.value.startsWith("0x"),
                    child:  InkWell(
                      onTap: () async {
                        controller.getWalletList().then((value) {
                          if (value == null) {
                            // context.push(MSXWalletMainRouters
                            //     .walletSpotSafetyWalletUnbindPagePath);
                            XCMToast.error(context.l10n().safety_wallet_to_import_vault_wallet);
                          } else {
                            MSXWeb3AccountService.ins.setSelectWalletInfo(
                                account: value.account, userId: value.userId);
                            Get.put(MSXWalletHomeTabWalletController()).switchAccount(context);
                            context.push(MSXWeb3WalletsRouters.web3WalletContainer);
                          }
                        });
                      },
                      child:Container(
                        color: context.cvColors().bgFirst,
                        child: Center(
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: context.cvColors().borderSubtle
                              ),
                              borderRadius: BorderRadius.circular(100),
                            ),
                              margin:  const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 18,
                              ),
                              padding: const EdgeInsets.only(
                                left: 16,right: 16,
                                top: 8,bottom: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(context.l10n().safety_wallet_goto_web3,style: context.font12().copyWith(
                                      color: context.cvColors().textFirst,
                                      fontWeight:MSXFontWeightXT.w400
                                  ),),
                                  const SizedBox(width: 2,),
                                  Transform.translate(
                                    offset: const Offset(0, 2),
                                    child: SvgPicture.asset(
                                      context.asset(MsximageAsset.assetSvgMsxSpotToWeb3Icon, noDark: true),
                                      width: 16,
                                      height: 16,
                                      colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                                    ),
                                  )
                                ],
                              )

                          ),
                        ),
                      )
                      ,
                    )
                );
              }),
            ) ,
          ])),
    );
  }

  Widget exchangeWidget() {
    if (controller.enableVault.value) {
      return
        Padding(
            padding: const EdgeInsets.only(left: 20, right: 20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: depositOrWithdraw(0)),
                    Expanded(child: depositOrWithdraw(1)),
                  ],
                ),
                const SizedBox(
                  height: 25,
                ),
              ],
            )
        );
    } else {
      return MSXEditOneButtonWidget(
        btnTxt: context.l10n().safety_wallet_enable_vault,
        btnBgColor: context.cvColors().main,
        btnTextColor:context.cvColors().white,
        onClickCallback: () {
          _toEnableVault();
        },
      );
    }
  }
  // todo 充值 + 提现
  Widget depositOrWithdraw(int type) {
    return InkWell(
      onTap: () {
        EasyThrottle.throttle("_depositOrWithdraw_$type", const Duration(milliseconds: 800), () {
          if (type == 0) {
            if (isSafetyWalletGuarding() == false) {
              //XCMToast.message("请启用保险库钱包后进行充提");
              XCMToast.message(context.l10n().safewallet_withdraw_open_vault_tips);
              return;
            }
            _showDepositCurrencyList();
          } else {
            _showAllCoinListDialog();
          }
        });
      },
      child:Container(
        margin: EdgeInsets.only(right: type == 0 ? 16 : 0),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Column(
            children: [
              SvgPicture.asset(
                type == 0
                    ? context.assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletWithdraw)
                    : context.assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletDeposit),
                width: MSXUIConstants.px_32,
                height: MSXUIConstants.px_32,
              ),
              const SizedBox(
                height: 6,
              ),
              Text(
                type == 0 ? context.l10n().safety_wallet_deposit : context.l10n().user_center_coin_withdraw,
                style: context.cvColors().white.s12W400,
              )
            ],
          ),
        ),
      ),
    );
  }

  Color _getBackgroundColor(MSXAccountType type) {
    switch (type) {
      case MSXAccountType.notOpen:
        return context.cvColors().bgInverseSecondary;
      case MSXAccountType.disable:
        return context.cvColors().bgInverseSecondary;
      case MSXAccountType.guarding:
        return context.cvColors().orangeA10;
      default:
        return context.cvColors().bgInverseSecondary;
    }
  }

  FlickManager initPlayManager() {
    return FlickManager(
        videoPlayerController: VideoPlayerController.asset(MsximageAsset.assetVideoMsxVideoCoinsRotate)
          ..setLooping(true));
  }

  Color _getTextColor(MSXAccountType type) {
    switch (type) {
      case MSXAccountType.notOpen:
        return context.cvColors().textDisable;
      case MSXAccountType.disable:
        return context.cvColors().textDisable;
      case MSXAccountType.guarding:
        return context.cvColors().main;
      default:
        return context.cvColors().textDisable;
    }
  }

  // 获取状态文本
  String _getStatusText(MSXAccountType type) {
    switch (type) {
      case MSXAccountType.notOpen:
        return context.l10n().safewallet_status_not_open;
      case MSXAccountType.disable:
        return context.l10n().safewallet_status_disable;
      case MSXAccountType.guarding:
        return context.l10n().safewallet_status_guarding;
      default:
        return "";
    }
  }

  String openOrClose(String txt) {
    if (controller.visView.value) {
      return txt;
    } else {
      return "******";
    }
  }

  //自动存入状态
  Widget autoInvestType(MSXAutoInvestType type){
    switch(type){
      case MSXAutoInvestType.active:
        return Text(
          context.l10n().safety_wallet_Activate,
          style: context.font12().copyWith(
              color: context.cvColors().main
          ),
        );
      case MSXAutoInvestType.openAll:
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 4,horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: context.cvColors().green,
            )
          ),
          child: Text(context.l10n().safety_wallet_all_open,style: context.font12().copyWith(color:context.cvColors().green ),),
        );
      case MSXAutoInvestType.partiallyOn:
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 4,horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: context.cvColors().green,
              )
          ),
          child: Text(context.l10n().safety_wallet_partially_on,style: context.font12().copyWith(color:context.cvColors().green ),),
        );
      default:
        return Container();
    }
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

  _toEnableVault() async {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXEnableVaultDialog(
          confirmCallback: () {
            controller.toStartSafety().then((value){
              if(value!=null){
                if(value){
                  XCMToast.success(context.l10n().safety_wallet_start_success);
                  // context.go(MSXWalletMainRouters.walletSpotSafetyWalletHomeAssetPagePath,);
                }else{
                  XCMToast.error(context.l10n().start_fail);
                }
              }else{
                XCMToast.error(context.l10n().network_error_and_retry);
              }

            });
          },
        ));
  }

  //0 deposit ,1 withdraw
  void _showAllCoinListDialog() {
    if (!_checkAndPromptCreateLoginPassword()) {
      return;
    }

    showAllCoinListDialog(context, (value) {},
        tokenList: controller.vaultHomeAssetList,
        chainInfo: null,
        walletAddress: controller.walletAddress.value);
  }

  @override
  createController() {
    return new MSXSafetyHomeAssetController();
  }

  Future<void> _showDepositCurrencyList() async {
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
      showModalBottomSheet(
          useSafeArea: true,
          isScrollControlled: true,
          isDismissible: true,
          context: context,
          barrierColor: context.cvColors().toastBackground,
          backgroundColor: context.cvColors().bgFirst,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height - 100),
          builder: (context) {
            return const MSXSafetyWalletDepositCurrencyList();
          }).then((value) {
        if (value != null) {
          try {
            MSXWalletUserBalanceModel balanceModel =
                value[MSXConstant.depositCoinKey];
            MSXWalletsChainInfoModel chainModel = value[MSXConstant.depositChainKey];
            context.push(
                MSXWalletMainRouters.walletSpotSafetyWalletDepositPagePath,
                extra: {
                  MSXConstant.depositCoinKey: balanceModel,
                  MSXConstant.depositChainKey: chainModel,
                });
          } catch (_) {}
        }
      });
    });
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
    return controller.walletSafetyInfo.value?.openStatus == 1 && controller.walletSafetyInfo.value?.bindStatus == 1;
  }


  //显示激活的弹窗
  void showActiveDialog(){
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXActiveAutoDepositWidget(
          confirmCallback: (){
            context.pop();
            //fa2认证
              getFaCheckItem(faBizType: MSXFaBizType.safetyWalletAsset.value)
                  .then((value) {
                MSXSecurityAuthenticationRouters().flutterPushToAuth(context,
                    faBizType: MSXFaBizType.safetyWalletAsset,
                    model: value,
                    puzzleValidateString: "",
                    ifCloseLastPage: true,
                );

              });
          },
        ));
  }

  @override
  void onClose() {
    MSXImmersiveHelper.restoreDefaultStatusBar();
    if (Get.isRegistered<MSXSafetyWalletDepositController>()) {
      Get.delete<MSXSafetyWalletDepositController>();
    }
    refreshController.dispose();
    flickManager?.dispose();
    _eventSubscription?.cancel();
    super.onClose();
  }
}
