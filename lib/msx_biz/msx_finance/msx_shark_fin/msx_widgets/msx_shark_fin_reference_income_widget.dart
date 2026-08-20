import 'package:dartx/dartx.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_income_chart_widget.dart';

class MSXSharkFinReferenceIncomeModel {
  //
  String? title;
  //
  String? value;
  //
  bool isOnTapTitle = false;
  //
  bool isOnTapValue = false;
  //
  Color? valueColor;
  // null不显示, true高亮显示, false置灰显示
  bool? isEnableIcon;
  // null不显示, true显示箭头朝上, false显示箭头朝下
  bool? isExpandArrow;

  MSXSharkFinReferenceIncomeModel({
    this.title,
    this.value,
    this.valueColor,
    this.isEnableIcon,
    this.isExpandArrow,
    this.isOnTapTitle = false,
    this.isOnTapValue = false,
  });
}

class MSXSharkFinReferenceIncomeWidget extends ConsumerStatefulWidget {
  const MSXSharkFinReferenceIncomeWidget({
    super.key,
    this.title,
    this.settlePrice,
    this.finalApy,
    required this.kickOutFlag,
    required this.chartData,
    required this.items,
    this.titleOnTap,
    this.valueOnTap,
    this.isExpandedOnTap,
  });
  // 表数据
  final MSXSharkFinIncomeChartUI chartData;
  // 标题
  final String? title;
  // 结算价格
  final num? settlePrice;
  // 实际年化
  final num? finalApy;
  // 是否敲出
  final bool? kickOutFlag;
  //
  final List<MSXSharkFinReferenceIncomeModel> items;
  //
  final Function(MSXSharkFinReferenceIncomeModel)? titleOnTap;
  //
  final Function(MSXSharkFinReferenceIncomeModel)? valueOnTap;

  final Function(bool)? isExpandedOnTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_SharkFinReferenceIncomeWidgetState();
  }
}

class MSX_SharkFinReferenceIncomeWidgetState extends ConsumerState<MSXSharkFinReferenceIncomeWidget> {
  final List<Widget> _columnChildrens = [];
  // 是否显示最终场景
  bool get _isShowFinalScene {
    // 如果kickout是true就可以直接显示场景2，如果是false，就等拿到结算价再确定kickout的状态后显示，未确定前就还是保持运行中一样显示
    if (widget.kickOutFlag == true) {
      return true;
    }
    return widget.settlePrice != null && widget.settlePrice!.decimal > 0.decimal;
  }

  void _initData() {
    _columnChildrens.clear();
    if (widget.title.isNotNullOrEmpty) {
      _columnChildrens.add(
        rowTwoTitleWidget(
          context: context,
          leftTitle: widget.title,
        ),
      );
      _columnChildrens.add(
        const SizedBox(
          height: 10,
        ),
      );
    }
    List<Widget> seclndChildrens = [];
    for (var index = 0; index < widget.items.length; index++) {
      MSXSharkFinReferenceIncomeModel model = widget.items[index];
      final titleValueWidget = _titleValueWidget(
        title: model.title,
        value: model.value,
        valueColor: model.valueColor,
        isEnableIcon: model.isEnableIcon,
        isExpandArrow: model.isExpandArrow,
        onTapTitle: model.isOnTapTitle
            ? () {
                widget.titleOnTap!(model);
              }
            : null,
        onTapValue: model.isOnTapValue
            ? () {
                widget.valueOnTap!(model);
              }
            : null,
      );

      if (model.isExpandArrow != null) {
        seclndChildrens.add(Column(
          children: [
            titleValueWidget,
            _expandIncomeWidget(model.isExpandArrow!),
          ],
        ));
      } else {
        seclndChildrens.add(titleValueWidget);
      }
      if (index != widget.items.length - 1) {
        seclndChildrens.add(
          const SizedBox(
            height: 10,
          ),
        );
      }
    }
    if (seclndChildrens.isNotEmpty) {
      _columnChildrens.add(
        _darkCardWidget(seclndChildrens),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _initData();
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 24, bottom: 0),
      child: Column(
        children: _columnChildrens,
      ),
    );
  }

  Widget _darkCardWidget(List<Widget> childrens) {
    return Container(
      padding: const EdgeInsets.only(left: 10, right: 10, top: 14, bottom: 14),
      decoration: BoxDecoration(
        color: context.cvColors().bgInputBoxBg,
        borderRadius: BorderRadius.circular(4),
        // border: Border.all(
        //   color: context.cvColors().bgStrokeTertiaryLine,
        //   width: 1,
        // ),
      ),
      child: Column(
        children: childrens,
      ),
    );
  }

