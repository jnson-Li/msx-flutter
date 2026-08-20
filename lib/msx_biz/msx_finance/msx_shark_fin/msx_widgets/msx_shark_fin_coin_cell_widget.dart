import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSharkFinCoinCellWidget extends StatelessWidget {
  const MSXSharkFinCoinCellWidget({
    super.key,
    this.height,
    required this.title,
    required this.value,
    required this.titleDetail,
    required this.valueDetail,
    required this.index,
    this.iconPath,
    required this.isSelected,
    required this.showArrow,
    this.onTap,
  });
  final String title;
  final String value;
  final String titleDetail;
  final String valueDetail;

  final double? height;
  final int index;
  final String? iconPath;
  final bool isSelected;
  final bool showArrow;
  final Function(int)? onTap;

  @override
  Widget build(BuildContext context) {
    final titleStyle = context.h3().copyWith(
        color: context.cvColors().textFirst,
        fontWeight: FontWeight.w500);
    final detailStyle = context.h4().copyWith(
        color: context.cvColors().textDisable,
        fontWeight: FontWeight.w400);
    final arrowIcon =
        isSelected ? "finance_arrow_up.svg" : "finance_arrow_down.svg";
    return InkWell(
      onTap: onTap == null ? null : () {
        if (onTap != null) {
          onTap!(index);
        }
      },
      child: Container(
        height: height ?? 56,
        margin: const EdgeInsets.only(top: 10, left: 16, right: 16),
        padding: const EdgeInsets.only(left: 16),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(3),
          border:
              Border.all(color: context.cvColors().blackWhiteA8, width: 0.5),
        ),
        child: Center(
          child: Row(
            children: [
              // SizedBox(width: 22, height: 22, child: SvgPicture.asset(iconPath)),
              SizedBox(
                width: 22,
                height: 22,
                child: MSXJCNetWorkImage(
                  iconPath ?? "",
                  isCircle: true,
                  fit: BoxFit.fill,
                  // placeholderWidget:
                  //     SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: titleStyle),
                    Text(titleDetail, style: detailStyle),
                  ],
                ),
              ),
              const Spacer(),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(value, style: titleStyle),
                  Text(valueDetail, style: detailStyle),
                ],
              ),
              SizedBox(width: showArrow ? 0 : 16),
              Visibility(
                visible: showArrow,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8, right: 16),
                  child: SvgPicture.asset(context.asset("assets/finance/$arrowIcon")),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MSXFinanceCoinItemShimmer extends StatelessWidget {
  const MSXFinanceCoinItemShimmer({super.key, required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    return Padding(
            padding: const EdgeInsets.only(top: 10, left: 16, right: 16),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: BorderRadius.circular(3),
                // border: Border.all(color: context.cvColors().blackWhiteA8, width: 0.5),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  const CircleAvatar(radius: 13).intoShimmer(context),
                  const SizedBox(width: 6),
                  const SizedBox(width: 60, height: 14).intoShimmer(context),
                  const Spacer(),
                  const SizedBox(width: 100, height: 14).intoShimmer(context),
                  const SizedBox(width: 16),
                ],
              ),
            ),
          );
  }
}