import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_navigation_safe_area.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_scaffold.dart';

class MSXWebViewAppBar extends AppBar {
  final VoidCallback? onClose;
  final bool expandedPreIpoNavigation;

  // 外层预留高度必须与真实公共导航一致，避免正文覆盖返回按钮底部点击区。
  MSXWebViewAppBar({
    Key? key,
    this.onClose,
    this.expandedPreIpoNavigation = false,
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
    // 展开/折叠只改变展示，不覆盖 H5 原本的导航声明。
    MediaQuery.sizeOf(context);
    return Obx(() {
      final showExpandedNavigation = widget.expandedPreIpoNavigation &&
          shouldShowExpandedPreIpoNavigation(
            webViewController.currentVisibleUri.value ??
                webViewController.currentProcessUri.value ?? webViewController.sourceUrl,
            fullScreen: webViewController.needFullScreen.value,
          );
      if (webViewController.needHideNav.value && !showExpandedNavigation) {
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
            actions: webViewController.isBackToFinish.value
                ? [Container()]
                : _buildActions(),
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

  Widget _buildClose() {
    return MSXWebViewCloseButton(onPressed: () => context.popHybrid());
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
