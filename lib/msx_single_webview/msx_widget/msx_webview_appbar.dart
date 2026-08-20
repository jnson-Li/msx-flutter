import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXWebViewAppBar extends AppBar {
  final VoidCallback? onClose;

  MSXWebViewAppBar({
    Key? key,
    this.onClose,
  }) : super(key: key);

  @override
  State<MSXWebViewAppBar> createState() => MSX_DAppAppBarState();
}

class MSX_DAppAppBarState extends State<MSXWebViewAppBar> {
  final webViewController = Get.find<MSXWebViewController>();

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
    return Obx(() {
      if (webViewController.needHideNav.value) {
        return const SizedBox();
      }

      return Padding(
          padding: EdgeInsets.symmetric(horizontal: webViewController.safeArea.value ? 0 : 20),
          child: MSXJCAppBar(
            onWillPop: () {
                ///不想回退页面
               if(webViewController.isBackToFinish.value){
                 if (mounted) {
                   context.popHybrid();
                 }
                 return false;
               }
              webViewController.webViewController.canGoBack().then((canBack) {
                if (canBack) {
                  webViewController.webViewController.goBack();
                  webViewController.needFullScreen.value = false;
                  webViewController.needHideNav.value = webViewController.forceHideNav ?? false;
                  webViewController.safeArea.value = true;
                } else {
                  if (mounted) {
                    context.popHybrid();
                  }
                }
              });
              return false;
            },
            titleWidget: Container(),
            actions:webViewController.isBackToFinish.value?[Container()]:_buildActions(),
          ));
    });
  }

  List<Widget> _buildActions() {
    if (!webViewController.canBack.value) {
      if (webViewController.isEnableShare.value) {
        return [_buildClose(), _buildShare()];
      } else {
        return [_buildClose()];
      }
    } else {
      if (webViewController.isEnableShare.value) {
        return [_buildShare()];
      } else {
        return [];
      }
    }
  }

  Widget _buildShare() {
    return InkWell(
      onTap: () {
        MSXHostAppRepository().hostAppInfoApi.shareSocial(1, webViewController.currentProcessUri.value, null, 1);
      },
      child: Container(
        padding: const EdgeInsetsDirectional.all(10),
        child: SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxKShare),
          width: 20,
          height: 20,
          colorFilter: ColorFilter.mode(
            context.cvColors().textFirst,
            BlendMode.srcATop,
          ),
        ),
      ),
    );
  }

  Widget _buildClose() {
    return InkWell(
      onTap: () {
        context.popHybrid();
      },
      child: Container(
        padding: const EdgeInsetsDirectional.all(10),
        child: SvgPicture.asset(
          context.assetNoDark(MsximageAsset.assetSvgMsxIconsClose),
          width: 20,
          height: 20,
          colorFilter: ColorFilter.mode(
            context.cvColors().textFirst,
            BlendMode.srcATop,
          ),
        ),
      ),
    );
  }
}
