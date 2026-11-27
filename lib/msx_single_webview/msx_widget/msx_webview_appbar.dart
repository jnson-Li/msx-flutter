import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_navigation_safe_area.dart';

class MSXWebViewAppBar extends AppBar {
  final VoidCallback? onClose;

  // 外层预留高度必须与真实公共导航一致，避免正文覆盖返回按钮底部点击区。
  MSXWebViewAppBar({
    Key? key,
    this.onClose,
  }) : super(key: key);

  @override
  Size get preferredSize => Size.fromHeight(MSXNavigationSafeArea.toolbarExtent);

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
    // 窗口尺寸变化时刷新公共导航栏的圆角与返回按钮布局。
    MediaQuery.sizeOf(context);
    return Obx(() {
      if (webViewController.needHideNav.value) {
        return const SizedBox();
      }

      return Padding(
          padding: EdgeInsets.symmetric(
              horizontal: webViewController.safeArea.value ? 0 : 20),
          child: MSXJCAppBar(
            onWillPop: () {
              ///不想回退页面
              if (webViewController.isBackToFinish.value) {
                if (mounted) {
                  context.popHybrid();
                }
                return false;
              }
              webViewController.webViewController.canGoBack().then((canBack) {
                if (canBack) {
                  webViewController.webViewController.goBack();
                  webViewController.needFullScreen.value = false;
                  // goBack() 时将 hidNav 状态重置回入口 URL 的初始值：
                  // 由 controller 根据 sourceUrl 决定正确值，而非 view 层硬编码。
                  webViewController.resetHidNavOnGoBack();
                  webViewController.safeArea.value = true;
                } else {
                  if (mounted) {
                    context.popHybrid();
                  }
                }
              });
              return false;
            },
            // 展示配置标题或 H5 document.title，页面加载完成后由 controller 刷新
            title: webViewController.currentTitle.value,
            actions: [
              if (!webViewController.isBackToFinish.value &&
                  webViewController.isEnableShare.value)
                _buildShare(),
            ],
          ));
    });
  }

  Widget _buildShare() {
    return InkWell(
      onTap: () {
        MSXHostAppRepository()
            .hostAppInfoApi
            .shareSocial(1, webViewController.currentProcessUri.value, null, 1);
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
}

class MSXWebViewCloseButton extends StatelessWidget {
  const MSXWebViewCloseButton({
    super.key,
    required this.onPressed,
    this.color,
    this.useBackIcon = false,
  });

  // 固定返回按钮含 10dp 内边距，左侧预留 6dp 让箭头对齐 App 导航栏。
  static const fixedBackLeftInset = MSXUIConstants.px_6;

  final VoidCallback onPressed;
  final Color? color;
  final bool useBackIcon;

  @override
  Widget build(BuildContext context) {
    final icon = useBackIcon
        ? MsximageAsset.assetSvgMsxIconsIconBack
        : MsximageAsset.assetSvgMsxIconsClose;
    final size = useBackIcon ? MSXUIConstants.px_24 : MSXUIConstants.px_20;
    final tint = ColorFilter.mode(
      color ?? context.cvColors().textFirst,
      BlendMode.srcATop,
    );
    return Semantics(
      button: true,
      label: context.l10n().close,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: SvgPicture.asset(context.assetNoDark(icon),
              width: size, height: size, colorFilter: tint),
        ),
      ),
    );
  }
}
