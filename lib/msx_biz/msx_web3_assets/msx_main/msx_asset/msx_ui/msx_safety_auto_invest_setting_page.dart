import 'dart:io';

import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_error_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_constant.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_utils/msx_show_time_dialog_util.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_auto_invest_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_home_asset_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_active_auto_deposit_item.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_auto_deposit_dialog_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_circle_indicator_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_common2_dialog_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_common_animate_dialog_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_asset_logo.dart';

class MSXSafetyAutoInvestSettingPage extends StatefulWidget {
  const MSXSafetyAutoInvestSettingPage({super.key, required this.safetyId});

  final int safetyId;

  @override
  State<MSXSafetyAutoInvestSettingPage> createState() =>
      MSX_SafetyAutoInvestSettingPageState();
}

class MSX_SafetyAutoInvestSettingPageState extends MSXWalletBaseState<
    MSXSafetyAutoInvestSettingPage, MSXSafetyAutoInvestController> {
  late RefreshController refreshController;

  bool _hasShownPopup = false;



  @override
  void onInit() {
    super.onInit();
    refreshController = RefreshController();
  }

  @override
  void onReady(){
    super.onReady();
    controller.safetyWalletId.value = widget.safetyId;
    getAllData();
    _checkAndShowCard();
    _checkAndShowPopup();
  }

  Future getAllData({bool refresh = false}) async{
    await controller.getSafetyStatus();
    await controller.getListAutoDepositList(safetyWalletId: controller.safetyWalletId.value,isLoading: !refresh,isRefresh:refresh);
  }

  @override
  bool get resizeToAvoidBottomInset => true;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().safety_wallet_auto_invest_setting,
      actions: [
        InkWell(
          onTap: () {
            _showAutoDepositDialog(index: 1);
          },
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxSpotCommonEmptyTipIcon,
                noDark: true),
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(
                context.cvColors().textFirst, BlendMode.srcIn),
          ),
        )
      ],
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final isKeyboardVisible = keyboardHeight > 0;

    return Container(
        padding:  EdgeInsets.only(
          top: 24,
        ),
        margin: EdgeInsets.only(bottom: isKeyboardVisible && Platform.isIOS ? 50 : 0),
        child: Obx((){

          if (controller.depositLoadState.value == MSXLoadState2.error) {
            return MSXCommonListErrorWidget(onClick: () {
              controller.getListAutoDepositList(safetyWalletId: controller.safetyWalletId.value,isLoading: true, isRefresh: true);
            });
          }


          // 加载状态
          if (controller.depositLoadState.value == MSXLoadState2.loading &&
              controller.listDeposit.isEmpty) {
            return _buildLoadingView();
          }


          if (controller.listDeposit.isEmpty) {
            return SmartRefresher(
              controller: refreshController,
              enablePullDown: true,
              enablePullUp: false,
              onRefresh: () async {
                await controller.getListAutoDepositList(safetyWalletId: controller.safetyWalletId.value, isRefresh: true);
                refreshController.refreshCompleted();
              },
              child: Center(
                child: MSXCommonListEmptyWidget(
                  emptyTitle: "",
                  emptyContent: context.l10n().no_data,
                ),
              ),
            );
          }

          return SmartRefresher(
              controller: refreshController,
              enablePullUp: controller.depositHasMore.value,
              enablePullDown: true,
              onRefresh: () async {
                await getAllData(refresh: true);
                refreshController.refreshCompleted();
                refreshController.loadComplete();
              },
            onLoading: () async {

              if (!controller.depositHasMore.value) {
                refreshController.loadNoData();
                return;
              }
              await controller.getListAutoDepositList(safetyWalletId: controller.safetyWalletId.value,isLoadMore: true);

              if (controller.depositHasMore.value) {
                refreshController.loadComplete();
              } else {
                refreshController.loadNoData();
              }
            },
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx((){
                        return Visibility(
                            visible: controller.visLearnMoreView.value,
                            child:Container(
                              margin: const EdgeInsets.symmetric(horizontal: 16),
                              child: Stack(
                                children: [
                                  Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8.0, horizontal: 12.0),
                                      decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(8),
                                          color: context.cvColors().bgOrange),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                              flex: 1,
                                              child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    context.l10n().safety_wallet_auto_invest_feature,
                                                    style: context.font14().copyWith(
                                                        fontWeight: MSXFontWeightXT.w500,
                                                    color: Colors.transparent),
                                                  ),
                                                  const SizedBox(
                                                    height: 2,
                                                  ),
                                                  Text(
                                                    context.l10n().safety_wallet_auto_invest_feature_tips,
                                                    style: context.font12().copyWith(
                                                        color: Colors.transparent),
                                                  ),
                                                  const SizedBox(
                                                    height: 5,
                                                  ),
                                                  InkWell(
                                                    onTap: () {
                                                      _showAutoDepositDialog(index: 1);
                                                    },
                                                    child: Text(
                                                      context.l10n().safety_wallet_learn_more,
                                                      style: context.font12().copyWith(
                                                          color: Colors.transparent),
                                                    ),
                                                  ),
                                                ],
                                              )),
                                          const SizedBox(
                                            width: 18,
                                          ),

                                        ],
                                      )),
                                  // Positioned(
                                  //     right: 0,
                                  //     bottom: 0,
                                  //     child: SvgPicture.asset(
                                  //       context.asset(
                                  //           MsximageAsset.assetSvgMsxSpotAutoDepositLogoIcon,
                                  //           noDark: false),
                                  //       width: 60,
                                  //       height: 75,
                                  //     )
                                  // ),

                                  Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8.0, horizontal: 12.0),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                              flex: 1,
                                              child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    context.l10n().safety_wallet_auto_invest_feature,
                                                    style: context.font14().copyWith(
                                                        fontWeight: MSXFontWeightXT.w500),
                                                  ),
                                                  const SizedBox(
                                                    height: 2,
                                                  ),
                                                  Text(
                                                    context.l10n().safety_wallet_auto_invest_feature_tips,
                                                    style: context.font12().copyWith(
                                                        color: context
                                                            .cvColors()
                                                            .textThird),
                                                  ),
                                                  const SizedBox(
                                                    height: 5,
                                                  ),
                                                  InkWell(
                                                    onTap: () {
                                                      _showAutoDepositDialog(index: 1);
                                                    },
                                                    child: Text(
                                                      context.l10n().safety_wallet_learn_more,
                                                      style: context.font12().copyWith(
                                                          color: context
                                                              .cvColors()
                                                              .main),
                                                    ),
                                                  ),
                                                ],
                                              )),
                                          const SizedBox(
                                            width: 18,
                                          ),
                                          InkWell(
                                            onTap: () async {
                                              ///关闭card
                                              controller.visLearnMoreView.value =
                                              ! controller.visLearnMoreView.value;
                                              MSXShowTimeDialogUtil.updateLastPopupTime(popupKey: MSXConstant.toAutoDepositDialog24HCardKey);
                                            },
                                            child: SvgPicture.asset(
                                              context.asset(MsximageAsset.assetSvgMsxIconsClose,
                                                  noDark: true),
                                              width: 16,
                                              height: 16,
                                              colorFilter: ColorFilter.mode(
                                                  context.cvColors().iconFillColor,
                                                  BlendMode.srcIn),
                                            ),
                                          )
                                        ],
                                      )),
                                ],
                              ),
                            )
                        );
                      }),
                      Obx((){
                        return Visibility(
                            visible: controller.visLearnMoreView.value,
                            child:const SizedBox(
                              height: 30,
                            )
                        );
                      }),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () {
                                _showAllCurrencyDialog();
                              },
                              child: Stack(
                                children: [
                                  Text(
                                    context.l10n().safety_wallet_all_currency,
                                    style: context.font14().copyWith(
                                      fontWeight: MSXFontWeightXT.w500,
                                    ),
                                  ),
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: -1,
                                    child: CustomPaint(
                                      painter: MSXDashedUnderlinePainter(
                                        color: context.cvColors().textThird,
                                        strokeWidth: 2,
                                        dashWidth: 3,
                                        dashSpace: 2,
                                      ),
                                      size: const Size(double.infinity, 1),
                                    ),
                                  )
                                ],
                              ),
                            ),
                            const Spacer(),
                            Obx(() {
                              return MSXJCSwitch(
                                onToggle: (isOpened) async{

                                  var result = await controller.setSwitch(isOpen: !controller.openAll.value,isSingleCoin: false);

                                  if(result != 2){
                                    
                                    Get.find<MSXSafetyHomeAssetController>().getSafetyStatus();

                                    XCMToast.success(context.l10n().set_success);
                                  }else {
                                    XCMToast.error(context.l10n().set_fail);
                                  }
                                },
                                value: controller.openAll.value,
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(
                        height: 16,
                      ),
                    ],
                  ),
                ),
                Obx((){
                  return SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        var item = controller.listDeposit[index];
                    return MSXActiveAutoDepositItem(
                          model: item,
                          amountCallback: (mId, mAmount, mTime) async {
                            try {
                              bool result = await controller.setEditItem(
                                  id: mId, amount: mAmount, time: mTime);
                              if (result) {
                                XCMToast.success(context.l10n().set_success);
                              } else {
                                XCMToast.error(context.l10n().set_fail);
                              }
                              return result;
                            } catch (e) {
                              XCMToast.error(context.l10n().set_fail);
                              return false;
                            }
                          },
                          timeCallback: (mId, mAmount, mTime) async {
                            try {
                              bool result = await controller.setEditItem(
                                  id: mId, amount: mAmount, time: mTime);
                              if (result) {
                                XCMToast.success(context.l10n().set_success);
                              } else {
                                XCMToast.error(context.l10n().set_fail);
                              }
                              return result;
                            } catch (e) {
                              XCMToast.error(context.l10n().set_fail);
                              return false;
                            }
                          },
                          switchCallback: (itemId, value) async {
                            try {
                              var result = await controller.setSwitch(
                                  isOpen: value,
                                  isSingleCoin: true,
                                  currencyId: itemId);

                              if(result != 2){
                                Get.find<MSXSafetyHomeAssetController>().getSafetyStatus();

                                XCMToast.success(context.l10n().set_success);
                                return true;
                              }else {
                                XCMToast.error(context.l10n().set_fail);
                                return false;
                              }

                            } catch (e) {
                              XCMToast.error(context.l10n().safety_wallet_open_fail);
                              return false;
                            }
                          },
                        );
                      }, childCount: controller.listDeposit.length));
                })
              ]));
        })
        );
  }


  //24小时弹窗
  Future<void> _checkAndShowPopup() async {
    if (_hasShownPopup) return;
    final shouldShow = await MSXShowTimeDialogUtil.shouldShow24HourPopup(MSXConstant.toAutoDepositDialog24HDialogKey,);
    if (shouldShow) {
      _hasShownPopup = true;
      _showAutoDepositDialog(index: 0);
    }
  }

  //关闭后24小时card的
  Future<void> _checkAndShowCard() async {
    final shouldShowView = await MSXShowTimeDialogUtil.shouldShowButtonAfter24Hour(
      MSXConstant.toAutoDepositDialog24HCardKey,
    );
    controller.visLearnMoreView.value = shouldShowView;
  }

  void _showAutoDepositDialog({required int index}) {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXCommon2DialogWidget(
          needHeaderLine: false,
            needHeaderMargin: false,
            widgets: Column(
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.only(topLeft: Radius.circular(10),topRight:Radius.circular(10)),
                      child: Image.asset(
                        context.asset(
                            MsximageAsset.assetPngMsxWalletsSafetyWalletAutoInvestDialogBg),
                      ),
                    ),
                    Column(
                      children: [
                        const SizedBox(height: 20,),
                        Center(child: MSXSafetyAssetLogo(),),
                      ],
                    )
                  ],
                ),
                MSXAutoDepositDialogWidget(
                  index: index,
                ),
              ],
            )));
  }

  void _showAllCurrencyDialog() {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXCommon2DialogWidget(widgets:
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              width: double.infinity,
              child: Text(
                context.l10n().safety_wallet_all_currency_dialog_title,
                style: context.font18().copyWith(fontWeight: MSXFontWeightXT.w600),
              ),
            ),
            const SizedBox(
              height: 24,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MSXCircleIndicatorWidget(
                text:context.l10n().safety_wallet_all_currency_dialog_content1,
              )
            ),
            const SizedBox(
              height: 12,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MSXCircleIndicatorWidget(
                text: context.l10n().safety_wallet_all_currency_dialog_content2,
              )
            ),
            const SizedBox(
              height: 24,
            ),
          ],
        )
        ));
  }


  Widget _buildLoadingView() {
    return Center(child: SizedBox());
  }

  @override
  void onClose() {
    super.onClose();
    refreshController.dispose();
  }

  @override
  MSXSafetyAutoInvestController createController() {
    return MSXSafetyAutoInvestController();
  }
}
