import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

class BottomNavBar extends StatefulWidget {
  const BottomNavBar({
    Key? key,
  }) : super(key: key);

  @override
  State<BottomNavBar> createState() => _DAppBottomBarState();
}

class _DAppBottomBarState extends State<BottomNavBar> {
  final dapp = Get.find<DappController>();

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
    return SafeArea(
      top: false,
      maintainBottomViewPadding: true,
      child: Container(
        height: 49,
        child: Column(
          children: [
            Divider(
              color: context.cvColors().divideFirstLine,
              height: 1,
            ),
            Obx(() {
              var progress = dapp.loadProgress.value;
              var refreshNav = dapp.refreshWebViewNav.value;
              return Row(
                children: buildNavButton(),
              );
            })
          ],
        ),
      ),
    );
  }

  List<Widget> buildNavButton() {
    List<Widget> buttons = [];
    buttons.add(FutureBuilder<bool>(
        future: dapp.webViewController?.canGoBack() ?? Future(() => false),
        builder: (ctx, shotdata) {
          Color color =
              shotdata.data ?? false ? context.cvColors().iconFillColor : context.cvColors().textDisable;
          return IconButton(
            padding: EdgeInsets.zero,
            icon: SvgPicture.asset(
              MsximageAsset.assetSvgMsxWeb3WebviewArrowLeft,
              colorFilter: ColorFilter.mode(color, BlendMode.srcATop),
              width: MSXUIConstants.px_20,
              height: MSXUIConstants.px_20,
            ),
            onPressed: shotdata.data ?? false
                ? () async {
                    await dapp.webViewController?.goBack();
                  }
                : null,
          );
        }));
    buttons.add(SizedBox(
      width: 60,
    ));
    buttons.add(FutureBuilder<bool>(
        future: dapp.webViewController?.canGoForward() ?? Future(() => false),
        builder: (ctx, shotdata) {
          Color color =
              shotdata.data ?? false ? context.cvColors().iconFillColor : context.cvColors().textDisable;
          return IconButton(
            padding: EdgeInsets.zero,
            icon: SvgPicture.asset(
              MsximageAsset.assetSvgMsxWeb3WebviewArrowRight,
              colorFilter: ColorFilter.mode(color, BlendMode.srcATop),
              width: MSXUIConstants.px_20,
              height: MSXUIConstants.px_20,
            ),
            onPressed: shotdata.data ?? false
                ? () async {
                    await dapp.webViewController?.goForward();
                  }
                : null,
          );
        }));
    buttons.add(Expanded(child: SizedBox()));
    buttons.add(
      IconButton(
        padding: EdgeInsets.zero,
        icon: SvgPicture.asset(
          MsximageAsset.assetSvgMsxWeb3WebviewReload,
          colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
          width: MSXUIConstants.px_20,
          height: MSXUIConstants.px_20,
        ),
        onPressed: () async {
          _reload(context);
        },
      ),
    );
    buttons.add(SizedBox(
      width: 60,
    ));
    buttons.add(
      IconButton(
        padding: EdgeInsets.zero,
        icon: SvgPicture.asset(
          MsximageAsset.assetSvgMsxWeb3WebviewCopy,
          colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
          width: MSXUIConstants.px_20,
          height: MSXUIConstants.px_20,
        ),
        onPressed: () async {
          _copy(context);
        },
      ),
    );

    return buttons;
  }

  _reload(BuildContext context) {
    dapp.webViewController?.reload();
  }

  _copy(BuildContext context) async {
    WebUri? uri = dapp.preProcessUri.value ?? dapp.currentVisibleUri.value ?? dapp.currentProcessUri.value;
    String? urlStr = uri.toString();
    await Clipboard.setData(ClipboardData(text: urlStr));
    XCMToast.success(context.l10n().copy_success);
  }
}
