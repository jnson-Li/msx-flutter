import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';

/// 首页卡片编辑项组件
class MSXHomeCardEditItem extends StatelessWidget {
  final MSXHomeCardModel card;
  final bool isEditMode;
  final VoidCallback onToggleVisibility;
  final bool isHidden;

  const MSXHomeCardEditItem({
    Key? key,
    required this.card,
    required this.isEditMode,
    required this.onToggleVisibility,
    this.isHidden = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // 卡片内容
              Expanded(
                child: Text(
                  _getCardTitle(context, card.type),
                  style: context.cvColors().textFirst.s16W400.copyWith(
                        // 隐藏的卡片文字颜色变淡
                        color: isHidden ? context.cvColors().textDisable : context.cvColors().textFirst,
                      ),
                ),
              ),

              // 显示/隐藏开关 - marketRanking 不显示眼睛按钮
              if (card.type != MSXHomeCardType.marketRanking)
                GestureDetector(
                  onTap: onToggleVisibility,
                  child: Container(
                    child: card.isVisible
                        ? SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxHomeEyeShowVisible, noDark: true),
                            height: 20,
                            colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst,
                              BlendMode.srcATop,
                            ),
                          )
                        : SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxHomeEyeShowClose, noDark: true),
                            height: 20,
                            colorFilter: ColorFilter.mode(
                              context.cvColors().textDisable,
                              BlendMode.srcATop,
                            ),
                          ),
                  ),
                ),

              // 排序图标 - 隐藏的卡片排序按钮置灰
              Container(
                margin: const EdgeInsets.only(left: 16),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxHomeHomeMenuBurger, noDark: true),
                  height: 20,
                  colorFilter: ColorFilter.mode(
                    isHidden ? context.cvColors().textDisable : context.cvColors().textSecond,
                    BlendMode.srcATop,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 获取卡片标题
  String _getCardTitle(BuildContext context, MSXHomeCardType type) {
    switch (type) {
      case MSXHomeCardType.spotlightCoin:
        return context.l10n().home_spotlight_coin;
      case MSXHomeCardType.upcoming:
        return context.l10n().home_upcoming;
      case MSXHomeCardType.savings:
        return context.l10n().home_edit_finance_title;
      case MSXHomeCardType.fearGreedIndex:
        return context.l10n().home_fear_greed;
      case MSXHomeCardType.marketRanking:
        return context.l10n().home_coin_list;
      default:
        return 'Unknown';
    }
  }
}
