import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

Future<dynamic> showIntervalSelectDialog(
    {required BuildContext context,
    double? top,
    MSXKlineInterval? selectInterval,
    required List<MSXKlineInterval> intervals,
    int crossAxisCount = 4,
    double childAspectRatio = 3,
    ValueChanged<MSXKlineInterval>? onSelect,
    VoidCallback? onSortIntervals}) {
  return showDialog(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) {
      return Stack(
        children: [
          Positioned(
            top: top,
            left: 0,
            right: 0,
            bottom: 0,
            child: InkWell(
              onTap: () => context.popHybrid(),
              child: Container(
                color: context.cvColors().textBlackA40,
              ),
            ),
          ),
          Positioned(
            top: top,
            left: 0,
            right: 0,
            child: MSXKlineMoreIntervalWidget(
              intervals: intervals,
              selectedInterval: selectInterval,
              crossAxisCount: crossAxisCount,
              childAspectRatio: childAspectRatio,
              onSelect: onSelect,
              onSortIntervals: onSortIntervals,
            ),
          )
        ],
      );
    },
  );
}

class MSXKlineMoreIntervalWidget extends StatelessWidget {
  const MSXKlineMoreIntervalWidget(
      {super.key,
      required this.intervals,
      this.selectedInterval,
      this.crossAxisCount = 4,
      this.childAspectRatio = 3,
      this.onSelect,
      this.onSortIntervals});

  /// 全部时间间隔
  final List<MSXKlineInterval> intervals;

  /// 选中的时间间隔
  final MSXKlineInterval? selectedInterval;

  /// 每行元素数量
  final int crossAxisCount;

  /// 元素的宽高比
  final double childAspectRatio;

  /// 选中时间间隔
  final ValueChanged<MSXKlineInterval>? onSelect;

  /// 周期排序
  final VoidCallback? onSortIntervals;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(MediaQuery.of(context).padding.left, 0,
          MediaQuery.of(context).padding.right, 0),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(10),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          GridView.builder(
            shrinkWrap: true,
            itemCount: intervals.length,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 10,
              crossAxisSpacing: 8,
              childAspectRatio: childAspectRatio,
            ),
            itemBuilder: (context, index) {
              var interval = intervals[index];
              var isSelected = selectedInterval == interval;
              return InkWell(
                onTap: () {
                  onSelect?.call(interval);
                  context.popHybrid();
                },
                // 周期选项：按设计稿 Selector（Fill）样式，圆角 6、底色为输入框底色。
                // 选中态仅增加 1px 的 text primary 描边，文字颜色与未选中一致；
                // 描边画在装饰层，不会改变网格单元的尺寸。
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: context.cvColors().inputBackground,
                    border: isSelected
                        ? Border.all(
                            color: context.cvColors().borderInput, width: 1)
                        : null,
                  ),
                  child: Text(
                    interval.l10n(context),
                    style: context
                        .h4()
                        .copyWith(color: context.cvColors().textFirst),
                  ),
                ),
              );
            },
          ),
          Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                    width: 0.5,
                    color: context.cvColors().inputBackground,
                    style: BorderStyle.solid),
              ),
            ),
          ),
          InkWell(
            onTap: () {
              context.popHybrid();
              onSortIntervals?.call();
            },
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().k_line_sort_interval,
                    style: context.h4().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium),
                  ),
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                    width: 8,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
