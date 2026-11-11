import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

/// 先弹出快捷范围列表；选「自定义」时再弹出日期滚轮。任一步关闭都返回 null。
Future<MSXConsoleDateRange?> pickMSXConsoleDateRange(
  BuildContext context, {
  required MSXConsoleDateRange current,
  List<MSXConsoleDatePreset> presets = const [
    MSXConsoleDatePreset.all,
    MSXConsoleDatePreset.today,
    MSXConsoleDatePreset.last7Days,
    MSXConsoleDatePreset.last30Days,
    MSXConsoleDatePreset.last90Days,
    MSXConsoleDatePreset.custom,
  ],
  DateTime Function()? now,
}) async {
  final l10n = context.l10n();
  final today = (now ?? DateTime.now)();
  final id = await showMSXConsoleSelectSheet(
    context,
    title: l10n.partner_console_time_range,
    selectedId: current.preset.name,
    defaultId: presets.first.name,
    options: [
      for (final preset in presets)
        MSXConsoleOption(
          id: preset.name,
          label: preset == MSXConsoleDatePreset.custom
              ? l10n.customize
              : MSXConsoleDateRange.preset(preset, now: today).label(l10n),
        ),
    ],
  );
  if (id == null || !context.mounted) {
    return null;
  }
  final preset = MSXConsoleDatePreset.values.byName(id);
  if (preset != MSXConsoleDatePreset.custom) {
    return MSXConsoleDateRange.preset(preset, now: today);
  }
  final initial = current.preset == MSXConsoleDatePreset.custom
      ? current
      : MSXConsoleDateRange.preset(MSXConsoleDatePreset.custom, now: today);
  return showMSXConsoleDateRangeSheet(context, initial: initial, now: now);
}

/// 弹出自定义时间范围：开始 / 结束两个页签 + 年月日滚轮，最晚只能选到今天。
Future<MSXConsoleDateRange?> showMSXConsoleDateRangeSheet(
  BuildContext context, {
  required MSXConsoleDateRange initial,
  DateTime Function()? now,
}) {
  return showModalBottomSheet<MSXConsoleDateRange>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => MSXConsoleDateRangePanel(
      initial: initial,
      now: now,
      onClose: () => Navigator.of(sheetContext).pop(),
      onConfirm: (range) => Navigator.of(sheetContext).pop(range),
    ),
  );
}

/// 自定义时间范围面板。重置回到打开时的范围。
class MSXConsoleDateRangePanel extends StatefulWidget {
  const MSXConsoleDateRangePanel({
    super.key,
    required this.initial,
    required this.onClose,
    required this.onConfirm,
    this.now,
  });

  final MSXConsoleDateRange initial;
  final VoidCallback onClose;
  final ValueChanged<MSXConsoleDateRange> onConfirm;
  final DateTime Function()? now;

  static const startTabKey = Key('partner_console_date_start_tab');
  static const endTabKey = Key('partner_console_date_end_tab');
  static const pickerKey = Key('partner_console_date_picker');
  static const yearWheelKey = Key('partner_console_date_year_wheel');
  static const monthWheelKey = Key('partner_console_date_month_wheel');
  static const dayWheelKey = Key('partner_console_date_day_wheel');

  /// 滚轮可选的最早年份，最晚为今天。
  static const minYear = 1970;

  @override
  State<MSXConsoleDateRangePanel> createState() =>
      _MSXConsoleDateRangePanelState();
}

class _MSXConsoleDateRangePanelState extends State<MSXConsoleDateRangePanel> {
  late MSXConsoleDateRangeDraft _draft = _initialDraft();
  bool _editingStart = true;

  late final DateTime _today =
      MSXConsoleDateRange.dateOnly((widget.now ?? DateTime.now)());

  MSXConsoleDateRangeDraft _initialDraft() {
    final range = widget.initial.isAll
        ? MSXConsoleDateRange.preset(
            MSXConsoleDatePreset.custom,
            now: (widget.now ?? DateTime.now)(),
          )
        : widget.initial;
    return MSXConsoleDateRangeDraft(range.start!, range.end!);
  }

  void _onDateChanged(DateTime value) {
    setState(() {
      if (_editingStart) {
        _draft.updateStart(value);
      } else {
        _draft.updateEnd(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final selected = _editingStart ? _draft.start : _draft.end;
    return MSXModal(
      title: l10n.partner_console_time_range,
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      onClose: widget.onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 开始 / 结束页签：当前编辑的一端描边高亮
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MSXUIConstants.spacing16,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _DateTab(
                    key: MSXConsoleDateRangePanel.startTabKey,
                    text: MSXConsoleDateRange.formatDate(_draft.start),
                    active: _editingStart,
                    onTap: () => setState(() => _editingStart = true),
                  ),
                ),
                const SizedBox(width: MSXUIConstants.spacing12),
                Expanded(
                  child: _DateTab(
                    key: MSXConsoleDateRangePanel.endTabKey,
                    text: MSXConsoleDateRange.formatDate(_draft.end),
                    active: !_editingStart,
                    onTap: () => setState(() => _editingStart = false),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: MSXUIConstants.spacing8),
          // 年月日数字滚轮：切换页签时重建，定位到该端日期
          _ConsoleDateWheel(
            key: ValueKey(
              '${MSXConsoleDateRangePanel.pickerKey}_$_editingStart',
            ),
            value: selected,
            maximumDate: _today,
            onChanged: _onDateChanged,
          ),
          MSXConsoleSheetFooter(
            onReset: () => setState(() {
              _draft = _initialDraft();
              _editingStart = true;
            }),
            onConfirm: () => widget.onConfirm(_draft.toRange()),
          ),
        ],
      ),
    );
  }
}

class _DateTab extends StatelessWidget {
  const _DateTab({
    super.key,
    required this.text,
    required this.active,
    required this.onTap,
  });

  final String text;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: MSXUIConstants.px_40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
          border: Border.all(
            color: active ? colors.textFirst : colors.bgInput,
            width: MSXUIConstants.px_1,
          ),
        ),
        child: Text(
          text,
          style: colors.textFirst.s14W400.copyWith(height: 1.3),
        ),
      ),
    );
  }
}

