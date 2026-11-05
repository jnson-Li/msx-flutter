import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_event/msx_cexpay_move_event.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_home_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_main/msx_controller/msx_pay_main_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_main/msx_widget/msx_pay_bottom_bar.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';

import 'package:msx/msx_pay/msx_discover/msx_discover_landing.dart';
import 'package:msx/msx_pay/msx_card/msx_controller/msx_cexcard_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';
import 'package:msx/msx_pay/msx_pay/msx_transfer/msx_pay_transfer_main_page.dart';

class MSXPayMainPage extends StatefulWidget {
  final String? qrcode;
  final int defaultPageIndex;

  const MSXPayMainPage({Key? key, this.qrcode, this.defaultPageIndex = 0}) : super(key: key);

  @override
  MSX_JuPayMainPageState createState() => MSX_JuPayMainPageState();
}

class MSX_JuPayMainPageState extends State<MSXPayMainPage> with SingleTickerProviderStateMixin {
  // initialize need param
  late List<Widget> _pages = [];
  late List<MSXPayBottomBarTabItem> _tabs = [];
  late TabController _tabController;

  // quick function need param
  int transferIndex = 0;
  ValueNotifier<int> menuNotifier = ValueNotifier(0);
  MSXPayMainController? _msxPayMainController;

  @override
  void initState() {
    // 使用传入的 defaultPageIndex 初始化选中的 Tab
    _initializePage();
    _tabController.index = widget.defaultPageIndex.clamp(0, _pages.length);
    _preloadCardState();
    _msxPayMainController = Get.put(MSXPayMainController());
    super.initState();
  }

  @override
  void dispose() {
    _tabController.dispose();
    // 清理 JuCard controller，防止内存泄漏
    Get.delete<MSXCardHomeController>(tag: 'jucard_home');
    Get.delete<MSXPayMainController>();
    super.dispose();
  }

  void _initializePage() {
    _pages = [
      MSXPayHomePage(qrcode: widget.qrcode, callBack: _onMenuClick),
      const MSXCardHomePage(),
      ValueListenableBuilder<int>(
        valueListenable: menuNotifier,
        builder: (_, transferIndex, __) {
          return MSXPayTransferMainPage(transferIndex);
        },
      ),
      const MSXPayDiscoverLandingPage(
        index: 3,
      ),
    ];

    _tabController = TabController(length: _pages.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
      }
    });
  }

  void _initializeTabs() {
    _tabs = [
      MSXPayBottomBarTabItem(
          iconPath: MsximageAsset.assetSvgMsxJupayHome, label: context.l10n().msx_pay_tab_home),
      MSXPayBottomBarTabItem(
          iconPath: MsximageAsset.assetSvgMsxJupayHomeCard, label: context.l10n().msx_pay_tab_card),
      MSXPayBottomBarTabItem(
          iconPath: MsximageAsset.assetSvgMsxJupayHomeTransfer, label: context.l10n().msx_pay_tab_transfer),
      MSXPayBottomBarTabItem(
          iconPath: MsximageAsset.assetSvgMsxJupayHomeDiscover, label: context.l10n().msx_pay_tab_discover),
    ];
  }

  ///首页切换按钮点击啊
  void _onMenuClick(MSXPayFeatureId juPayFeatureId) {
    if (juPayFeatureId.name == MSXPayFeatureId.transfer.name) {
      setState(() {
        menuNotifier.value = 0;
        _tabController.index = 2;
      });
      eventBus.fire(MSXpayMoveEvent(MSX_PAY_HOME_TRANSFER));
    } else if (juPayFeatureId.name == MSXPayFeatureId.remittance.name) {
      setState(() {
        menuNotifier.value = 1;
        _tabController.index = 2;
      });
      eventBus.fire(MSXpayMoveEvent(MSX_PAY_HOME_REMITTANCE));
    }
  }

  /// 预加载卡片状态
  void _preloadCardState() {
    // 提前创建 controller 并初始化数据
    final controller = Get.put(MSXCardHomeController(), tag: 'jucard_home');
    controller.initCardState();
  }

  void _setupBeforeBuild() {
    if (_tabs.isEmptyOrNull) {
      _initializeTabs();
    }
    if (_pages.isEmptyOrNull) {
      _initializePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    _setupBeforeBuild();
    return SafeArea(
      top: false,
      bottom: Platform.isAndroid,
      child: Scaffold(
        extendBody: true,
        body: TabBarView(
          controller: _tabController,
          children: _pages,
          physics: const NeverScrollableScrollPhysics(),
        ),
        bottomNavigationBar: MSXPayBottomBar(
          tabs: _tabs,
          activeColor: context.cvColors().main,
          selectedIndex: _tabController.index,
          onTabSelected: (index) {
            if (index == 2) {
              if (Get.isRegistered<MSXJpRemittanceController>()) {
                Get.find<MSXJpRemittanceController>().refreshAvalibleAmount();
              }
            }
            _msxPayMainController?.currentIndex.value = index;
            setState(() {
              _tabController.index = index;
            });
          },
        ),
      ),
    );
  }
}
