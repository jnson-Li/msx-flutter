import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_calendar_dates.dart';

/// 日历展示形态。
enum MSXCalendarView {
  /// 月历。
  month,

  /// 周历，默认形态。只保留选中日所在的一周；选中日不在当前月时保留该月第一周。
  week,
}

/// 按当前设备时区展示的日历。
///
/// 默认周历，底部箭头展开成月历后再点一次收成周历。默认选中设备当地今日。
/// 相邻月、相邻周的日期保持置灰，点击后跳到该月或该周并选中。点击标题可切换年月。
class MSXCalendar extends StatefulWidget {
  const MSXCalendar({
    super.key,
    this.selectedDate,
    this.onSelectedDateChanged,
    this.view,
    this.onViewChanged,
    this.displayedMonth,
    this.onDisplayedMonthChanged,
    this.now,
  });

  static const titleKey = Key('msx_calendar_title');
  static const toggleKey = Key('msx_calendar_toggle');
  static const monthPickerKey = Key('msx_calendar_month_picker');

  static const _arrowDownAsset = 'assets/images/icon/arrow_down_s_line.svg';
  static const _arrowUpAsset = 'assets/images/icon/arrow_up_s_line.svg';

  /// 某一天的查找键，测试和外部定位共用。
  static Key dayKey(DateTime day) =>
      ValueKey<String>('msx_calendar_day_${day.year}_${day.month}_${day.day}');

  /// 年月面板里某个月的查找键。
  static Key monthKey(int year, int month) =>
      ValueKey<String>('msx_calendar_month_${year}_$month');

  /// 选中的日历日。只使用年月日；为空时内部选中设备当地今日。
  final DateTime? selectedDate;

  /// 点选本月日期后的回调。
  final ValueChanged<DateTime>? onSelectedDateChanged;

  /// 月历或周历。为空时内部管理，默认周历。
  final MSXCalendarView? view;

  final ValueChanged<MSXCalendarView>? onViewChanged;

  /// 当前展示的月份。为空时内部管理，初始为选中日所在月。
  final DateTime? displayedMonth;

  final ValueChanged<DateTime>? onDisplayedMonthChanged;

  /// 注入当前时刻，用来确定设备当地今日。为空时使用 [DateTime.now]。
  final DateTime Function()? now;

  @override
  State<MSXCalendar> createState() => _MSXCalendarState();
}

class _MSXCalendarState extends State<MSXCalendar> {
  late DateTime _internalSelected;
  late DateTime _internalDisplayedMonth;
  MSXCalendarView _internalView = MSXCalendarView.week;

  DateTime get _selectedDate =>
      MSXCalendarDates.dateOnly(widget.selectedDate ?? _internalSelected);

  DateTime get _displayedMonth {
    final month = widget.displayedMonth ?? _internalDisplayedMonth;
    return DateTime(month.year, month.month);
  }

  MSXCalendarView get _view => widget.view ?? _internalView;

  @override
  void initState() {
    super.initState();
    final today = MSXCalendarDates.localDate(
      (widget.now ?? DateTime.now)(),
    );
    _internalSelected = MSXCalendarDates.dateOnly(widget.selectedDate ?? today);
    final month = widget.displayedMonth ?? _internalSelected;
    _internalDisplayedMonth = DateTime(month.year, month.month);
    _internalView = widget.view ?? MSXCalendarView.week;
  }

  @override
  void didUpdateWidget(MSXCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextSelected = widget.selectedDate;
    final previousSelected = oldWidget.selectedDate;
    // 外部改了选中日且没有单独指定月份时，把月历跟到选中日，避免高亮落在屏幕外。
    if (widget.displayedMonth == null &&
        nextSelected != null &&
        (previousSelected == null ||
            !MSXCalendarDates.sameMonth(nextSelected, previousSelected))) {
      _internalDisplayedMonth = DateTime(nextSelected.year, nextSelected.month);
    }
  }

  /// 月历展示整月；周历优先展示选中日那一周。
  List<List<DateTime>> _visibleWeeks() {
    if (_view == MSXCalendarView.week) {
      final anchor = MSXCalendarDates.sameMonth(_selectedDate, _displayedMonth)
          ? _selectedDate
          : DateTime(_displayedMonth.year, _displayedMonth.month, 1);
      return [MSXCalendarDates.weekOf(anchor)];
    }
    return MSXCalendarDates.monthWeeks(_displayedMonth);
  }

