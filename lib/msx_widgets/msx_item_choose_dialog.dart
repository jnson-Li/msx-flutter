import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

// 条目选择弹窗
Future showItemChooseDialog(BuildContext context,
    {required List<String> list,
    List<String> showList = const [],
    String? title,
    String? selectedText,
    Color? normalTextColor,
    Color? selectedTextColor,
    int? selectedIndex,
    // 最多显示数
    int? maxShowCount,
    bool? enabledSearch,
    bool? isDismissible,
    bool? isShowDividerLine}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      enableDrag: true,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXItemChooseDialog(
            data: list,
            showData: showList,
            title: title,
            selectedText: selectedText,
            normalTextColor: normalTextColor,
            selectedTextColor: selectedTextColor,
            selectedIndex: selectedIndex,
            maxShowCount: maxShowCount ?? -1,
            enabledSearch: enabledSearch ?? false,
            isShowDividerLine: isShowDividerLine ?? false);
      });
}

class MSXItemChooseDialog extends StatefulWidget {
  const MSXItemChooseDialog(
      {super.key,
      required this.data,
      this.showData,
      this.title,
      this.selectedText,
      this.normalTextColor,
      this.selectedTextColor,
      this.selectedIndex,
      this.maxShowCount = -1,
      this.enabledSearch = false,
      this.isShowDividerLine = false});

  final String? title;

  final List<String> data;

  final List<String>? showData;

  final String? selectedText;

  final Color? normalTextColor;

  final Color? selectedTextColor;

  final int? selectedIndex;

  // 最多显示数
  final int maxShowCount;

  // 是否显示搜索
  final bool enabledSearch;

  /// 是否显示分割线
  final bool isShowDividerLine;

  @override
  State<MSXItemChooseDialog> createState() => MSX_ItemChooseDialogState();
}

class MSX_ItemChooseDialogState extends State<MSXItemChooseDialog> {
  //
  late TextEditingController _controller;

  //
  late bool _inputEmpty = true;

  //
  late List<String> _thisDatas = [];

  //
  late double _bottomPadding = 0;

  @override
  void initState() {
    super.initState();
    _thisDatas = widget.data;
    _controller = TextEditingController();
    _controller.addListener(() {
      setState(() {
        _inputEmpty = _controller.text.isEmpty;
      });
      var list = widget.data
          .filter((element) =>
              element.contains(_controller.text.toUpperCase()) == true)
          .toList();
      setState(() {
        _thisDatas = list;
      });
    });
    _bottomPadding = widget.enabledSearch ? 34 : 0;
  }

  @override
  Widget build(BuildContext context) {
    return _bodyWidget(context);
  }

  Widget _bodyWidget(BuildContext context) {
    // 一个选择项的高度
    const double cellHeight = 60;
    const double spaceLineHeight = 0.5;
    const double lastLineHeight = 8;
    late double maxHeight = 0;
    if (widget.enabledSearch) {
      const showCount = 6;
      maxHeight = showCount * cellHeight +
          (showCount - 1) * spaceLineHeight +
          0.5 * cellHeight;
    } else {
      if (widget.maxShowCount > 0 &&
          widget.maxShowCount <= widget.data.length) {
        maxHeight = widget.maxShowCount * cellHeight +
            (widget.maxShowCount - 1) * spaceLineHeight +
            0.5 * cellHeight;
      }
    }

    Widget childScrollView = SafeArea(
      child: Container(
        padding:
            EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        child: SingleChildScrollView(
          child: Column(
            children: [
              MSXCommonDialogHeaderWidget(
                title: widget.title ?? '',
                titleOnLeft: true,
              ),
              const SizedBox(
                height: 20,
              ),
              widget.enabledSearch ? _topSearchView() : const SizedBox(),
              Container(
                  height: widget.enabledSearch ? maxHeight : null,
                  constraints: maxHeight > 0
                      ? BoxConstraints(maxHeight: maxHeight)
                      : null,
                  decoration:
                      BoxDecoration(borderRadius: BorderRadius.circular(15)),
                  child: ListView.builder(
                      itemCount: _thisDatas.length,
                      shrinkWrap: true,
                      itemBuilder: (context, index) {
                        return InkWell(
                          onTap: () {
                            final title = _thisDatas[index];
                            int myindex = widget.data
                                .indexWhere((element) => element == title);
                            Navigator.of(context).pop({
                              'selectItem': _thisDatas[index],
                              'index': myindex
                            });
                          },
                          child: Column(
                            children: [
                              Container(
                                padding:
                                    const EdgeInsets.fromLTRB(0, 10, 0, 10),
                                child: Row(
                                  children: [
                                    Text(
                                      widget.showData?.isNotEmpty == true
                                          ? widget.showData![index]
                                          : _thisDatas[index],
                                      style: context
                                          .cvColors()
                                          .textFirst
                                          .s16W400,
                                      strutStyle: const StrutStyle(
                                        forceStrutHeight: true,
                                      ),
                                    ),
                                    const Spacer(),
                                    const SizedBox(
                                      width: MSXUIConstants.px_4,
                                    ),
                                    SvgPicture.asset(
                                      context.assetNoDark((widget
                                                      .selectedText ==
                                                  _thisDatas[index] ||
                                              widget.selectedIndex == index)
                                          ? MsximageAsset.assetSvgMsxIconsCommonCircleSelected
                                          : MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
                                      width: 20,
                                      height: 20,
                                      colorFilter: ColorFilter.mode(
                                          (widget.selectedText ==
                                                      _thisDatas[index] ||
                                                  widget.selectedIndex == index)
                                              ? context.cvColors().textFirst
                                              : context.cvColors().textThird,
                                          BlendMode.srcATop),
                                    )
                                  ],
                                ),
                              )
                            ],
                          ),
                        );
                      }),
              )
            ],
          ),
        ),
      ),
    );
    if (widget.enabledSearch) {
      return childScrollView;
    }
    return childScrollView;
  }

  Widget _topSearchView() {
    return Container(
      width: double.infinity,
      height: 40,
      margin: const EdgeInsets.fromLTRB(0, 16, 0, 16),
      decoration: BoxDecoration(
          color: context.cvColors().inputBackground,
          borderRadius: BorderRadius.circular(3)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 10,
          ),
          SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxQuotaSearchIcon)),
          const SizedBox(
            width: 8,
          ),
          Expanded(
              child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            child: TextField(
                controller: _controller,
                style: context.h7().copyWith(height: 1),
                decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: context.l10n().spot_search_symbol,
                    hintStyle: context.h7().copyWith(
                        color: context.cvColors().textIconCommonQuaternary,
                        height: 1),
                    counterText: "")),
          )),
          Offstage(
            offstage: _inputEmpty,
            child: InkWell(
              onTap: () {
                _controller.text = "";
              },
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Image.asset(
                    width: 15,
                    height: 15,
                    context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  _dismiss(context) {
    Navigator.of(context).pop();
  }
}
