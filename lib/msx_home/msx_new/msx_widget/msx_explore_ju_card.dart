import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:flutter_svg/svg.dart';

import 'package:msx/generated/jc_assets.dart';

/// Explore JU 卡片组件
class MSXExploreJuCard extends StatelessWidget {
  final VoidCallback? onTap;

  const MSXExploreJuCard({
    Key? key,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 左侧文本
        Expanded(
          child: Text(
            context.l10n().home_explore_ju,
            style: context.cvColors().textFirst.s18W600,
          ),
        ),

        // 右侧汉堡菜单图标
        GestureDetector(
          onTap: onTap,
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxHomeHomeMenuBurger, noDark: true),
            height: 24,
            colorFilter: ColorFilter.mode(
              context.cvColors().textFirst,
              BlendMode.srcATop,
            ),
          ),
        ),
      ],
    );
  }
}
