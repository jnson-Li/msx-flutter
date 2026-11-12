import 'package:flutter/material.dart';

/// 按日期分组后的扁平行：日期标题行或条目行
///
/// 分组列表拼成一维数组交给 `ListView.builder`，避免嵌套 Column 导致整组测量；
/// [isLastInGroup] 在组装时计算，时间轴据此在分组末条截断竖线。
class MSXNewsPointDayRow<T> {
  /// 日期标题行的日期（本地日历日）；条目行为 null
  final DateTime? day;
  final T? item;
  final bool isLastInGroup;

  const MSXNewsPointDayRow.header(DateTime this.day)
      : item = null,
        isLastInGroup = false;

  const MSXNewsPointDayRow.item(T this.item, {required this.isLastInGroup})
      : day = null;

  bool get isHeader => day != null;
}

/// 将已按时间倒序排列的条目按本地日历日分组
///
/// 时间无法解析的条目归入当前分组（列表开头无分组时不插入标题），保持接口原有顺序。
List<MSXNewsPointDayRow<T>> msxNewsPointGroupByDay<T>(
  List<T> items,
  DateTime? Function(T item) timeOf,
) {
  final rows = <MSXNewsPointDayRow<T>>[];
  DateTime? currentDay;
  for (final item in items) {
    final time = timeOf(item);
    final day = time == null ? null : DateUtils.dateOnly(time);
    if (day != null && day != currentDay) {
      _markLastInGroup(rows);
      rows.add(MSXNewsPointDayRow<T>.header(day));
      currentDay = day;
    }
    rows.add(MSXNewsPointDayRow<T>.item(item, isLastInGroup: false));
  }
  _markLastInGroup(rows);
  return rows;
}

/// 把当前分组最后一个条目行标记为组末
void _markLastInGroup<T>(List<MSXNewsPointDayRow<T>> rows) {
  if (rows.isEmpty || rows.last.isHeader) return;
  final last = rows.removeLast();
  rows.add(MSXNewsPointDayRow<T>.item(last.item as T, isLastInGroup: true));
}
