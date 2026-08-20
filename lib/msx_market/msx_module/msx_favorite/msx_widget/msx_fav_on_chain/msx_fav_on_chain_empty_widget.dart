import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_copy_trade_utils.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_on_chain/msx_fav_on_chain_empty_item.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';

class MSXFavOnChainEmptyWidget extends StatefulWidget {
  const MSXFavOnChainEmptyWidget({super.key});

  @override
  State<MSXFavOnChainEmptyWidget> createState() => MSX_FavOnChainEmptyWidgetState();
}

class MSX_FavOnChainEmptyWidgetState extends State<MSXFavOnChainEmptyWidget> {
  /// 列表页面控制器
  late MSXFavOnChainController controller;

  @override
  void initState() {
    super.initState();

    controller = favOnChainController;
  }

  @override
  Widget build(BuildContext context) {
    final col = 2;
    final screenWidth = MediaQuery.of(context).size.width;
    final hPadding = MSXUIConstants.px_16;
    final spacing = MSXUIConstants.px_12;
    final fixedHeight = MSXUIConstants.px_64;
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
          Container(
            margin: const EdgeInsets.symmetric(
              horizontal: MSXUIConstants.px_20,
            ),
            child: GetBuilder<MSXFavOnChainController>(
              id: MSXFavOnChainController.multiAddButtonStatusUpdate,
              builder: (c) {
                bool isEnable = c.addToOptionalSymbolList.isNotEmpty;
                return MSXCommonButton(
                  enable: isEnable,
                  context.l10n().add_to_custom,
                  onTap: () {
                    favLog("[FavOnChain] 点击一键添加按钮");
                    MSXOnChainTracker.trackButtonClick(
                      'OnChain自选默认一键添加',
                      screenName: '行情自选默认页面',
                      extraData: {
                        'isLogin': MSXUserInfoManager().isLogin(),
                      },
                    );
                    controller.mutiAddFavorite();
                  },
                );
              }
            ),
          ),
          const SizedBox(height: MSXUIConstants.px_12),
          MSXCommonButton(
            btnStyle: MSXCommonButtonStyle.normal,
            context.l10n().fav_add_other_pair,
            onTap: () {
              MSXOnChainTracker.trackButtonClick(
                'OnChain自选默认点击添加其他',
                screenName: '行情自选默认页面',
              );
              controller.gotoOnChainAllTab();
            },
          )
        ],
      ),
    );
  }

  /// 自选默认推荐的item
  Widget? _optionalEmptyItemBuilder(context, index) {
    return MSXFavOnChainEmptyItem(
      bean: controller.listData[index],
    );
  }
}
