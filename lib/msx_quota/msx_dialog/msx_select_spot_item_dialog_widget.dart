import 'package:flutter/material.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_tooltip.dart';

class MSXSelectSpotItemDialogWidget extends StatelessWidget {
  const MSXSelectSpotItemDialogWidget(
      {super.key,
      this.onlyOneItem = true,
      required this.onClick,
      this.isAddOptional,
      this.symbol});

  final ValueChanged<List<dynamic>> onClick;

  final bool onlyOneItem;

  final String? symbol;

  final bool? isAddOptional;

  @override
  Widget build(BuildContext context) {
    return onlyOneItem ? _oneButton() : _threeButton();
  }

  /// 现货/合约长按：深色 Only Icon 气泡，仅收藏星标
  Widget _oneButton() {
    final bool addOptional = isAddOptional == true;
    return MSXTooltip(
      type: MSXTooltipType.onlyIcon,
      position: MSXTooltipPosition.top,
      actions: [
        MSXTooltipAction(
          icon: addOptional
              ? ImagesIconAsset.assetSvgFavoriteStar
              : ImagesIconAsset.assetSvgFavoriteFill,
          onTap: () => onClick.call([symbol, 0, isAddOptional]),
        ),
      ],
    );
  }

  /// 自选长按：深色 Only Icon 气泡，顺序为取消自选、置顶、编辑
  Widget _threeButton() {
    return MSXTooltip(
      type: MSXTooltipType.onlyIcon,
      position: MSXTooltipPosition.top,
      actions: [
        MSXTooltipAction(
          icon: ImagesIconAsset.assetSvgFavoriteFill,
          onTap: () => onClick.call([symbol, 2, isAddOptional]),
        ),
        MSXTooltipAction(
          icon: ImagesIconAsset.assetSvgArrowLineUp,
          onTap: () => onClick.call([symbol, 1, isAddOptional]),
        ),
        MSXTooltipAction(
          icon: ImagesIconAsset.assetSvgEditSimpleLine,
          onTap: () => onClick.call([symbol, 3, isAddOptional]),
        ),
      ],
    );
  }
}
