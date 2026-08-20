import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/webview/widget/dapp_appbar.dart';
import 'package:msx/msx_web3_wallet/webview/widget/dapp_bottom_bar.dart';
import 'package:msx/msx_web3_wallet/webview/widget/dapp_webview.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_constant/msx_web3_constant.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';

class MSXInitRequest {
  DappModel dAppData;

  MSXInitRequest(this.dAppData);
}

class Web3DAppWebViewPageController extends MSXBaseController {
  final dapp = Get.find<DappController>();
  final RxString openDappType = MSXOpenDappType.manual_input.value.obs;
}

class Web3DAppWebViewPage extends StatefulWidget {
  final MSXInitRequest initRequest;
  final String connectType;

  const Web3DAppWebViewPage({
    Key? key,
    required this.initRequest,
    required this.connectType,
  }) : super(key: key);

  @override
  MSX_DappPageState createState() => MSX_DappPageState();
}

class MSX_DappPageState extends MSXBaseState<Web3DAppWebViewPage, Web3DAppWebViewPageController> {
  Web3DAppWebViewPageController? createController() => Web3DAppWebViewPageController();

  @override
  void onReady() {
    controller.dapp.dAppData.value = widget.initRequest.dAppData;
    controller.dapp.preProcessUri.value ??= WebUri(widget.initRequest.dAppData.url);
    controller.openDappType.value = widget.connectType;
    super.onReady();
  }

  @override
  void onClose() {
    controller.dapp.disposeWebView();
    super.onClose();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return DAppAppBar(
      onClose: _onClose,
      onSearch: _onSearch,
    );
  }

  @override
  Widget? buildBottomNavigationBar(BuildContext context) {
    return BottomNavBar();
  }

  @override
  Widget buildBody(BuildContext context) {
    var url = widget.initRequest.dAppData.url;
    return Stack(
      children: [
        DappWebView(initUri: WebUri(url)),
        _buildLoadProgressUI(),
      ],
    );
  }

  /// 网页加载进度条
  Widget _buildLoadProgressUI() {
    return Obx(() {
      var progress = controller.dapp.loadProgress.value;
      return AnimatedOpacity(
        curve: Curves.easeOut,
        opacity: progress == 100 ? 0 : 1.0,
        duration: progress == 100 ? 400.milliseconds : 0.milliseconds,
        child: Container(
          color: context.cvColors().main,
          height: 2,
          width: MediaQuery.of(context).size.width * (progress / 100.0),
        ),
      );
    });
  }

  _onClose() async {
    context.pop();
  }

  _onSearch() async {
    controller.openDappType.value = MSXOpenDappType.manual_input.value;
    context.push(MSXWeb3WalletsRouters.web3WalletDAppSearch);
  }
}
