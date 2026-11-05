import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 选项行右侧图标。
enum MSXOptionSheetTrailing {
  /// 单选筛选：仅选中行显示对号，未选中行文字置灰。
  checkedOnSelected,

  /// 入口选择：每行显示右箭头，文字统一为主文字色。
  arrow,
}

/// 带拖动条的选项底部弹窗，标题可选。只负责内容，由调用方用 showModalBottomSheet 弹出并在回调中关闭。
class MSXOptionBottomSheet extends StatelessWidget {
  const MSXOptionBottomSheet({
    super.key,
    this.title,
    required this.labels,
    this.selectedIndex,
    this.trailing = MSXOptionSheetTrailing.checkedOnSelected,
    required this.onSelected,
  });

  final String? title;
  final List<String> labels;
  final int? selectedIndex;
  final MSXOptionSheetTrailing trailing;
  final ValueChanged<int> onSelected;

  static const arrowKey = ValueKey('msx_option_sheet_arrow');
  static const checkedKey = ValueKey('msx_option_sheet_checked');

  @override
  Widget build(BuildContext context) {
    // 结构：拖动条、可选标题、选项列表，底部留出安全区。
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: context.cvColors().borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title!,
                  style: context.font18().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          for (var index = 0; index < labels.length; index++)
            _buildRow(context, index),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, int index) {
    final selected = index == selectedIndex;
    final highlighted = trailing == MSXOptionSheetTrailing.arrow || selected;
    return InkWell(
      onTap: () => onSelected(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                labels[index],
                style: context.font16().copyWith(
                      color: highlighted
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            if (trailing == MSXOptionSheetTrailing.arrow)
              SvgPicture.asset(
                key: arrowKey,
                context.asset(
                  MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                  noDark: true,
                ),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textThird,
                  BlendMode.srcIn,
                ),
              )
            else if (selected)
              SvgPicture.asset(
                key: checkedKey,
                context.asset(
                  MsximageAsset.assetSvgMsxIconsCommonCheckedIcon,
                  noDark: true,
                ),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcATop,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
