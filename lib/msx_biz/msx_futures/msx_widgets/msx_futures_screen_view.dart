import 'package:dartx/dartx.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_dropdown_button.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';

class MSXJCFuturesScreenView extends StatelessWidget {
  const MSXJCFuturesScreenView({
    super.key,
    this.leftTitle,
    this.rightTitle,
    required this.dateFilterTitle,
    this.height = 36,
    this.leftOnTap,
    this.rightOnTap,
    this.goldOnChanged,
    // this.dateFilterOnTap,
    this.goldValue,
    this.isShowRight,
    this.onTapCancelAll,
    this.onTapFilter,
  });

  final double height;
  //
  final String? leftTitle;
  //
  final String? rightTitle;
  //
  final String dateFilterTitle;
  //
  final bool? goldValue;
  //
  final GestureTapCallback? leftOnTap;
  //
  final GestureTapCallback? rightOnTap;
  //
  // final GestureTapCallback? dateFilterOnTap;
  // 体验金
  final ValueChanged<bool?>? goldOnChanged;
  // 点击筛选
  final GestureTapCallback? onTapFilter;

  final GestureTapCallback? onTapCancelAll;

  final bool? isShowRight;

  @override
  Widget build(BuildContext context) {
    // final borderSide = BorderSide(
    //     width: 1,
    //     color: context.cvColors().inputBackground,
    //     style: BorderStyle.solid,
    // );
    final textStyle = context.h8().copyWith(
          color: context.cvColors().textSecond,
          fontWeight: FontWeight.w500,
          height: 1,
        );
    List<Widget> rowChildren = [];
    if (leftOnTap != null && leftTitle.isNotNullOrEmpty) {
      rowChildren.add(MSXJCDropdownButton(
        title: leftTitle ?? "",
        onTap: leftOnTap,
        textStyle: context.cvColors().textFirst.s14W500,
      ));
    }
    if (rowChildren.isNotEmpty) {
      rowChildren.add(
        const SizedBox(
          width: 25,
        ),
      );
    }
    if (rightOnTap != null && rightTitle.isNotNullOrEmpty) {
      rowChildren.add(MSXJCDropdownButton(
        title: rightTitle ?? "",
        onTap: rightOnTap,
      ));
    }
    rowChildren.add(
      const Expanded(child: SizedBox()),
    );
    if (onTapCancelAll != null) {
      rowChildren.add(
        InkWell(
          onTap: onTapCancelAll,
          child: listRightBtn(context, title: context.l10n().spot_cancel_all),
        ),
      );
    }
    if (goldOnChanged != null) {
      rowChildren.add(MSXCheckboxView(
        value: goldValue ?? false,
        size: textStyle.fontSize ?? 13,
        onChanged: goldOnChanged,
        paddingTop: 0,
        title: context.l10n().bonuses,
        textStyle: textStyle,
      ),
      );
    }
    if (onTapFilter != null) {
      rowChildren.add(
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 20),
          child: InkWell(
            onTap: onTapFilter,
            child: SvgPicture.asset(
              MsximageAsset.assetSvgMsxFuturesIconFilter,
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      height: height,
      // decoration: BoxDecoration(
      //   color: context.cvColors().bgFirst,
      //   border: Border(
      //     // top: borderSide,
      //     bottom: borderSide,
      //   ),
      // ),
      child: Row(
        children: rowChildren,
      ),
    );
  }
}
