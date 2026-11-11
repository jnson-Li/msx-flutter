import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 首页右上角客服图标。按浅色/深色 SVG 切换，保留设计稿填充色，不再用主题色覆盖。
class MSXHomeNavigationHelpIcon extends StatelessWidget {
  const MSXHomeNavigationHelpIcon({super.key});

  static const Key iconKey = Key('msx_home_navigation_help_icon');

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      context.asset(MsximageAsset.assetSvgMsxUserHelp),
      key: iconKey,
      width: 24,
      height: 24,
    );
  }
}

/// 首页右上角通知图标。按浅色/深色 SVG 切换，保留设计稿填充色。
class MSXHomeNavigationNotifyIcon extends StatelessWidget {
  const MSXHomeNavigationNotifyIcon({super.key});

  static const Key iconKey = Key('msx_home_navigation_notify_icon');

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      context.asset(MsximageAsset.assetSvgMsxHomeNavigationNotify),
      key: iconKey,
      width: 24,
      height: 24,
    );
  }
}
