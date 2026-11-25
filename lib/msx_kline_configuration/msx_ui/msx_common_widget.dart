import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_color_select_dialog.dart';
import 'package:msx/generated/jc_assets.dart';

//横向布局：标题+输入框+颜色选择框
Widget rowTitleInputColorSelect(
    BuildContext context, String title, int? selectColor,
    {TextEditingController? controller,
    List<TextInputFormatter>? inputFormatters,
    GlobalKey? key,
    ValueChanged<int?>? onChanged}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(title, style: context.h3()),
        ),
        Expanded(
          flex: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            width: 74,
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 30),
            decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: const BorderRadius.all(Radius.circular(3))),
            child: TextField(
                controller: controller,
                textAlign: TextAlign.end,
                keyboardType: const TextInputType.numberWithOptions(),
                inputFormatters: inputFormatters,
                decoration: const InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    counterText: "")),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          flex: 1,
          child: InkWell(
            key: key,
            onTap: () {
              FocusScope.of(context).unfocus();

              showColorSelectDialog(
                  context: context,
                  top: key?.globalPaintBounds?.top,
                  selectColor: selectColor ?? MSXKlineColor.main,
                  onChanged: (value) {
                    if (value != selectColor) {
                      onChanged?.call(value);
                    }
                  });
            },
            child: Container(
              width: 74,
              height: 30,
              decoration: BoxDecoration(
                  color: context.cvColors().inputBackground,
                  borderRadius: const BorderRadius.all(Radius.circular(3))),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                      left: 8,
                      child: Container(
                        width: 12,
                        height: 12,
                        color: Color(selectColor?? MSXKlineColor.main),
                      )),
                  Positioned(
                      right: 8,
                      top: 0,
                      bottom: 0,
                      child: SvgPicture.asset(
                          context
                              .asset(MsximageAsset.assetSvgMsxIconsGrayArrowDownIcon),
                          width: 8,
                          height: 4))
                ],
              ),
            ),
          ),
        )
      ],
    ),
  );
}

//横向布局:标题 + 输入框
Widget rowTitleInput(
    {required BuildContext context,
    required String title,
    TextEditingController? controller,
    List<TextInputFormatter>? inputFormatter}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(child: Text(title, style: context.h3())),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          width: 74,
          alignment: Alignment.center,
          constraints: const BoxConstraints(minHeight: 30),
          decoration: BoxDecoration(
              color: context.cvColors().inputBackground,
              borderRadius: const BorderRadius.all(Radius.circular(3))),
          child: TextField(
              scrollPadding: EdgeInsets.zero,
              controller: controller,
              textAlign: TextAlign.end,
              keyboardType: const TextInputType.numberWithOptions(),
              inputFormatters: inputFormatter,
              decoration: const InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  counterText: "")),
        )
      ],
    ),
  );
}

//横向布局：标题 + 颜色选择框
Widget titleColorSelect(
    BuildContext context, String title, GlobalKey key, int? selectColor,
    {ValueChanged<int?>? onChanged}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(child: Text(title, style: context.h3())),
        InkWell(
          key: key,
          onTap: () {
            FocusScope.of(context).unfocus();

            showColorSelectDialog(
                context: context,
                top: key.globalPaintBounds?.top,
                selectColor: selectColor ?? MSXKlineColor.main,
                onChanged: (value) {
                  if (value != selectColor) {
                    onChanged?.call(value);
                  }
                });
          },
          child: Container(
            width: 74,
            height: 30,
            decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: const BorderRadius.all(Radius.circular(3))),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                    left: 8,
                    child: Container(
                      width: 12,
                      height: 12,
                      color: Color(selectColor ?? MSXKlineColor.main),
                    )),
                Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsGrayArrowDownIcon),
                        width: 8,
                        height: 4))
              ],
            ),
          ),
        )
      ],
    ),
  );
}

//横向布局：靠左，靠右各一个标题
Widget leftRightTitle(
    BuildContext context, String leftTitle, String rightTitle) {
  return Row(children: [
    Expanded(child: Text(leftTitle, style: context.h4())),
    Expanded(
        child:
            Text(rightTitle, textAlign: TextAlign.right, style: context.h4())),
  ]);
}

Widget getListHeadView(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.only(top: 3),
    child: Row(children: [
      Expanded(
          flex: 2,
          child: Text(
            context.l10n().index_line,//指标线
            style: context.h4(),
          )),
      Expanded(
          flex: 1,
          child: Text(textAlign: TextAlign.end, context.l10n().reference_value, style: context.h4())),//参考值
      const SizedBox(width: 20),
      Expanded(
          flex: 1,
          child: Text(textAlign: TextAlign.end, context.l10n().color, style: context.h4()))//颜色
    ],
    ),
  );
}

