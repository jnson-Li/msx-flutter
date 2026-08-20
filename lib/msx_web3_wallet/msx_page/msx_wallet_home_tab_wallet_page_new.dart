import 'dart:async';
import 'dart:math' as math;

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_hide_asset_entity.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_select_token_info_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_wallet_connect_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:reown_walletkit/walletkit_impl.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_constant_enum/msx_date_enum.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_change_crypto_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_wallet_common.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_asset_chart_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_change_account_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_change_chain_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_coin_item_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_render_img_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_setups_wallet_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_small_asset_chart_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_wallet_title_bar_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_entry_button_new.dart';

///钱包首页的 钱包tab页面
bool showPending = true;

class MSXWalletHomeTabWalletPageNew extends StatefulWidget {
  const MSXWalletHomeTabWalletPageNew({super.key});

  @override
  State<MSXWalletHomeTabWalletPageNew> createState() =>
      MSX_WalletHomeTabWalletPageNewState();
}

class MSX_WalletHomeTabWalletPageNewState extends MSXWalletBaseState<
    MSXWalletHomeTabWalletPageNew,
    MSXWalletHomeTabWalletController> with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late TabController _tabController;
  // late StreamSubscription _subscription;
  Timer? _timer;
  String langStr = "";

  final tabItemsTitle = showPending
      ? [
          MSXWeb3WalletTabType.COIN_TYPE, // 币种
          MSXWeb3WalletTabType.HISTORY, // 历史
          MSXWeb3WalletTabType.PENDING, //确认中
        ]
      : [
          MSXWeb3WalletTabType.COIN_TYPE, // 币种
          MSXWeb3WalletTabType.HISTORY, // 历史
        ];

  late ReownWalletKit? _walletKit;

  @override
  void onInit() {
    controller.refreshController = RefreshController(initialRefresh: false);
    _tabController = TabController(length: tabItemsTitle.length, vsync: this);
    _rotationController = AnimationController(
      duration: Duration(milliseconds: 500),
      vsync: this,
    );
    //轮训请求接口每5分钟一次
    _timer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      if (mounted) {
        controller.getAllChainList(needShowLoading: false);
      }
    });
    _initWalletKit();
    MSXWeb3AccountService.ins.isBackUp().then((value) {
      if (!value) {
        showUnSetUpProcess();
      }
    });
  }

  void _registerListeners() {
    _walletKit!.pairings.onSync.subscribe(_refreshState);
    _walletKit!.pairings.onUpdate.subscribe(_refreshState);
    _walletKit!.onSessionConnect.subscribe(_refreshState);
    _walletKit!.onSessionAuthRequest.subscribe(_refreshState);
  }

  void _unregisterListeners() {
    _walletKit!.pairings.onSync.unsubscribe(_refreshState);
    _walletKit!.pairings.onUpdate.unsubscribe(_refreshState);
    _walletKit!.onSessionConnect.unsubscribe(_refreshState);
    _walletKit!.onSessionAuthRequest.unsubscribe(_refreshState);
  }

  void _refreshState(dynamic event) async {
    setState(() {});
  }

  @override
  void onReady() {
    controller.setChartListData(context);
    controller.getInitData(context);
    super.onReady();

    langStr = MSXAppInfoManager().appInfo?.lang ?? "en";
  }

  Future<void> _initWalletKit() async {
    if (MSXWalletConnectService.ins.reownWalletKit == null ||
        MSXWalletConnectService.ins.isWalletConnectInitialized == false) {
      await MSXWalletConnectService.ins.initializeWalletConnectService();
      _walletKit = MSXWalletConnectService.ins.reownWalletKit;
    }
    _registerListeners();
  }


  @override
  Widget buildBody(BuildContext context) {
    return Column(
      children: [
        // MSXWeb3SwitchButton(
        //   fromWeb3: true,
        //   isWeb3MainPage: true,
        //   callback: () {
        //     context.push(MSXWeb3WalletsRouters.WEB3_SETTINGS);
        //   },
        // ),
        MSXWeb3SwitchButtonNew(
          fromWeb3: true,
          isWeb3MainPage: true,
          callback: () {
            context.push(MSXWeb3WalletsRouters.WEB3_SETTINGS);
          },
        ),
        Expanded(
            child: SmartRefresher(
          enablePullUp: false,
          enablePullDown: true,
          onRefresh: () {
            controller.getInitData(context);
          },
          controller: controller.refreshController,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 20, right: 20),
                    child: Obx(() {
                      return MSXWalletTitleBarWidget(
                        walletName: controller.walletName.value.length > 10
                            ? '${controller.walletName.value.substring(0, 10)}...'
                            : controller.walletName.value,
                        actionCopy: () {
                          if (controller.walletEntity.value != null) {
                            MSXWeb3AccountService.ins.isBackUp().then((value) {
                              if (!value) {
                                showUnSetUpProcess();
                              } else {
                                showDiffAccountDialog();
                              }
                            });
                          } else {
                            XCMToast.error("error");
                          }
                        },
                        changeWalletCallback: () {
                          context.push(MSXWeb3WalletsRouters.WEB3_ALL_ACCOUNT,
                              extra: {
                                MSXWeb3WalletsRouters.TOTAL_ASSET:
                                    controller.newTotalAsset.value,
                                MSXWeb3WalletsRouters.ASSET_UNI:
                                    controller.uni.value,
                                MSXWeb3WalletsRouters.EACH_WALLET_ASSET:
                                    controller.newEachWalletAssetMap
                              });
                        },
                        chainWidget: InkWell(
                            onTap: () {
                              showChangeChainWidget(context)
                                  .then((chainId) async {
                                if (chainId != null) {
                                  await controller.changeDiffChain(chainId);
                                }
                              });
                            },
                            child: MSXRenderImgWidget(
                                imgPath: controller.chainImg.value)),
                      );
                    }),
                  ),

                  const SizedBox(
                    height: 10,
                  ),

                  Row(
                    children: [
                      Expanded(
                          child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 20, right: 20),
                            child: Obx(() {
                              return RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                        text:
                                            "${MSXNumberUtils.visSymbol(controller.newCurrentAccountAssets.value) ? "\$" : ""}"
                                            "${MSXNumberUtils.totalAsset(controller.newCurrentAccountAssets.value)}",
                                        style: context.font30().copyWith(
                                            fontWeight: FontWeight.w700)),
                                    const WidgetSpan(
                                      child: SizedBox(
                                        width: 5,
                                      ),
                                    ),
                                    // TextSpan(text: controller.uni.value, style: context.h3().copyWith(fontWeight: FontWeight.w500)),
                                    // TextSpan(
                                    //     text: controller.uni.value, style: context.h3().copyWith(fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              );
                            }),
                          ),
                          Offstage(
                              offstage: controller.newSpots.isEmpty,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                    left: 20, right: 20, top: 10),
                                child: Obx(() {
                                  return Row(
                                    children: [
                                      Text(
                                        "${MSXNumberUtils.assetChange(controller.newAmount.value, needSymbol: false).contains("\$") ? "" : "${MSXNumberUtils.getSymbol(controller.newAmount.value)}\$"}"
                                        "${MSXNumberUtils.assetChange(controller.newAmount.value, needSymbol: false)}",
                                        style: context.font12().copyWith(
                                            color:
                                                MSXCommonUtils.limitPriceStrColor(
                                                    context,
                                                    controller.newAmount.value),
                                            fontWeight: MSXFontWeightXT.w500),
                                      ),
                                      const SizedBox(
                                        width: 2,
                                      ),
                                      Text(
                                        "(${MSXNumberUtils.assetChangeRate(controller.newRatePercent.value, needSymbol: true)}%)",
                                        style: context.font12().copyWith(
                                            color:
                                                MSXCommonUtils.limitPriceStrColor(
                                                    context,
                                                    controller
                                                        .newRatePercent.value),
                                            fontWeight: MSXFontWeightXT.w500),
                                      ),
                                      const SizedBox(
                                        width: 4,
                                      ),
                                      Text(
                                        "${(controller.chartTimeList.length > 0) ? controller.chartTimeList[controller.selectDateIndex.value].dateTxt : ''}",
                                        style: context.font12().copyWith(
                                            fontWeight: MSXFontWeightXT.w600,
                                            color:
                                                context.cvColors().textFirst),
                                      ),
                                    ],
                                  );
                                }),
                              )),
                        ],
                      )),
                      Obx(() {
                        if (controller.loadState.value == MSXLoadState.loading) {
                          return Center(
                            child: SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.0,
                                color: context.cvColors().main,
                              ),
                            ),
                          );
                        }

                        if (controller.newSpots.isEmpty) {
                          return const Center(
                            child: SizedBox(),
                          );
                        }
                        return InkWell(
                          onTap: () {
                            controller.visBigAssetChartLine.value = true;
                          },
                          child: Visibility(
                              visible: !controller.visBigAssetChartLine.value,
                              child: MSXSmallAssetChartWidget(
                                scale: 0.4,
                                list: controller.newSpots,
                                labTxtColor: context.cvColors().textFirst,
                              )),
                        );
                      }),
                      const SizedBox(
                        width: 20,
                      ),
                    ],
                  ),

                  //大折线图,
                  Obx(() {
                    return Visibility(
                        visible: controller.visBigAssetChartLine.value,
                        child: Column(
                          children: [
                            Container(
                              height: 200,
                              child: Obx(() {
                                if (controller.loadState.value ==
                                    MSXLoadState.loading) {
                                  return Center(
                                    child: SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.0,
                                        color: context.cvColors().main,
                                      ),
                                    ),
                                  );
                                }
                                if (controller.newSpots.isEmpty) {
                                  return const Center(
                                    child: MSXCommonListEmptyWidget(
                                      emptyTitle: "",
                                      emptyContent: "",
                                      margTop: 60,
                                    ),
                                  );
                                }
                                return Column(
                                  children: [
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    MSXAssetChartWidget(
                                      list: controller.newSpots,
                                      labTxtColor:
                                          context.cvColors().textFirst,
                                    ),
                                  ],
                                );
                              }),
                            ),
                            //日期选择
                            Container(
                              margin: const EdgeInsets.only(
                                  top: 16, bottom: 16, left: 25, right: 25),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  dateWidget(MSXDateType.oneDay, index: 0),
                                  dateWidget(MSXDateType.oneWeek, index: 1),
                                  dateWidget(MSXDateType.oneMonth, index: 2),
                                  dateWidget(MSXDateType.threeMoth, index: 3),
                                  dateWidget(MSXDateType.oneYear, index: 4),
                                ],
                              ),
                            ),

                            InkWell(
                              onTap: () {
                                controller.visBigAssetChartLine.value = false;
                              },
                              child: Transform.rotate(
                                  angle: math.pi,
                                  child: SvgPicture.asset(
                                    context.asset(
                                        MsximageAsset.assetSvgMsxThirdPayP2p,
                                        noDark: true),
                                    height: 24,
                                    colorFilter: ColorFilter.mode(
                                      context.cvColors().textFirst,
                                      BlendMode.srcIn,
                                    ),
                                  )),
                            )
                          ],
                        ));
                  }),

                  const SizedBox(
                    height: 25,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 20, right: 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        newButtonWidget(0),
                        newButtonWidget(1),
                        newButtonWidget(2),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 25,
                  ),
                  Container(
                    height: 1,
                    color: context.cvColors().borderGutter,
                  ),
                  const SizedBox(
                    height: 54,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 20, right: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n().web3_coin,
                          style: context
                              .font18()
                              .copyWith(fontWeight: FontWeight.w500),
                        ),
                        Row(
                          children: [
                            // InkWell(
                            //   onTap: showHiddenAssetsDialog,
                            //   child: SvgPicture.asset(
                            //     width: 17,
                            //     height: 17,
                            //     context.asset(MsximageAsset.assetSvgMsxWeb3HideAsset,
                            //         noDark: true),
                            //     colorFilter: ColorFilter.mode(
                            //         context.cvColors().textFirst,
                            //         BlendMode.srcATop),
                            //   ),
                            // ),
                            // SizedBox(width: 10),
                            InkWell(
                              onTap: () {
                                context.push(
                                    MSXWeb3WalletsRouters.WEB3_MANAGE_CRYPTO);
                              },
                              child: SvgPicture.asset(
                                width: 25,
                                height: 25,
                                context.asset(MsximageAsset.assetSvgMsxWeb3MoreImg,
                                    noDark: true),
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textFirst,
                                    BlendMode.srcATop),
                              ),
                            ),
                          ],
                        ),

                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 20,
                  )
                ],
              ),
            ),
            Obx(() {
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (controller.loadState.value == MSXLoadState.loading) {
                      return Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 20),
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: context.cvColors().main,
                          ),
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.only(left: 20, right: 20),
                      child: controller.newHomeTokenList.isNotEmpty
                          ? MSXCoinItemWidget(
                              chainInfo: controller.selectChainInfo.value,
                              model: controller.newHomeTokenList[index],
                              userId:
                                  controller.walletEntity.value?.userId ?? "",
                              account:
                                  controller.walletEntity.value?.account ?? 0,
                              clickCallback: () {
                                var tokenInfo = MSXSelectTokenInfo(
                                  chain: controller
                                          .selectChainInfo.value?.chainId
                                          .toString() ??
                                      "",
                                  userId:
                                      controller.walletEntity.value?.userId ??
                                          "",
                                  account:
                                      controller.walletEntity.value?.account ??
                                          0,
                                  tokenModel:
                                      controller.newHomeTokenList[index],
                                  address: controller.walletAddress.value,
                                  chainInfo: controller.selectChainInfo.value,
                                );

                                context.push(
                                    MSXWeb3WalletsRouters.WEB3_COIN_DEAL_RECORD,
                                    extra: {
                                      MSXWeb3WalletsRouters.SELECT_TOKEN_MODEL:
                                          tokenInfo
                                    });
                              },
                            )
                          : MSXCommonListEmptyWidget(
                              emptyTitle: "",
                              emptyContent: "",
                              margTop: 50,
                            ),
                    );
                  },
                  childCount: controller.loadState.value == MSXLoadState.loading
                      ? 1
                      : controller.newHomeTokenList.isEmpty
                          ? 1
                          : controller.newHomeTokenList.length,
                ),
              );
            }),
          ]),
        )),
      ],
    );
  }

  //日期选择
  Widget dateWidget(MSXDateType dateType, {required int index}) {
    return Obx(() {
      if (controller.chartTimeList.length <= 0) {
        return SizedBox();
      }

      return InkWell(
        onTap: () {
          dateClickEvent(dateType, selectIndex: index);
          controller.getHomeData(controller.selectDataType.value);
        },
        child: Container(
          height: 26,
          padding: const EdgeInsets.only(left: 10, right: 10),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: controller.chartTimeList[index].isSelect.value
                  ? context.cvColors().bgSecond
                  : null),
          child: Center(
            child: Text(
              controller.chartTimeList[index].dateTxt,
              style: context.font14().copyWith(
                    color: controller.chartTimeList[index].isSelect.value
                        ? context.cvColors().textFirst
                        : context.cvColors().textThird,
                  ),
            ),
          ),
        ),
      );
    });
  }

  void dateClickEvent(MSXDateType dateType, {required int selectIndex}) {
    if (selectIndex < 0 || selectIndex >= controller.chartTimeList.length)
      return;
    controller.selectDateIndex.value = selectIndex;
    controller.chartTimeList.forEach((item) => item.isSelect.value = false);
    controller.chartTimeList[controller.selectDateIndex.value].isSelect.value =
        true;
    switch (controller.selectDateIndex.value) {
      case 0:
        controller.selectDataType.value = "d1";
        break;
      case 1:
        controller.selectDataType.value = "w1";
        break;
      case 2:
        controller.selectDataType.value = "m1";
        break;
      case 3:
        controller.selectDataType.value = "m3";
        break;
      case 4:
        controller.selectDataType.value = "y1";
        break;
    }
  }

  Widget newButtonWidget(int type) {
    if (type == 0) {
      return Expanded(
          child: InkWell(
        onTap: () {
          //先选择代币，在进入页面
          if (controller.newTokenList.isNotEmpty) {
            MSXWeb3EventsTrackUtil.trackTransferStart(
                entry_point: MSXWeb3TransferEntryPoint.home_quick_send);
            showChangeCryptoist(context,
                tokenList: controller.newTokenList,
                chainInfo: controller.selectChainInfo.value,
                (tokenAddress, tokenPrice) {
              context.push(MSXWeb3WalletsRouters.WEB3_SEND_CRYPTO, extra: {
                MSXWeb3WalletsRouters.TOKEN_INFO: tokenAddress,
                MSXWeb3WalletsRouters.ENTRY_POINT:
                    MSXWeb3TransferEntryPoint.home_quick_send.value,
                MSXWeb3WalletsRouters.TOKEN_PRICE: tokenPrice
              });
            }, walletAddress: controller.walletAddress.value);
          } else {
            XCMToast.error(context.l10n().web3_without_assets);
          }
        },
        child: btnWidget(
            imgPath: MsximageAsset.assetSvgMsxWeb3SendImg, txt: context.l10n().send),
      ));
    } else if (type == 1) {
      return Expanded(
          child: InkWell(
        onTap: () {
          MSXWeb3AccountService.ins.isBackUp().then((value) {
            if (!value) {
              showUnSetUpProcess();
            } else {
              context.push(MSXWeb3WalletsRouters.WEB3_RECEVER_CRYPTO);
            }
          });
        },
        child: btnWidget(
            imgPath: MsximageAsset.assetSvgMsxWeb3ReceiveImg,
            txt: context.l10n().receive),
      ));
    } else {
      return Expanded(
          child: InkWell(
        onTap: () {
          context.push(MSXWeb3WalletsRouters.WEB3_DEAL_RECORD);
        },
        child: btnWidget(
            imgPath: MsximageAsset.assetSvgMsxWeb3DealHistory,
            txt: context.l10n().deal_record),
      ));
    }
  }

  Widget btnWidget({required String imgPath, required String txt}) {
    return Column(
      children: [
        SvgPicture.asset(
          width: 48,
          height: 48,
          context.asset(imgPath, noDark: true),
        ),
        const SizedBox(
          height: 5,
        ),
        Text(
          txt,
          style: context.font14().copyWith(fontWeight: FontWeight.w500),
          textAlign: TextAlign.center,
        )
      ],
    );
  }

  //没备份展示备份逻辑
  void showUnSetUpProcess() {
    showBackupWalletWidget(context, toBackup: () {
      Navigator.pop(context);
      inputPswAndNext();
    });
  }

  //输入密码，和进入下一步
  void inputPswAndNext() {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXCommonUtils.toNext(context, controller.chainType.value, psw,
          isBackups: true);
    });
  }

  //钱包地址弹窗
  void showDiffAccountDialog() {
    showCommonSelfWidgetDialog(
      context,
      MSXChangeAccountWidget(
        title: context.l10n().account_address,
        // chainList: controller.chainInfoListWithAll,
        chainList: MSXChainService().chainInfoList,
        walletData: controller.walletEntity.value!,
      ),
      maxHeightPercent: 0.45,
      isInputWidget: false,
    );
  }
  
  // 隐藏资产弹窗
  void showHiddenAssetsDialog() {
    controller.getHideAssetInfo();
    showCommonSelfWidgetDialog(
      context,
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Obx(() {
          return Stack(
            children: [
              Column(
                children: [
                  Padding(padding: EdgeInsets.only(bottom: 24),
                    child: Text(context.l10n().web3_hide_asset, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),)
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(context.l10n().web3_hide_small_asset),
                      Switch.adaptive(value: controller.hideAsset.value.lowValueHide,  activeColor: context.cvColors().textFirst, onChanged: (bool newValue) {
                        controller.setTokenSetting('lowValueHide', newValue);
                      })
                    ],
                  ),
                  // SizedBox(height: 10),
                  // Row(
                  //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  //   children: [
                  //     Text(context.l10n().web3_high_risk_asset),
                  //     Switch.adaptive(value: controller.hideAsset.value.highRiskHide, activeColor: context.cvColors().textFirst, onChanged: (bool newValue) async {
                  //       controller.setTokenSetting('highRiskHide', newValue);
                  //     })
                  //   ],
                  // )
                ]
              ),
              if (controller.hideAssetLoading.value)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 0,
                child:  Center(
                  child: SizedBox(
                    width: 35,
                    height: 35,
                    child: CircularProgressIndicator(
                      strokeWidth: 4.0,
                      color: context.cvColors().main,
                    ),
                  ),
                ),
              )
            ],
          );
        }),
      ),
      maxHeightPercent: 0.25,
      isInputWidget: false,
      onDismissed: () => {
        controller.getInitData(context)
      }
    );
  }

  @override
  MSXWalletHomeTabWalletController createController() {
    return MSXWalletHomeTabWalletController();
  }

  @override
  void onClose() {
    super.onClose();
    _tabController.dispose();
    _rotationController.dispose();
    // _subscription.cancel();
    _timer?.cancel();
    _unregisterListeners();
  }
}
