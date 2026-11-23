
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:reorderables/reorderables.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCDraggableDialogsModel {

  // 大标题
  String? title;
  //
  String? tag;

  MSXJCDraggableDialogsModel({
    this.title,
    this.tag,
  });
}

void showDraggableListDialogs({
  required BuildContext context,
  required String title,
  required List<MSXJCDraggableDialogsModel> datas,
  required ValueChanged<List<MSXJCDraggableDialogsModel>> onChanged,
  String? tips,
  bool? isShowCancel = false,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(10)
          )
      ),
      builder: (context) {
        return MSXJCDraggableListDialogs(
          title: title,
          datas: datas,
          onChanged: onChanged,
          tips: tips,
          isShowCancel: isShowCancel,
        );
      }
  );
}

class MSXJCDraggableListDialogs extends StatefulWidget {
  const MSXJCDraggableListDialogs({
    super.key,
    required this.title,
    required this.datas,
    required this.onChanged,
    this.tips,
    this.isShowCancel = false,
  });

  // 标题
  final String title;
  // 底部提示
  final String? tips;
  // 是否显示底部的取消按钮
  final bool? isShowCancel;
  // 数据源
  final List<MSXJCDraggableDialogsModel> datas;
  // 点击回调
  final ValueChanged<List<MSXJCDraggableDialogsModel>> onChanged;

  @override
  State<MSXJCDraggableListDialogs> createState() => MSX_JCDraggableListDialogsState();
}

class MSX_JCDraggableListDialogsState extends State<MSXJCDraggableListDialogs> {

  final List<Widget> _rows = [];
  //
  late List<MSXJCDraggableDialogsModel> _reorderableItems = [];
  //
  late TextStyle _titleStyle;

  @override
  void initState() {
    super.initState();
    final isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    _titleStyle = TextStyle(
      fontSize: 15,
      color: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF333333),
      fontFamily: "Switzer",
      fontWeight: FontWeight.w500,
    );
    _reorderableItems = widget.datas;
    _rows.clear();
    for (int index = 0; index < widget.datas.length; index++) {
      var element = widget.datas[index];
      _rows.add(
        _draggableListCell(
            model: element,
            index: index
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _bodyWidget(context);
  }

  Widget _bodyWidget(BuildContext context) {
    List<Widget> childrens = [
      _titleWidget(),
      _buildReorderableList(),
    ];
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
          padding: const EdgeInsets.only(left: 20, right: 20, top: 6, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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

  Widget _buildReorderableList() {
    void onReorder(int oldIndex, int newIndex) {
      setState(() {
        Widget row = _rows.removeAt(oldIndex);
        _rows.insert(newIndex, row);
      });
      final datas = _reorderableItems.removeAt(oldIndex);
      _reorderableItems.insert(newIndex, datas);
      widget.onChanged(_reorderableItems);
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      child: ReorderableColumn(
        onReorder: onReorder,
        children: _rows,
      ),
    );
  }

  Widget _draggableListCell({
    required MSXJCDraggableDialogsModel model,
    required int index,
  }) {
    return Container(
      height: 50,
      width: kJCScreenUtil.screenWidth - 40,
      key: ValueKey(index),
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            model.title ?? "",
            style: _titleStyle,
          ),
          SvgPicture.asset(
              width: 20,
              height: 20,
              context.asset(MsximageAsset.assetSvgMsxIconsJcDraggable)
          )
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
          borderRadius: BorderRadius.circular(5)
      ),
      child: RichText(
        textAlign: TextAlign.left,
        text: TextSpan(
            children: [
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
            ]
        ),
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
          child: Text(
              context.l10n().cancel,
              style: context.h2().copyWith(
                height: 1,
                fontWeight: FontWeight.w500,
              )
          )
      ),
    );
  }

  _dismiss(context) {
    Navigator.of(context).pop();
  }
}