import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_main.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_card/msx_controller/msx_cexcard_home_controller.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_new_landing.dart';

/// JuCard 首页
///controller 由父页面 MSXPayMainPage 预先创建和管理
class MSXCardHomePage extends StatelessWidget {
  const MSXCardHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXCardHomeController>(tag: 'jucard_home');

    return LifecycleWrapper(
      onLifecycleEvent: (event) => _onLifecycleEvent(event, controller),
      child: Obx(() {
        final state = controller.applyState.value;
        return Scaffold(
          backgroundColor: context
              .cvColors()
              .bgSecond,
          body: state == 3 ? const MSXCardMain() :  MSXCardNewLandingPage(applyState: state,),
        );
      }),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event,
      MSXCardHomeController controller) {
    // 只处理需要的生命周期事件
    if (event == LifecycleEvent.active) {
      // 页面激活时刷新状态（不显示 loading）
      if (controller.isInitialized.value && MSXUserInfoManager().isLogin()) {
        controller.refreshCardState();
      }
    }
  }
}