  /// 选中日期。点到当前月或当前周以外的置灰日期时，同时跳到它所在的月和周。
  void _select(DateTime day) {
    final next = MSXCalendarDates.dateOnly(day);
    final nextMonth = DateTime(next.year, next.month);
    final monthChanged = !MSXCalendarDates.sameMonth(next, _displayedMonth);
    if (widget.selectedDate == null ||
        (monthChanged && widget.displayedMonth == null)) {
      setState(() {
        if (widget.selectedDate == null) {
          _internalSelected = next;
        }
        if (monthChanged && widget.displayedMonth == null) {
          _internalDisplayedMonth = nextMonth;
        }
      });
    }
    widget.onSelectedDateChanged?.call(next);
    if (monthChanged) {
      widget.onDisplayedMonthChanged?.call(nextMonth);
    }
  }

  void _setDisplayedMonth(DateTime month) {
    final next = DateTime(month.year, month.month);
    if (MSXCalendarDates.sameMonth(next, _displayedMonth)) {
      return;
    }
    if (widget.displayedMonth == null) {
      setState(() => _internalDisplayedMonth = next);
    }
    widget.onDisplayedMonthChanged?.call(next);
  }

  void _toggleView() {
    final next = _view == MSXCalendarView.month
        ? MSXCalendarView.week
        : MSXCalendarView.month;
    if (widget.view == null) {
      setState(() => _internalView = next);
    }
    widget.onViewChanged?.call(next);
  }

