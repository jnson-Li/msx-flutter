import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_filter_bar.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 卡券页面共用的筛选底部弹窗。
///
/// [title]    弹窗标题（类型 or 状态）
/// [options]  选项列表
/// [selectedKey] 当前选中 key
/// [onSelect] 选中回调
Future<void> showMSXCouponFilterSheet({
  required BuildContext context,
  required String title,
  required List<MSXCouponFilterOption> options,
  required String selectedKey,
  required ValueChanged<String> onSelect,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MSXCouponFilterSheetContent(
      title: title,
      options: options,
      selectedKey: selectedKey,
      onSelect: (key) {
        onSelect(key);
        Navigator.of(ctx).pop();
      },
    ),
  );
}

/// 底部弹窗内容区域
class _MSXCouponFilterSheetContent extends StatelessWidget {
  final String title;
  final List<MSXCouponFilterOption> options;
  final String selectedKey;
  final ValueChanged<String> onSelect;

  const _MSXCouponFilterSheetContent({
    required this.title,
    required this.options,
    required this.selectedKey,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题
          Text(
            title,
            textAlign: TextAlign.left,
            style: context.cvColors().textFirst.s18W500,
          ),
          const SizedBox(height: 18),
          // 选项列表
          ...options.map((item) {
            final isSelected = item.key == selectedKey;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(item.key),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.label,
                      style: context.cvColors().textFirst.s16W400,
                    ),
                    // 选中勾选图标
                    if (isSelected)
                      SvgPicture.asset(
                          context.asset(MsximageAsset
                              .assetSvgMsxIconsCommonCheckedIconV2),
                          width: 20,
                          height: 20)
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
