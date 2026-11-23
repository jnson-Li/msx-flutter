import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

class MSXWebViewFail extends StatelessWidget {
  final String? initUri;
  final bool showBackButton;

  MSXWebViewFail({super.key, this.initUri, this.showBackButton = true});

  final controller = Get.find<MSXWebViewController>();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        alignment: Alignment.center,
        color: context.cvColors().bgFirst,
        child: Stack(
          children: [
            if (showBackButton)
              Positioned(
                top: 0,
                left: 0,
                child: SafeArea(
                  bottom: false,
                  child: IconButton(
                    onPressed: () => context.popHybrid(),
                    icon: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsIconBack),
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcATop,
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  const Spacer(),
                  SvgPicture.asset(MsximageAsset.assetSvgMsxIconsWifiOffTurnOff,
                      width: 64, height: 64),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n().webview_load_fail,
                    style: context.cvColors().textFirst.s20W600,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n().webview_load_again,
                    style: context.cvColors().textSecond.s14W400,
                  ),
                  const Spacer(),
                  MSXCommonButton(
                    context.l10n().auth_retry,
                    onTap: () {
                      controller.currentProcessUriRespError.value = null;
                      controller.loadUrl(controller.preProcessUri.value ??
                          controller.currentProcessUri.value ??
                          controller.sourceUrl);
                    },
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
