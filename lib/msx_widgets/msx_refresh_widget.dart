import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';

class MSXAppRefreshWidget extends StatelessWidget {
  final Widget child;

  const MSXAppRefreshWidget({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return RefreshConfiguration(
        // 全局下拉刷新头部：下拉.svg / Loading.svg 线条 Logo 动画（下拉描边 + 刷新循环）
        headerBuilder: () => const MSXLogoRefreshHeader(),
        footerBuilder: () => ClassicFooter(
            loadingText: context.l10n().refresh_loading,
            noDataText: '',
            idleText: '',
            failedText: '',
            canLoadingText: ''),
        headerTriggerDistance: 80,
        springDescription: const SpringDescription(mass: 2.0, stiffness: 220, damping: 28),
        maxOverScrollExtent: 40,
        maxUnderScrollExtent: 0,
        enableScrollWhenRefreshCompleted: true,
        enableLoadingWhenFailed: true,
        hideFooterWhenNotFull: false,
        enableBallisticLoad: true,
        child: child);
  }
}
