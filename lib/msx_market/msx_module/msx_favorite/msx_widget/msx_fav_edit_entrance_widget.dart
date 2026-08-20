import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';


/// 编辑页面入口
class MSXFavEditEntranceWidget extends StatelessWidget {
  const MSXFavEditEntranceWidget({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      alignment: Alignment.centerRight,
      child: InkWell(
        onTap: () {
          context.push(
            MSXRouterManifest.editOptionalPage(index: index),
          );
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(0, 0, MSXUIConstants.px_16, 0),
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxQuotaFavEdit, noDark: true),
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(
              context.cvColors().textThird,
              BlendMode.srcATop,
            ),
          ),
        ),
      ),
    );
  }
}
