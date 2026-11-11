import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';

/// 列表页最常用的筛选条件：搜索关键词（UID / 名称）+ 时间范围。不可变，可比较。
class MSXConsoleKeywordFilter {
  const MSXConsoleKeywordFilter({
    this.keyword = '',
    this.range = const MSXConsoleDateRange.all(),
  });

  final String keyword;
  final MSXConsoleDateRange range;

  MSXConsoleKeywordFilter copyWith({
    String? keyword,
    MSXConsoleDateRange? range,
  }) {
    return MSXConsoleKeywordFilter(
      keyword: keyword ?? this.keyword,
      range: range ?? this.range,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MSXConsoleKeywordFilter &&
      other.keyword == keyword &&
      other.range == range;

  @override
  int get hashCode => Object.hash(keyword, range);
}

/// 关键词 + 起止日期筛选面板（设计稿「佣金筛选」等），点「搜索」返回新条件。
Future<MSXConsoleKeywordFilter?> showMSXConsoleKeywordFilterSheet(
  BuildContext context, {
  required String title,
  required MSXConsoleKeywordFilter initial,
  required String keywordLabel,
  required String keywordHint,
  String? rangeTip,
}) {
  return showMSXConsoleFilterSheet<MSXConsoleKeywordFilter>(
    context,
    title: title,
    initial: initial,
    defaultValue: const MSXConsoleKeywordFilter(),
    builder: (context, value, onChanged) {
      return Column(
        children: [
          MSXConsoleRangeFields(
            range: value.range,
            tip: rangeTip,
            onChanged: (range) => onChanged(value.copyWith(range: range)),
          ),
          MSXConsoleFilterField(
            label: keywordLabel,
            child: MSXConsoleFilterInput(
              key: MSXConsoleKeywordFilterKeys.keyword,
              hint: keywordHint,
              value: value.keyword,
              onChanged: (keyword) =>
                  onChanged(value.copyWith(keyword: keyword.trim())),
            ),
          ),
        ],
      );
    },
  );
}

/// 筛选面板里并排的开始 / 结束日期，点击任一个打开日期滚轮。
class MSXConsoleRangeFields extends StatelessWidget {
  const MSXConsoleRangeFields({
    super.key,
    required this.range,
    required this.onChanged,
    this.tip,
  });

  final MSXConsoleDateRange range;
  final ValueChanged<MSXConsoleDateRange> onChanged;

  /// 时间范围说明，展示在开始日期标签旁
  final String? tip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    Future<void> pick() async {
      final next = await showMSXConsoleDateRangeSheet(context, initial: range);
      if (next != null) {
        onChanged(next);
      }
    }

    return Row(
      children: [
        Expanded(
          child: MSXConsoleFilterField(
            label: l10n.partner_console_start_date,
            labelTip: tip,
            child: MSXConsoleFilterSelectBox(
              key: MSXConsoleKeywordFilterKeys.start,
              text: range.start == null
                  ? null
                  : MSXConsoleDateRange.formatDate(range.start!),
              hint: l10n.partner_console_start_date,
              onTap: pick,
            ),
          ),
        ),
        const SizedBox(width: MSXUIConstants.spacing12),
        Expanded(
          child: MSXConsoleFilterField(
            label: l10n.partner_console_end_date,
            child: MSXConsoleFilterSelectBox(
              key: MSXConsoleKeywordFilterKeys.end,
              text: range.end == null
                  ? null
                  : MSXConsoleDateRange.formatDate(range.end!),
              hint: l10n.partner_console_end_date,
              onTap: pick,
            ),
          ),
        ),
      ],
    );
  }
}

/// 关键词筛选面板里控件的测试定位键。
class MSXConsoleKeywordFilterKeys {
  MSXConsoleKeywordFilterKeys._();

  static const start = Key('partner_console_keyword_filter_start');
  static const end = Key('partner_console_keyword_filter_end');
  static const keyword = Key('partner_console_keyword_filter_keyword');
}
