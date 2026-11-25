import 'package:flutter/material.dart';
import 'package:dartx/dartx.dart';

typedef OptionsCallback = void Function(List<String>);
typedef OptionIndexsCallback = void Function(List<int>);
typedef OptionWidgetBuildCallback = Widget? Function(BuildContext, String, int);

class MSXMyWidget extends StatelessWidget {
  const MSXMyWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return const Placeholder();
  }
}

class MSXMultiSelectorTabWidget extends StatelessWidget {
  const MSXMultiSelectorTabWidget({
    super.key,
    this.direction = Axis.horizontal,
    this.isCompact = true,
    required this.options,
    this.builder,
    this.selectedOptions,
    this.isMulti = true,
    this.multiLimit = 4,
    this.onSelectOptions,
    this.onSelectOptionIndexs,
    this.padding = 8,
    required this.normalTextStyle,
    required this.selectedTextStyle,
  });

  /// 方向
  final Axis direction;

  final bool isCompact;

  /// option 项
  final List<String> options;

  /// option 构建回调
  final OptionWidgetBuildCallback? builder;

  /// 默认选中的 option 项
  final List<String>? selectedOptions;

  /// 是否多选
  final bool isMulti;

  /// 多选限制数量
  final int? multiLimit;

  /// 选择 options 回调
  final OptionsCallback? onSelectOptions;

  /// 选择 options 下标回调
  final OptionIndexsCallback? onSelectOptionIndexs;

  /// 选项 padding
  final double padding;

  /// 普通状态字体主题
  final TextStyle normalTextStyle;

  /// 选中状态字体色
  final TextStyle selectedTextStyle;

  @override
  Widget build(BuildContext context) {
    Set<String> multiOptions = {};

    String? singleOption;
    if (isMulti) {
      if (multiLimit != null) {
        multiOptions = selectedOptions?.take(multiLimit!).toSet() ?? {};
      } else {
        multiOptions = selectedOptions?.toSet() ?? {};
      }
    } else {
      singleOption = selectedOptions?.firstOrNull;
    }
    List<Widget> items = [];
    for (var i = 0; i < options.length; i++) {
      items.add(InkWell(
        onTap: () {
          _toogleOptions(options[i]);
        },
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(
              horizontal: direction == Axis.horizontal ? padding : 0,
              vertical: direction == Axis.vertical ? padding : 0),
          child: builder?.call(context, options[i], i) ??
              Text(options[i],
                  style: isMulti
                      ? multiOptions.contains(options[i])
                          ? selectedTextStyle
                          : normalTextStyle
                      : singleOption == options[i]
                          ? selectedTextStyle
                          : normalTextStyle),
        ),
      ),
      );
    }

    return Flex(
      direction: direction,
      mainAxisSize: isCompact ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment:
          isCompact ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: items,
    );
  }

  void _toogleOptions(String option) {
    if (isMulti) {
      List<String> multiOptions = selectedOptions ?? [];
      if (multiOptions.contains(option)) {
        multiOptions.remove(option);
      } else {
        if (multiLimit != null && multiOptions.length >= multiLimit!) {
          multiOptions[multiLimit! - 1] = option;
        } else {
          multiOptions.add(option);
        }
      }
      onSelectOptions?.call(multiOptions.toList());
      // 转换为索引，筛选并排序
      List<int> selectIndexs =
          multiOptions.map((e) => options.indexOf(e)).toList();
      onSelectOptionIndexs
          ?.call(selectIndexs.filter((element) => element >= 0).sorted());
    } else {
      onSelectOptions?.call([option]);
      // 转换为索引，筛选并排序
      int index = options.indexOf(option);
      onSelectOptionIndexs
          ?.call([index].filter((element) => element >= 0).sorted());
    }
  }
}
