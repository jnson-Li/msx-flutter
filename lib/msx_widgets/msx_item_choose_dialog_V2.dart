import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

// 条目选择弹窗
Future showItemChooseDialogV2(
  BuildContext context, {
  required List<String> list,
  required String title,
  int selectedIndex = 0,
  ItemSelectCallBack? onSelect,
}) {
  return showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    context: context,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (context) {
      return MSXCustomDialog(
        list: list,
        title: title,
        selected: selectedIndex,
        onSelect: onSelect,
      );
    },
  );
}

typedef ItemSelectCallBack = void Function(int index);

class MSXCustomDialog extends StatefulWidget {
  const MSXCustomDialog({
    super.key,
    required this.title,
    required this.list,
    this.selected = 0,
    this.onSelect,
  });

  final String title;
  final int selected;
  final List<String> list;
  final ItemSelectCallBack? onSelect;

  @override
  State<MSXCustomDialog> createState() => MSX_SortSelectionDialogState();
}

class MSX_SortSelectionDialogState extends State<MSXCustomDialog> {
  int mIndex = 0;

  @override
  void initState() {
    super.initState();
    mIndex = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    // 屏幕最大可用高度（底部安全区已包含在 sheetBottomPadding 中）
    final double maxScreenHeight = MediaQuery.of(context).size.height * 0.6; // 最大高度限制为屏幕60%
    const double indicatorHeight = 16; // 顶部指示器高度
    const double titleHeight = 48; // 标题区高度（紧凑设置）
    const double itemHeight = 40; // 单个列表项高度
    final double bottomPadding = kJCScreenUtil.sheetBottomPadding; // 底部安全区

    // 计算内容总高度（无冗余）
    final double contentTotalHeight =
        indicatorHeight + titleHeight + (itemHeight * widget.list.length) + bottomPadding;
    // 最终高度：取“内容总高度”和“屏幕最大高度”的最小值（自适应+限制最大高度）
    final double finalHeight =
        contentTotalHeight > maxScreenHeight ? maxScreenHeight : contentTotalHeight;

    return SafeArea(
      child: Container(
        // 关键1：固定最终高度（自适应+最大限制），替代冲突的 constraints
        height: finalHeight,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          color: context.cvColors().bgFirst, // 用主题背景色，与弹窗外层一致
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min, // 关键2：Column 高度贴合子内容
          children: [
            // 1. 顶部指示器（高度16，无多余间距）
            Container(
              height: indicatorHeight,
              alignment: Alignment.center,
              child: Container(
                height: 4,
                width: 33,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: context.cvColors().divideSecondLine,
                ),
              ),
            ),
            // 2. 标题区（高度48，紧凑布局）
            Container(
              height: titleHeight,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.centerLeft,
              child: Text(
                widget.title,
                style: context.cvColors().textFirst.s18W600,
              ),
            ),
            // 3. 列表内容（核心：shrinkWrap=true 让列表自适应内容高度）
            Expanded(
              child: ListView.builder(
                shrinkWrap: true, // 关键3：内容少时收缩高度，无多余空白
                physics: contentTotalHeight > maxScreenHeight
                    ? const AlwaysScrollableScrollPhysics()
                    : const NeverScrollableScrollPhysics(), // 内容不够时禁止滚动
                padding: EdgeInsets.zero,
                itemCount: widget.list.length,
                itemBuilder: _itemBuilder,
              ),
            ),
            // 4. 底部安全区（仅保留必要padding，无冗余）
            SizedBox(height: bottomPadding),
          ],
        ),
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    String itemName = widget.list[index];
    return InkWell(
      onTap: () {
        setState(() => mIndex = index);
        widget.onSelect?.call(index);
        context.popHybrid();
      },
      child: Container(
        height: 40, // 固定列表项高度，保证布局统一
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center, // 让文字和选中图标垂直居中
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              itemName,
              style: context.cvColors().textFirst.s14W500,
            ),
            Visibility(
              visible: mIndex == index,
              child: SvgPicture.asset(
                MsximageAsset.assetSvgMsxIconsCommonCircleSelected,
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
