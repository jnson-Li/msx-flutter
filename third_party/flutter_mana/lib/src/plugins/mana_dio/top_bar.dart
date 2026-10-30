import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';

class TopBar extends StatelessWidget {
  final List<String> methods;
  final String selectedMethod;
  final ValueChanged<String> onMethodSelected;
  final bool filterEnabled;
  final VoidCallback onToggleFilter;
  final bool sortAscending;
  final VoidCallback onToggleSort;
  final String? noResponseLabel;

  const TopBar({
    super.key,
    required this.methods,
    required this.selectedMethod,
    required this.onMethodSelected,
    required this.filterEnabled,
    required this.onToggleFilter,
    required this.sortAscending,
    required this.onToggleSort,
    this.noResponseLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  ManaDioCollector().clear();
                },
                icon: const Icon(Icons.block_flipped, size: 16),
              ),
              Expanded(
                // 分类数量增加时在按钮区内横向滚动，避免挤压右侧排序和筛选操作。
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final method in methods)
                        FilterChip(
                          showCheckmark: false,
                          side: BorderSide.none,
                          backgroundColor: Colors.white,
                          selectedColor: Colors.grey[200],
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          labelPadding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          selected: selectedMethod == method,
                          label: Text(
                            method == 'NoResponse'
                                ? noResponseLabel ?? method
                                : method,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onSelected: (_) => onMethodSelected(method),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            IconButton(
              tooltip: sortAscending ? '时间升序' : '时间降序',
              onPressed: onToggleSort,
              icon: Icon(
                sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                size: 16,
              ),
            ),
            IconButton(
              onPressed: onToggleFilter,
              icon: Icon(
                filterEnabled
                    ? Icons.filter_alt_outlined
                    : Icons.filter_alt_off_outlined,
                size: 16,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
