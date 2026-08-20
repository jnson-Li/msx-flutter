import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/svg.dart';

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
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: onlyOneItem ? 40 : 110,
          height: 48,
          child: SvgPicture.asset(
            context.assetNoDark(
              onlyOneItem
                  ? MsximageAsset.assetSvgMsxQuotaFavDealOne
                  : MsximageAsset.assetSvgMsxQuotaFavDealThree,
            ),
            colorFilter: ColorFilter.mode(
              context.cvColors().bgInverseSecondary,
              BlendMode.srcATop,
            ),
          ),
        ),
        Positioned(
          top: 0,
          child: Container(
            width: onlyOneItem ? 40 : 110,
            height: 40,
            child: onlyOneItem
                ? _oneButton(context)
                : _threeButton(context),
          ),
        ),
      ],
    );
  }

  Widget _oneButton(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        isAddOptional == true
            ? _onlyOne(
          context,
          content: context
              .assetNoDark(MsximageAsset.assetSvgMsxQuotaFavStar),
          id: 0,
          colorFilter: ColorFilter.mode(
            context.cvColors().textInverseMain,
            BlendMode.srcATop,
          ),
        )
            : _onlyOne(
          context,
          content: context
              .assetNoDark(MsximageAsset.assetSvgMsxQuotaFavStarFill),
          id: 0,
          colorFilter: ColorFilter.mode(
            context.cvColors().main,
            BlendMode.srcATop,
          ),
        ),
      ],
    );
  }

  Widget _threeButton(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _onlyOne(
          context,
          content: context.assetNoDark(MsximageAsset.assetSvgMsxQuotaFavSingalTop),
          id: 1,
          colorFilter: ColorFilter.mode(
            context.cvColors().textInverseMain,
            BlendMode.srcATop,
          ),
        ),
        _onlyOne(
          context,
          content: context.assetNoDark(MsximageAsset.assetSvgMsxQuotaFavStarFill),
          id: 2,
          colorFilter: ColorFilter.mode(
            context.cvColors().main,
            BlendMode.srcATop,
          ),
        ),
        _onlyOne(
          context,
          content: context.assetNoDark(MsximageAsset.assetSvgMsxQuotaFavEdit),
          id: 3,
          colorFilter: ColorFilter.mode(
            context.cvColors().textInverseMain,
            BlendMode.srcATop,
          ),
        ),
        //编辑自选
      ],
    );
  }

  Widget _onlyOne(
    BuildContext context, {
    required int id,
    required String content,
    ColorFilter? colorFilter,
  }) {
    return Row(
      children: [
        Container(
          alignment: Alignment.center,
          child: InkWell(
            onTap: () {
              onClick.call([symbol, id, isAddOptional]);
            },
            child: SvgPicture.asset(
              content,
              width: 20,
              height: 20,
              colorFilter: colorFilter,
            ),
          ),
        ),
      ],
      mainAxisSize: MainAxisSize.min,
    );
  }
}