  Widget _checkIconWidget(bool? isEnableIcon) {
    if (isEnableIcon == null) {
      return Container();
    }
    final icon = isEnableIcon == true ? "check_incom_s" : "check_incom_n";
    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: SvgPicture.asset("assets/finance/$icon.svg", width: 16, height: 16),
    );
  }

  Widget _arrowIconWidget(bool? isExpandArrow) {
    if (isExpandArrow == null) {
      return Container();
    }
    final arrowIcon = isExpandArrow == true ? "finance_arrow_up.svg" : "finance_arrow_down.svg";
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: SvgPicture.asset(context.asset("assets/finance/$arrowIcon")),
    );
  }

  Widget _titleValueWidget({
    String? title,
    String? value,
    Color? valueColor,
    bool? isEnableIcon,
    bool? isExpandArrow,
    GestureTapCallback? onTapTitle,
    GestureTapCallback? onTapValue,
  }) {
    final lTitleColor =
        isEnableIcon == true ? context.cvColors().textFirst : context.cvColors().textDisable;
    Color rValueColor = valueColor ?? context.cvColors().main;
    if (isEnableIcon != null) {
      rValueColor =
          isEnableIcon == true ? context.cvColors().textFirst : context.cvColors().textIconCommonQuaternary;
    }
    return InkWell(
      onTap: () {
        if (isExpandArrow != null) {
          widget.isExpandedOnTap?.call(!isExpandArrow);
        }
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        // mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _checkIconWidget(isEnableIcon),
          InkWell(
            onTap: onTapTitle,
            child: Container(
              decoration: BoxDecoration(
                border: onTapTitle != null
                    ? RDottedLineBorder(
                        dottedLength: 3,
                        dottedSpace: 2,
                        bottom: BorderSide(
                          color: context.cvColors().textDisable,
                        ),
                      )
                    : null,
              ),
              child: Text(title ?? "",
                  style: context.h4().copyWith(
                        color: lTitleColor,
                        fontWeight: FontWeight.w400,
                        height: 1,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
            ),
          ),
          const Spacer(),
          //
          InkWell(
            onTap: onTapValue,
            child: Container(
              decoration: BoxDecoration(
                border: onTapValue != null
                    ? RDottedLineBorder(
                        dottedLength: 3,
                        dottedSpace: 2,
                        bottom: BorderSide(
                          color: valueColor ?? context.cvColors().main,
                        ),
                      )
                    : null,
              ),
              child: Text(value ?? "",
                  style: context.h4().copyWith(
                        color: rValueColor,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
            ),
          ),
          _arrowIconWidget(isExpandArrow),
        ],
      ),
    );
  }

  Widget _expandIncomeWidget(bool isExpand) {
    if (isExpand == false) {
      return Container();
    }
    // final chartData = widget.chartData;
    final minPrice = widget.chartData.minPrice.decimal;
    final maxPrice = widget.chartData.maxPrice.decimal;
    final baseApy = widget.chartData.baseApy.decimal.scaleString(digits: 2);
    final finalApy = widget.finalApy?.decimal.scaleString(digits: 2) ?? baseApy;
    final minApy = widget.chartData.minApy.decimal.scaleString(digits: 2);
    final maxApy = widget.chartData.maxApy.decimal.scaleString(digits: 2);

    final finalSceneText = _isShowFinalScene ? "${context.l10n().finance_sceneFinal} - " : "";
    final settlePriceText = _isShowFinalScene ? widget.settlePrice?.toString() : context.l10n().finance_clearingPrice;
    final resultApyText = _isShowFinalScene ? " = $finalApy%" : "";
    final finalApyText = _isShowFinalScene ? "$finalApy%" : context.l10n().finance_apyIndeed;
    // 是否为最终场景2
    bool isFinalScene2 = widget.kickOutFlag == true;
    final spanStyle = context.h5().copyWith(color: context.cvColors().textSecond);

    List<Widget> scene1 = [
      Text(
        "$finalSceneText${context.l10n().finance_scene1}",
        style: context.h5().copyWith(color: context.cvColors().textFirst),
      ),
      const SizedBox(height: 6),
      // Text(
      //   "${context.l10n().finance_apyIndeed} = $minApy%+($settlePriceText-$minPrice)/($maxPrice-$minPrice)*($maxApy%-$minApy%)$resultApyText",
      //   style: context.h5().copyWith(color: context.cvColors().textSecond),
      // ),
      if (_isShowFinalScene) Text(
        "${context.l10n().finance_apyIndeed} = $finalApy%",
        style: context.h5().copyWith(color: context.cvColors().textSecond),
      ),
      if (!_isShowFinalScene) RichText(
        text: TextSpan(
          text: "${context.l10n().finance_apyIndeed} = $minApy%+(",
          style: spanStyle,
          children: [
            TextSpan(
              text: settlePriceText,
              style: _isShowFinalScene ? null : const TextStyle(
                decoration: TextDecoration.underline,
                decorationStyle: TextDecorationStyle.dashed,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () {
                  if (_isShowFinalScene) {
                    return;
                  }
                  // 处理点击事件
                  showBasicDialog(
                    context: context,
                    title: settlePriceText,
                    content: context.l10n().finance_clearingPriceTip,
                    positiveText: context.l10n().i_know,
                  );
                },
            ),
            TextSpan(
              text: "-$minPrice)/($maxPrice-$minPrice)*($maxApy%-$minApy%)$resultApyText",
            ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Text(
        "${context.l10n().finance_profitIndeed} = ${context.l10n().finance_benjin}*$finalApyText*7/365",
        style: context.h5().copyWith(color: context.cvColors().textSecond),
      ),
    ];
    Widget centerLine = Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      height: 1,
      color: context.cvColors().bgStrokePrimaryLine,
    );
    List<Widget> scene2 = [
      Text(
        "$finalSceneText${context.l10n().finance_scene2}",
        style: context.h5().copyWith(color: context.cvColors().textFirst),
      ),
      const SizedBox(height: 6),
      Text(
        "${context.l10n().finance_apyIndeed} = $finalApy%",
        style: context.h5().copyWith(color: context.cvColors().textSecond),
      ),
      const SizedBox(height: 6),
      Text(
        "${context.l10n().finance_profitIndeed} = ${context.l10n().finance_benjin}*$finalApy%*7/365",
        style: context.h5().copyWith(color: context.cvColors().textSecond),
      ),
    ];

    List<Widget> children = [];
    if (_isShowFinalScene) {
      children.addAll(isFinalScene2 ? scene2 : scene1);
    } else {
      children.addAll(scene1);
      children.add(centerLine);
      children.addAll(scene2);
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        border: Border.all(width: 1, color: context.cvColors().bgStrokeTertiaryLine),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...children,
        ],
      ),
    );
  }
}
