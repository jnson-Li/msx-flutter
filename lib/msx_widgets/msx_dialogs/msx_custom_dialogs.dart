import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

enum MSXJCMarkAlign {
  none,
  topRight,
  bottomRight,
}

void showCustomListDialogs({
  //
  required BuildContext context,
  // 标题
  required String title,
  // 自定义的列表
  required List<Widget> childrens,
  // 点击回调
  required ValueChanged<int> onChanged,
  // 选择的角标的位置
  required MSXJCMarkAlign markAlign,
  // 底部的提示文字
  String? tips,
  // 复选框的标题
  String? checkBoxTitle,
  // 复选框的默认选择状态
  bool? checkBoxValue,
  // 复选框的点击回调
  ValueChanged<bool?>? checkBoxOnChanged,
  // 复选框后面的提示事件
  GestureTapCallback? checkBoxTipsOnTap,
  // 是否显示取消
  bool? isShowCancel = false,
  // 默认选择的index
  int? selectedIndex = 0,
  // 选择选项自动隐藏弹窗
  bool autoHideDialogs = false,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXJCCustomListDialogs(
          title: title,
          childrens: childrens,
          onChanged: onChanged,
          tips: tips,
          isShowCancel: isShowCancel,
          selectedIndex: selectedIndex ?? 0,
          markAlign: markAlign,
          checkBoxTitle: checkBoxTitle,
          checkBoxValue: checkBoxValue,
          checkBoxOnChanged: checkBoxOnChanged,
          checkBoxTipsOnTap: checkBoxTipsOnTap,
          autoHideDialogs: autoHideDialogs,
        );
      });
}

class MSXJCCustomListDialogs extends StatefulWidget {
  const MSXJCCustomListDialogs({
    super.key,
    required this.title,
    required this.childrens,
    required this.onChanged,
    required this.markAlign,
    this.tips,
    this.isShowCancel = false,
    this.selectedIndex = 0,
    this.checkBoxTitle,
    this.checkBoxOnChanged,
    this.checkBoxTipsOnTap,
    this.checkBoxValue,
    this.autoHideDialogs = false,
  });

  // 标题
  final String title;
  // 底部提示
  final String? tips;
  // 是否显示底部的取消按钮
  final bool? isShowCancel;
  // 数据源
  final List<Widget> childrens;
  // 点击回调
  final ValueChanged<int> onChanged;
  //
  final MSXJCMarkAlign markAlign;
  //
  final int selectedIndex;
  // 复选框的标题
  final String? checkBoxTitle;
  // 复选框的默认选择状态
  final bool? checkBoxValue;
  // 复选框的点击回调
  final ValueChanged<bool?>? checkBoxOnChanged;
  // 复选框后面的提示事件
  final GestureTapCallback? checkBoxTipsOnTap;
  // 选择选项自动隐藏弹窗
  final bool autoHideDialogs;

  @override
  State<MSXJCCustomListDialogs> createState() => MSX_JCCustomListDialogsState();
}

