import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

class MSXFilterWidget extends StatelessWidget {
  final String title;

  final VoidCallback? tapAction;

  const MSXFilterWidget({super.key, required this.title, this.tapAction});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 筛选入口与卡片左边缘对齐，文案过长时为下拉箭头保留空间。
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Material(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: tapAction,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textFirst,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxIconsArrowDown,
                    width: 8,
                    height: 5,
                    colorFilter:
                        ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
