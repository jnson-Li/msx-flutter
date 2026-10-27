import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_widgets/msx_vertica_dashed_line.dart';

class MSXJCReferenceIncomeModel {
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

  bool isTitleColor = false;

  MSXJCReferenceIncomeModel({
    this.title,
    this.value,
    this.valueColor,
    this.isEnableIcon,
    this.isTitleColor = false,//用于区分是否是单独的标题，然后上色
    this.isOnTapTitle = false,
    this.isOnTapValue = false,
  });
}

class MSXJCReferenceIncomeWidget extends ConsumerStatefulWidget {
  const MSXJCReferenceIncomeWidget({
    super.key,
    this.title,
    required this.items,
    this.titleOnTap,
    this.valueOnTap,
  });

  final String? title;
  //
  final List<MSXJCReferenceIncomeModel> items;
  //
  final Function(MSXJCReferenceIncomeModel)? titleOnTap;
  //
  final Function(MSXJCReferenceIncomeModel)? valueOnTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCReferenceIncomeWidgetState();
  }
}

class MSX_JCReferenceIncomeWidgetState
    extends ConsumerState<MSXJCReferenceIncomeWidget> {
  final List<Widget> _columnChildrens = [];

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  void _initData() {
    _columnChildrens.clear();
    if (widget.title.isNotNullOrEmpty) {
      _columnChildrens.add(
        rowTwoTitleWidget(
          context: context,
          leftTitle: widget.title,
          leftTitleStyle: context.font16().copyWith(
            color: context.cvColors().textFirst,
            fontWeight: FontWeight.w500,
            height: 1,
          )
        ),
      );
      _columnChildrens.add(
        const SizedBox(
          height: 10,
        ),
      );
    }
    List<Widget> seclndChildrens = [];


    // 查找最后一个 isEnableIcon != null 的下标 用于去除下图标下面的下划线
    int? lastNonNullIndex =  widget.items.lastIndexWhere((bean) => bean.isEnableIcon != null);

    //判断是否有阶梯利率布局
    bool hasLevelWidget = false;
    for(var p in widget.items){
      if(p.isEnableIcon!=null){
        hasLevelWidget = true;
        break;
      }
    }

    for (var index = 0; index < widget.items.length; index++) {
      MSXJCReferenceIncomeModel model = widget.items[index];
      seclndChildrens.add(
        _titleValueWidget(
          title: model.title,
          value: model.value,
          valueColor: model.valueColor,
          isEnableIcon: model.isEnableIcon,
          isTitleColor: model.isTitleColor,
          isFirstItem: false,
          isLastItem: index == widget.items.length-1,
          isLastLevelItem: index == lastNonNullIndex,
          hasLevelWidget: hasLevelWidget,
          onTapTitle: model.isOnTapTitle ? () {
            widget.titleOnTap!(model);
          } : null,
          onTapValue: model.isOnTapValue ? () {
            widget.valueOnTap!(model);
          } : null,
        ),
      );
      // if (index != widget.items.length - 1) {
      //   seclndChildrens.add(
      //     const SizedBox(
      //       height: 10,
      //     ),
      //   );
      // }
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
      // padding: const EdgeInsets.only(left: 10, right: 10, top: 14, bottom: 14),
      decoration: BoxDecoration(
        // color: context.cvColors().bgInputBoxBg,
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

  Widget _checkIconWidget(bool? isEnableIcon,bool isLastItem) {
    if (isEnableIcon == null) {
      return Container();
    }
    final icon = isEnableIcon == true ? "check_incom_s_new" : "check_incom_n_new";
    return Container(
        padding: const EdgeInsets.only(right: 2),
        child: Column(
          children: [
            SvgPicture.asset("assets/finance/$icon.svg", width: 16, height: 16),
            Visibility(
              visible:!isLastItem,
              child: Container(
                padding: const EdgeInsets.only(top: 2,bottom: 2),
                child: MSXVerticalDashedLine(
                  dashWidth: 2,
                  // 每个点的长度
                  dashSpace: 2,
                  // 点之间的间距
                  strokeWidth: 1,
                  // 虚线的粗细
                  height:17,
                  color: context.cvColors().textFirst,
                ),
              ),
            )
          ],
        ));
  }

  Widget _titleValueWidget({
    String? title,
    String? value,
    Color? valueColor,
    bool? isEnableIcon,
    bool? isTitleColor,
    bool? isFirstItem,
    bool isLastLevelItem = false,//最后一个等级的item
    bool isLastItem = false,//最后一个item
    bool hasLevelWidget = false,
    GestureTapCallback? onTapTitle,
    GestureTapCallback? onTapValue,
  }) {
    final lTitleColor = isEnableIcon == true ? context.cvColors().textFirst : context.cvColors().textIconRebateHints;
    Color rValueColor = valueColor ?? context.cvColors().main;
    if (isEnableIcon != null) {
      rValueColor = isEnableIcon == true ? context.cvColors().textFirst : context.cvColors().textIconCommonQuaternary;
    }

    //这个是进度之间的间距
    bool noNeedMargin = isEnableIcon !=null;

    return Container(
      margin:hasLevelWidget ? EdgeInsets.only(bottom:!noNeedMargin ? 10:0,top: isLastItem ? 0 : !noNeedMargin?10:0) : const EdgeInsets.only(bottom: 10),
      child:  Row(
        crossAxisAlignment: CrossAxisAlignment.start, // 交叉轴对齐，上边对齐
        // mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _checkIconWidget(isEnableIcon,isLastLevelItem),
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
                  style: context.h3().copyWith(
                    color:isFirstItem == null ? lTitleColor : isFirstItem==true ? context.cvColors().textFirst : isTitleColor == null ? lTitleColor : isTitleColor == true ? context.cvColors().textFirst : lTitleColor,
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
                  style: context.h3().copyWith(
                    color: rValueColor,
                    fontWeight: FontWeight.w500,
                    height: 1,
                  ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
            ),
          ),
        ],
      ),
    )
     ;
  }
}