/// 年月日数字滚轮：可选 [MSXConsoleDateRangePanel.minYear] 年 1 月 1 日至 [maximumDate]。
class _ConsoleDateWheel extends StatefulWidget {
  const _ConsoleDateWheel({
    super.key,
    required this.value,
    required this.maximumDate,
    required this.onChanged,
  });

  final DateTime value;
  final DateTime maximumDate;
  final ValueChanged<DateTime> onChanged;

  @override
  State<_ConsoleDateWheel> createState() => _ConsoleDateWheelState();
}

class _ConsoleDateWheelState extends State<_ConsoleDateWheel> {
  static const _minYear = MSXConsoleDateRangePanel.minYear;

  late int _year = widget.value.year.clamp(_minYear, _max.year);
  late int _month = widget.value.month;
  late int _day = widget.value.day;

  // 月、日列被截断时递增，用于重建该列。可选项变少时滚轮只静默修正位置、
  // 不回调，沿用旧状态会导致之后滚回原位置时丢失选择。
  int _monthGeneration = 0;
  int _dayGeneration = 0;

  DateTime get _max => widget.maximumDate;

  int get _maxMonth => _year == _max.year ? _max.month : 12;

  int get _maxDay => _year == _max.year && _month == _max.month
      ? _max.day
      : DateUtils.getDaysInMonth(_year, _month);

  // 先写入滚动的列，再按新年月把月、日截断到上限（如 3/31 切到 2 月变 2/28），
  // 保证不会选出不存在或晚于今天的日期。
  void _update({int? year, int? month, int? day}) {
    final before = DateTime(_year, _month, _day);
    setState(() {
      _year = year ?? _year;
      final requestedMonth = month ?? _month;
      _month = requestedMonth.clamp(1, _maxMonth);
      if (_month != requestedMonth) {
        _monthGeneration++;
      }
      final requestedDay = day ?? _day;
      _day = requestedDay.clamp(1, _maxDay);
      if (_day != requestedDay) {
        _dayGeneration++;
      }
    });
    final after = DateTime(_year, _month, _day);
    if (after != before) {
      widget.onChanged(after);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 三列平分宽度，每列的上下分割线拼成整行选中区
    return SizedBox(
      height: 230,
      child: Row(
        children: [
          Expanded(
            child: _ConsoleWheelColumn(
              key: MSXConsoleDateRangePanel.yearWheelKey,
              count: _max.year - _minYear + 1,
              selectedIndex: _year - _minYear,
              label: (index) => '${index + _minYear}',
              onChanged: (index) => _update(year: index + _minYear),
            ),
          ),
          Expanded(
            child: KeyedSubtree(
              key: MSXConsoleDateRangePanel.monthWheelKey,
              child: _ConsoleWheelColumn(
                key: ValueKey(_monthGeneration),
                count: _maxMonth,
                selectedIndex: _month - 1,
                label: (index) => '${index + 1}'.padLeft(2, '0'),
                onChanged: (index) => _update(month: index + 1),
              ),
            ),
          ),
          Expanded(
            child: KeyedSubtree(
              key: MSXConsoleDateRangePanel.dayWheelKey,
              child: _ConsoleWheelColumn(
                key: ValueKey(_dayGeneration),
                count: _maxDay,
                selectedIndex: _day - 1,
                label: (index) => '${index + 1}'.padLeft(2, '0'),
                onChanged: (index) => _update(day: index + 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 单列数字滚轮：选中行用上下分割线标识，离选中项越远字号越小、颜色越浅。
class _ConsoleWheelColumn extends StatefulWidget {
  const _ConsoleWheelColumn({
    super.key,
    required this.count,
    required this.selectedIndex,
    required this.label,
    required this.onChanged,
  });

  final int count;
  final int selectedIndex;
  final String Function(int index) label;
  final ValueChanged<int> onChanged;

  @override
  State<_ConsoleWheelColumn> createState() => _ConsoleWheelColumnState();
}

class _ConsoleWheelColumnState extends State<_ConsoleWheelColumn> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: widget.selectedIndex);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  TextStyle _style(int distance) {
    final colors = context.cvColors();
    if (distance == 0) {
      return colors.textFirst.s22W500.copyWith(fontWeight: FontWeight.w400);
    }
    if (distance == 1) {
      return colors.textSecond.s16W500;
    }
    if (distance == 2) {
      return colors.textThird.s16W400;
    }
    return colors.textThird.s12W400;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return CupertinoPicker.builder(
      scrollController: _controller,
      itemExtent: 42,
      childCount: widget.count,
      onSelectedItemChanged: widget.onChanged,
      selectionOverlay: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: colors.borderSubtle),
              bottom: BorderSide(color: colors.borderSubtle),
            ),
          ),
        ),
      ),
      itemBuilder: (context, index) => Center(
        child: Text(
          widget.label(index),
          style: _style((index - widget.selectedIndex).abs()),
        ),
      ),
    );
  }
}
