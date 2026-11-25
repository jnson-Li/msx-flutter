import 'dart:io';

import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCDropListModel {
  /// 标题
  String title = "";

  /// 是否显示左边的图标(默认不显示)
  bool showInfo = false;

  MSXJCDropListModel({
    required this.title,
    this.showInfo = false,
  });
}

class MSXJCDropListView extends ConsumerStatefulWidget {
  const MSXJCDropListView({
    super.key,
    this.top,
    this.index = 0,
    this.textStyle,
    this.bgColor,
    this.showArrow = true,
    this.textAlign = TextAlign.left,
    this.height = double.infinity,
    this.infoOnChanged,
    required this.values,
    required this.onChanged,
  });

  /// 初始化默认选择
  final int index;

  /// 距离顶部的距离
  final double? top;

  /// 是否显示右边的向下箭头（默认显示）
  final bool showArrow;

  /// 选择项
  final List<MSXJCDropListModel> values;

  /// 选择回调
  final ValueChanged<int> onChanged;

  /// 左边图标点击回调
  final ValueChanged<int>? infoOnChanged;

  /// 字体样式
  final TextStyle? textStyle;

  /// 字体对齐
  final TextAlign textAlign;

  /// 背景颜色
  final Color? bgColor;

  ///
  final double height;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCDropListViewState();
  }
}

class MSXJCDropListViewState extends ConsumerState<MSXJCDropListView> {
  ///
  final _globalKey = GlobalKey();

  @override
  void initState() {
    super.initState();
  }

  _afterLayout() {
    setState(() {
      Rect? containerRect = _globalKey.globalPaintBounds;
      double top = Platform.isIOS
          ? (containerRect?.bottom ?? 0) + 5 - kJCScreenUtil.appBarHeight
          : (containerRect?.bottom ?? 0) - kJCScreenUtil.statusBarHeight;
      showDropListDialog(
        context: context,
        selectedIndex: widget.index,
        top: widget.top ?? top,
        width: containerRect?.width ?? 243,
        left: containerRect?.left ?? 16,
        values: widget.values,
        onChanged: widget.onChanged,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    MSXJCDropListModel model = widget.values[widget.index];
    return InkWell(
      onTap: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _afterLayout();
        });
      },
      child: Container(
        height: widget.height,
        key: _globalKey,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 10, right: 10),
        decoration: BoxDecoration(
          color: widget.bgColor,
          borderRadius: const BorderRadius.all(Radius.circular(4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            model.showInfo
                ? InkWell(
                    onTap: () {
                      widget.infoOnChanged!(widget.index);
                    },
                    child: Container(
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.only(right: 5),
                      child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxSpotInfoIcon),
                          width: 14,
                          height: 14),
                    ),
                  )
                : const SizedBox(),
            Expanded(
                child: Text(model.title,
                    textAlign: widget.textAlign,
                    style: widget.textStyle ??
                        context.font14().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: FontWeight.w500,
                            ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ))),
            widget.showArrow == true
                ? SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxSpotArrowDropDown,
                        noDark: true),
                    width: 6,
                    height: 4,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor, BlendMode.srcATop),
                  )
                : const SizedBox(),
          ],
        ),
      ),
    );
  }
}

void showDropListDialog({
  required BuildContext context,
  required int selectedIndex,
  double? top,
  double? width,
  double? left,
  required ValueChanged<int> onChanged,
  required List<MSXJCDropListModel> values,
}) {
  showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (context) {
        return Stack(
          children: [
            Positioned(
              width: width,
              top: top,
              left: left ?? 16,
              child: MSXJCDropListDialog(
                selectedIndex: selectedIndex,
                values: values,
                onChanged: (index) {
                  onChanged.call(index);
                },
              ),
            )
          ],
        );
      },
  );
}

class MSXJCDropListDialog extends StatelessWidget {
  const MSXJCDropListDialog({
    super.key,
    this.selectedIndex = 0,
    required this.values,
    required this.onChanged,
  });

  ///
  final int selectedIndex;

  ///
  final List<MSXJCDropListModel> values;

  ///
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    ///
    List<Widget> dropdownListItems = [];
    for (var index = 0; index < values.length; index++) {
      dropdownListItems.add(getTypeItem(context, index));
    }

    return Container(
      width: double.infinity,
      height: 5 + kDropdownListHeight * values.length + 5,
      padding: const EdgeInsets.only(top: 5, bottom: 5),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        boxShadow: [
          BoxShadow(
            color: context.cvColors().blackWhiteA8,
            blurRadius: 2, // 阴影模糊程度
            spreadRadius: 2, // 阴影扩散程度
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: dropdownListItems,
      ),
    );
  }

  Widget getTypeItem(BuildContext context, int index) {
    MSXJCDropListModel model = values[index];
    return InkWell(
      onTap: () {
        onChanged.call(index);
        Navigator.of(context).pop();
      },
      child: Container(
        height: 30,
        width: double.infinity,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 10, right: 10),
        child: Text(
          model.title,
          style: context.h4().copyWith(
              color: selectedIndex == index
                  ? context.cvColors().main
                  : context.cvColors().textFirst),
        ),
      ),
    );
  }
}
