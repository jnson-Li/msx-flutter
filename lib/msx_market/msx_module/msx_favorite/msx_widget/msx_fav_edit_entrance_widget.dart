import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

/// 编辑页面入口
class MSXFavEditEntranceWidget extends StatelessWidget {
  const MSXFavEditEntranceWidget({
    super.key,
    required this.index,
    this.top = 16,
    this.bottom = 0,
  });

  final int index;

  /// 和气泡行对齐。美股自选上面 16、下面 0；加密货币上面 0、下面 8。
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 28,
            child: Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () {
                  context.push(
                    MSXRouterManifest.editOptionalPage(index: index),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: MSXUIConstants.px_16),
                  child: SvgPicture.asset(
                    ImagesIconAsset.assetSvgEditSimpleLine,
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textThird,
                      BlendMode.srcATop,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (bottom > 0) SizedBox(height: bottom),
        ],
      ),
    );
  }
}
