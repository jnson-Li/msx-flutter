import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_change_chain_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class DAppAppBar extends AppBar {
  final VoidCallback? onClose;
  final VoidCallback? onSearch;

  DAppAppBar({
    Key? key,
    this.onClose,
    this.onSearch,
  }) : super(key: key);

  @override
  State<DAppAppBar> createState() => MSX_DAppAppBarState();
}

class MSX_DAppAppBarState extends State<DAppAppBar> {
  final dapp = Get.find<DappController>();
  final controller = Get.find<MSXWalletHomeTabWalletController>();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MSXJCAppBar(
      title: null,
      titleLeft: true,
      titleWidth: kJCScreenUtil.screenWidth,
      titleWidget: _buildTitleContent(),
    );
  }

  Widget _buildTitleContent() {
    return Container(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(() {
            WebUri? uri = dapp.preProcessUri.value ??
                dapp.currentVisibleUri.value ??
                dapp.currentProcessUri.value;
            String? urlStr = simpleHost(uri);
            return Expanded(
                child: Container(
              margin: const EdgeInsets.only(left: 16, right: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  width: 0.5,
                  color: context.cvColors().divideFirstLine,
                ),
              ),
              height: 32,
              alignment: Alignment.center,
              child: Text(
                urlStr ?? '',
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXUIConstants.fontWeight500),
              ),
            ).onTap(() {
              widget.onSearch?.call();
            }));
          }),
          Obx(() {
            return InkWell(
              onTap: () {
                showChangeChainWidget(
                  context,
                  selectChainId: controller.selectChainId.value,
                ).then((chainId) async {
                  if (chainId != null) {
                    var injectChainInfo = MSXChainService.ins
                        .findChainInfoById(chainId: chainId);
                    controller.changeDiffChain(chainId);
                    dapp.changeInjectChain(context, injectChainInfo!);
                  }
                });
              },
              child: Visibility(
                  visible: !dapp.currentProcessHideAppBarChainIcon.value,
                  child: Image.asset(controller.chainImg.value,
                      width: 20, height: 20)),
            ).extStyle(margin: const EdgeInsets.only(left: 0, right: 20));
          }),
        ],
      ),
    );
  }

  // 处理显示内容。
  // 例如 app.uniswap.org/#/swap?chain=mainnet 只显示 uniswap.org
  // 先去掉/后边的东西
  String? simpleHost(WebUri? uri) {
    if (uri == null) return null;
    String host = uri.host;

    // ip
    if (RegExp('([0-9]{1,3}\.){3}[0-9]{1,3}').hasMatch(host)) {
      if (uri.port != 80 && uri.port != 443) {
        return "$host:${uri.port}";
      }
      return host;
    }

    List<String> segs = host.split('.');
    if (segs.length > 2) {
      /// 取最后两个
      return segs.sublist(segs.length - 2).join('.');
    } else {
      return host;
    }
  }
}