  Future<void> _openMonthPicker() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      barrierColor: context.cvColors().bgMask,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MSXUIConstants.radius8),
        ),
      ),
      builder: (context) {
        return _MSXCalendarMonthPicker(initialMonth: _displayedMonth);
      },
    );
    if (!mounted || picked == null) {
      return;
    }
    _setDisplayedMonth(picked);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final colors = context.cvColors();
    final title = MSXCalendarDates.titleParts(_displayedMonth, locale);
    final weekdays = MSXCalendarDates.weekdayLabels(locale);
    final headerStyle = colors.textFirst.s16W500.copyWith(height: 1.3);
    final weekdayStyle = colors.textThird.s12W400.copyWith(height: 1.3);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing4,
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTitle(title, headerStyle),
          _buildWeekdays(weekdays, weekdayStyle),
          // 月历和周历切换时只改变日期区高度，标题和星期保持不动。
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _buildWeeks(),
          ),
          _buildToggle(),
        ],
      ),
    );
  }

  /// 年月标题。中日韩分成两段，箭头跟在最后。
  Widget _buildTitle(List<String> title, TextStyle headerStyle) {
    return GestureDetector(
      key: MSXCalendar.titleKey,
      behavior: HitTestBehavior.opaque,
      onTap: _openMonthPicker,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing6),
        child: Row(
          children: [
            for (var index = 0; index < title.length; index++) ...[
              if (index > 0) const SizedBox(width: MSXUIConstants.spacing4),
              Text(title[index], style: headerStyle),
            ],
            const SizedBox(width: MSXUIConstants.spacing4),
            const ExcludeSemantics(
              child: _MSXCalendarCaret(asset: MSXCalendar._arrowDownAsset),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekdays(List<String> weekdays, TextStyle weekdayStyle) {
    return Row(
      children: [
        for (final label in weekdays)
          Expanded(
            child: SizedBox(
              height: MSXUIConstants.spacing32,
              child: Center(child: Text(label, style: weekdayStyle)),
            ),
          ),
      ],
    );
  }

  Widget _buildWeeks() {
    final weeks = _visibleWeeks();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < weeks.length; index++) ...[
          if (index > 0) const SizedBox(height: MSXUIConstants.spacing4),
          Row(
            children: [for (final day in weeks[index]) _buildDay(day)],
          ),
        ],
      ],
    );
  }

  /// 当前月、当前周用正常样式。相邻月或相邻周保持置灰，但仍可点击跳转。
  Widget _buildDay(DateTime day) {
    final colors = context.cvColors();
    final inMonth = MSXCalendarDates.sameMonth(day, _displayedMonth);
    final selected = inMonth && MSXCalendarDates.sameDay(day, _selectedDate);
    final background = selected
        ? colors.btnPrimary
        : inMonth
            ? null
            : colors.containerDisable;
    final textColor = selected
        ? colors.textInverseMain
        : inMonth
            ? colors.textFirst
            : colors.textDisable;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        enabled: true,
        child: GestureDetector(
          key: MSXCalendar.dayKey(day),
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: () => _select(day),
          child: Container(
            height: MSXUIConstants.spacing40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              borderRadius: selected
                  ? BorderRadius.circular(MSXUIConstants.radius6)
                  : null,
            ),
            child: Text(
              '${day.day}',
              textAlign: TextAlign.center,
              style: textColor.s14W400.copyWith(height: 1.3),
            ),
          ),
        ),
      ),
    );
  }

  /// 月历显示上箭头，点按收成周历；周历显示下箭头，点按展开。
  Widget _buildToggle() {
    final material = MaterialLocalizations.of(context);
    final isMonth = _view == MSXCalendarView.month;
    return Semantics(
      key: MSXCalendar.toggleKey,
      button: true,
      label: isMonth
          ? material.expandedIconTapHint
          : material.collapsedIconTapHint,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleView,
        child: Padding(
          // 上下留白并进热区，图标仍是 16，和设计稿的间距一致。
          padding: const EdgeInsets.only(
            top: MSXUIConstants.spacing8,
            bottom: MSXUIConstants.spacing8,
          ),
          child: SizedBox(
            height: MSXUIConstants.spacing16,
            width: double.infinity,
            child: Center(
              child: ExcludeSemantics(
                child: _MSXCalendarCaret(
                  asset: isMonth
                      ? MSXCalendar._arrowUpAsset
                      : MSXCalendar._arrowDownAsset,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MSXCalendarCaret extends StatelessWidget {
  const _MSXCalendarCaret({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MSXUIConstants.spacing16,
      height: MSXUIConstants.spacing16,
      child: SvgPicture.asset(
        asset,
        colorFilter: ColorFilter.mode(
          context.cvColors().textFirst,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}

/// 标题下拉：切换年份，点选月份后关闭。
class _MSXCalendarMonthPicker extends StatefulWidget {
  const _MSXCalendarMonthPicker({required this.initialMonth});

  final DateTime initialMonth;

  @override
  State<_MSXCalendarMonthPicker> createState() =>
      _MSXCalendarMonthPickerState();
}

class _MSXCalendarMonthPickerState extends State<_MSXCalendarMonthPicker> {
  static const _minYear = 1970;
  static const _maxYear = 2100;

  late int _year;

  @override
  void initState() {
    super.initState();
    final year = widget.initialMonth.year;
    if (year < _minYear) {
      _year = _minYear;
    } else if (year > _maxYear) {
      _year = _maxYear;
    } else {
      _year = year;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final colors = context.cvColors();
    final labels = MSXCalendarDates.monthLabels(_year, locale);
    final yearStyle = colors.textFirst.s16W500.copyWith(height: 1.3);

    return SafeArea(
      top: false,
      child: Padding(
        key: MSXCalendar.monthPickerKey,
        padding: const EdgeInsets.fromLTRB(
          MSXUIConstants.spacing16,
          MSXUIConstants.spacing12,
          MSXUIConstants.spacing16,
          MSXUIConstants.spacing16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildYearBar(locale, yearStyle),
            const SizedBox(height: MSXUIConstants.spacing8),
            for (var row = 0; row < 4; row++) ...[
              if (row > 0) const SizedBox(height: MSXUIConstants.spacing4),
              Row(
                children: [
                  for (var column = 0; column < 3; column++)
                    Expanded(
                      child: _buildMonth(
                        row * 3 + column + 1,
                        labels[row * 3 + column],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 左右箭头只改年份，当前展示月的年份会保持选中样式。
  Widget _buildYearBar(String locale, TextStyle yearStyle) {
    return Row(
      children: [
        _yearStepButton(
          asset: ImagesIconAsset.assetSvgChevronLeft,
          year: _year - 1,
          enabled: _year > _minYear,
          locale: locale,
        ),
        Expanded(
          child: Text(
            MSXCalendarDates.yearLabel(DateTime(_year), locale),
            textAlign: TextAlign.center,
            style: yearStyle,
          ),
        ),
        _yearStepButton(
          asset: ImagesIconAsset.assetSvgChevronRight,
          year: _year + 1,
          enabled: _year < _maxYear,
          locale: locale,
        ),
      ],
    );
  }

  Widget _yearStepButton({
    required String asset,
    required int year,
    required bool enabled,
    required String locale,
  }) {
    final color =
        enabled ? context.cvColors().textFirst : context.cvColors().textDisable;
    return Semantics(
      button: true,
      enabled: enabled,
      label: MSXCalendarDates.yearLabel(DateTime(year), locale),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => setState(() => _year = year) : null,
        child: SizedBox(
          width: MSXUIConstants.spacing32,
          height: MSXUIConstants.spacing32,
          child: Center(
            child: SvgPicture.asset(
              asset,
              width: MSXUIConstants.spacing16,
              height: MSXUIConstants.spacing16,
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMonth(int month, String label) {
    final colors = context.cvColors();
    final selected =
        _year == widget.initialMonth.year && month == widget.initialMonth.month;
    return GestureDetector(
      key: MSXCalendar.monthKey(_year, month),
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(DateTime(_year, month)),
      child: Container(
        height: MSXUIConstants.spacing40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? colors.btnPrimary : null,
          borderRadius:
              selected ? BorderRadius.circular(MSXUIConstants.radius6) : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: (selected ? colors.textInverseMain : colors.textFirst)
              .s14W400
              .copyWith(height: 1.3),
        ),
      ),
    );
  }
}