class MSX_JCCustomListDialogsState extends State<MSXJCCustomListDialogs> {
  late int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    return _bodyWidget(context);
  }

  Widget _bodyWidget(BuildContext context) {
    List<Widget> childrens = [
      MSXCommonDialogHeaderWidget(
        titleOnLeft: true,
        title: widget.title,
      ),
      _buildOptions(),
    ];
    if (widget.checkBoxTitle.isNotNullOrEmpty) {
      childrens.add(
        _checkBoxWidget(),
      );
    }
    if (widget.tips.isNotNullOrEmpty) {
      childrens.add(
        _tipsWidget(),
      );
    }
    if (widget.isShowCancel == true) {
      childrens.add(
        _cancelWidget(),
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding:
              const EdgeInsets.only(left: 16, right: 16, top: 6, bottom: 20),
          child: Column(
            children: childrens,
          ),
        ),
      ),
    );
  }

  Widget _titleWidget() {
    return Column(
      children: [
        Container(
          width: 33,
          height: 4,
          decoration: BoxDecoration(
            color: context.cvColors().divideSecondLine,
            borderRadius: BorderRadius.circular(100),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              widget.title,
              style: context.font18().copyWith(
                    fontWeight: FontWeight.w500,
                    color: context.cvColors().textFirst,
                  ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOptions() {
    List<Widget> childrens = [];
    for (int index = 0; index < widget.childrens.length; index++) {
      var element = widget.childrens[index];
      childrens.add(
        _buildSelectableOption(child: element, index: index),
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 16),
      child: Column(
        children: childrens,
      ),
    );
  }

  Widget _buildSelectableOption({
    required Widget child,
    required int index,
  }) {
    return InkWell(
      onTap: () {
        if (_selectedIndex != index) {
          setState(() {
            _selectedIndex = index;
          });
          widget.onChanged(index);
          if (widget.autoHideDialogs == true) {
            _dismiss(context);
          }
        }
      },
      child: Stack(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 15),
            decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                border: Border.all(
                  width: 1,
                  color: index == _selectedIndex
                      ? context.cvColors().textFirst
                      : context.cvColors().buttonBorder,
                  style: BorderStyle.solid,
                ),
                borderRadius: BorderRadius.circular(8)),
            child: child,
          ),
          index == _selectedIndex ? _positionedMarkWidget() : const SizedBox(),
        ],
      ),
    );
  }

  Widget _positionedMarkWidget() {
    if (widget.markAlign == MSXJCMarkAlign.topRight) {
      return Positioned(
          top: 16,
          right: 0,
          child: SvgPicture.asset(
              width: 23,
              height: 21,
              context.asset(MsximageAsset.assetSvgMsxIconsTopRight)));
    } else if (widget.markAlign == MSXJCMarkAlign.bottomRight) {
      return Positioned(
          bottom: 0,
          right: 0,
          child: SvgPicture.asset(
              width: 23,
              height: 21,
              context.asset(MsximageAsset.assetSvgMsxIconsBottomRight)));
    } else {
      return const SizedBox();
    }
  }

  // 复选框
  Widget _checkBoxWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      // decoration: BoxDecoration(
      //     color: context.cvColors().bgSecond,
      //     borderRadius: BorderRadius.circular(5)
      // ),
      child: Row(
        children: [
          MSXCheckboxView(
            title: widget.checkBoxTitle ?? "",
            value: widget.checkBoxValue ?? false,
            onChanged: widget.checkBoxOnChanged,
          ),
          const SizedBox(
            width: 5,
          ),
          widget.checkBoxTipsOnTap != null
              ? InkWell(
                  onTap: widget.checkBoxTipsOnTap,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsFuturesIconInfo),
                    width: 14,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textSecond, BlendMode.srcATop),
                  ),
                )
              : const SizedBox(),
        ],
      ),
    );
  }

  // 提示
  Widget _tipsWidget() {
    final style = context.font12().copyWith(
          fontWeight: FontWeight.w400,
          color: context.cvColors().textDisable,
          height: 1.4,
        );
    return Container(
      margin: const EdgeInsets.only(top: 0),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
          // color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(5)),
      child: RichText(
        textAlign: TextAlign.left,
        text: TextSpan(children: [
          // TextSpan(
          //   text: "${context.l10n().info}: ",
          //   style: style,
          // ),
          TextSpan(
            text: widget.tips ?? "",
            style: style.copyWith(
              color: context.cvColors().textThird,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _cancelWidget() {
    return Container(
      padding: const EdgeInsets.only(top: 18, bottom: 18),
      child: InkWell(
          onTap: () {
            _dismiss(context);
          },
          child: Text(context.l10n().cancel,
              style: context.h2().copyWith(
                    height: 1,
                    fontWeight: FontWeight.w500,
                  ))),
    );
  }

  _dismiss(context) {
    Navigator.of(context).pop();
  }
}
