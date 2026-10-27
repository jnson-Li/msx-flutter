import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_copy_trade_utils.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_future_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_future/msx_fav_future_empty_item.dart';

class MSXFavFutureEmptyWidget extends StatefulWidget {
  const MSXFavFutureEmptyWidget({super.key});

  @override
  State<MSXFavFutureEmptyWidget> createState() =>
      MSX_FavFutureEmptyWidgetState();
}

class MSX_FavFutureEmptyWidgetState extends State<MSXFavFutureEmptyWidget> {
  /// 列表页面控制器
  late MSXFavFutureController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavFutureController>();
  }

  @override
  Widget build(BuildContext context) {
    // 推荐币网格：2 列、卡片高 86、间距 8，对齐现货空态与设计稿 APP 自选卡片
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
                if (controller.addToOptionalSymbolList.isNotEmpty) {
                  if (MSXUserInfoManager().isLogin()) {
                    doNextIfFuturesOpened(
                      context,
                      copyTradeType: MSXCopyTradeType.futures,
                      doNext: () {
                        controller.mutiAddFavorite();
                      },
                    );
                  } else {
                    controller.mutiAddFavorite();
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 自选默认推荐的item
  Widget? _optionalEmptyItemBuilder(context, index) {
    return MSXFavFutureEmptyItem(
      bean: controller.listData[index],
    );
  }
}
