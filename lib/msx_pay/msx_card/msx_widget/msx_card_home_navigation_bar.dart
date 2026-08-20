import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXCardHomeNavigationBar extends StatelessWidget implements PreferredSizeWidget{
  const MSXCardHomeNavigationBar({super.key, this.rightTitle, required this.title,this.bgColor = Colors.transparent,this.isBack});
  final String title;
  final Widget? rightTitle;
  final Color? bgColor;
  final bool? isBack;
  @override
  Size get preferredSize {
    return Size.fromHeight(Platform.isAndroid ? 50.0 : 44.0);
  }
  @override
  Widget build(BuildContext context) {
    var isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    final navH = Platform.isAndroid ? 50.0 : 44.0;
    final statusBarHeight = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Container(
        color: bgColor,
        padding: EdgeInsets.only(top: statusBarHeight),
        height: navH + statusBarHeight,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if(isBack??false)
                InkWell(
                  onTap: () {
                      context.popHybrid();
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxIconsIconBack,
                    colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                    width: MSXUIConstants.px_24,
                    height: MSXUIConstants.px_24,
                  ),
                ),
              Text(title, style: context.cvColors().textFirst.s24W600),
              if (rightTitle != null) rightTitle!,
            ],
          ),
        ),
      ),
    );
  }
}
