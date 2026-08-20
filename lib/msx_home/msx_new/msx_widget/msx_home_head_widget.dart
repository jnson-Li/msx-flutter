import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_item.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_deposit/msx_controller/msx_home_deposit_guide_controller.dart';
import 'package:msx/msx_home/msx_deposit/msx_widget/msx_deposit_guide_group.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_balance_view.dart';

class MSXHomeHeadWidget extends StatefulWidget {
  static MSXHomeDepositGuideController? myController;

  const MSXHomeHeadWidget({super.key});

  @override
  State<MSXHomeHeadWidget> createState() => MSXHomeHeadWidgetState();
}

class MSXHomeHeadWidgetState extends State<MSXHomeHeadWidget> {
  late MSXHomeDepositGuideController controller;

  @override
  void initState() {
    ///显示充值引导
    try {
      if (!Get.isRegistered<MSXHomeDepositGuideController>()) {
        controller =
            Get.put(MSXHomeDepositGuideController(), permanent: true);
      } else {
        controller = Get.find<MSXHomeDepositGuideController>();
      }
    } catch (e) {
      controller = Get.put(MSXHomeDepositGuideController(), permanent: true);
    }
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
          try{
            controller.requestServerTimeAndDepositActive();
            if(controller.pageType.value==HOME_HEAD_ASSETS){
            ///处理切换账户首页总资产不刷新
            MSXHomeBalanceView.myController?.refreshBalance();
            }
          }catch(_){
        }
      }
    });
    MSXHomeHeadWidget.myController = controller;
    controller.requestServerTimeAndDepositActive();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => getHomeVisbleWidget());
  }

  Widget getHomeVisbleWidget() {
    if(controller.pageType.value == HOME_HEAD_LOADING){
      return MSXWalletSpotHeaderShimmerWidget();
    } if (controller.pageType.value == HOME_HEAD_DEPOSIT_GUIDE) {
      return MSXDepositGuideGroup();
    } else {
      return MSXHomeBalanceView();
    }
  }


}
