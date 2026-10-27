import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_spot/msx_fav_spot_empty_item.dart';

class MSXFavSpotEmptyWidget extends StatefulWidget {
  const MSXFavSpotEmptyWidget({super.key});

  @override
  State<MSXFavSpotEmptyWidget> createState() => MSX_FavSpotEmptyWidgetState();
}

class MSX_FavSpotEmptyWidgetState extends State<MSXFavSpotEmptyWidget> {
  /// 列表页面控制器
  late MSXFavSpotController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavSpotController>();
  }

  @override
  Widget build(BuildContext context) {
    // 推荐币网格：2 列、卡片高 86、间距 8，对齐设计稿 APP 自选卡片
    const col = 2;
    final screenWidth = MediaQuery.of(context).size.width;
    const hPadding = MSXUIConstants.px_16;
    const spacing = MSXUIConstants.px_8;
    const fixedHeight = MSXUIConstants.px_86;
    final itemWidth = (screenWidth - hPadding * 2 - spacing) / col;
    final aspectRatio = itemWidth / fixedHeight;
    return SingleChildScrollView(
      child: Column(
        children: [
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(MSXUIConstants.px_16),
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: col,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: aspectRatio,
            ),
            itemCount: controller.listData.length,
            itemBuilder: _optionalEmptyItemBuilder,
          ),
          const SizedBox(height: MSXUIConstants.px_16),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
            child: MSXCommonButton(
              height: 40,
              btnStyle: MSXCommonButtonStyle.black,
              enableBackgroundColor: context.cvColors().btnPrimary,
              enableTextColor: context.cvColors().textInverseMain,
              borderRadius: MSXUIConstants.radius999,
              textStyle: context.cvColors().textInverseMain.s14W500,
              context.l10n().add_to_custom,
              onTap: () {
                controller.mutiAddFavorite();
              },
            ),
          ),
          const SizedBox(height: MSXUIConstants.px_12),
          // Padding(
          //   padding:
          //       const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
          //   child: MSXCommonButton(
          //     height: 40,
          //     btnStyle: MSXCommonButtonStyle.normal,
          //     textStyle: context.cvColors().textSecond.s14W500,
          //     context.l10n().fav_add_other_pair,
          //     onTap: () {
          //       controller.gotoSpotAllTab();
          //     },
          //   ),
          // )
        ],
      ),
    );
  }

  /// 自选默认推荐的item
  Widget? _optionalEmptyItemBuilder(context, index) {
    return MSXFavSpotEmptyItem(
      bean: controller.listData[index],
    );
  }
}
