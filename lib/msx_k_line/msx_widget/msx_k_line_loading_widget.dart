import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

/// k线加载状态
enum MSXKLineLoadingState {
  /// 加载中
  loading,

  /// 成功
  success,

  /// 失败
  failure,
}

class MSXKLineLoadingWidget extends StatelessWidget {
  const MSXKLineLoadingWidget({super.key, required this.state});

  final MSXKLineLoadingState state;

  @override
  Widget build(BuildContext context) {
    String asset;
    String text;
    String title = "";
    switch (state) {
      case MSXKLineLoadingState.loading:
      case MSXKLineLoadingState.success:
        asset = MsximageAsset.assetSvgMsxKLineLoading;
        text = context.l10n().k_line_data_loading;
        break;
      case MSXKLineLoadingState.failure:
        asset = MsximageAsset.assetSvgMsxKLineLoadFailure2;
        title = context.l10n().kline_no_data_title;
        text = context.l10n().k_line_data_load_failure;
        break;
    }

    return Column(
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  context.asset(asset),
                  width: 56,
                  height: 56,
                ),
                if (title.length != 0)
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
                    text,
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
