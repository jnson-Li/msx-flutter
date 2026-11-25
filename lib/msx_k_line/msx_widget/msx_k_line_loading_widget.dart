import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

/// K 线加载失败或无数据时显示的占位。
class MSXKLineLoadingWidget extends StatelessWidget {
  const MSXKLineLoadingWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final title = l10n.kline_no_data_title;

    return Column(
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxKLineLoadFailure2),
                  width: 56,
                  height: 56,
                ),
                if (title.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 50,vertical: 8),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: context
                          .h3()
                          .copyWith(fontWeight: MSXFontWeightXT.medium),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 50),
                  child: Text(
                    l10n.k_line_data_load_failure,
                    textAlign: TextAlign.center,
                    style: context
                        .h4()
                        .copyWith(color: context.cvColors().textSecond),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
