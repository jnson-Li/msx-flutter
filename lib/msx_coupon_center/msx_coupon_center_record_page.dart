import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_filter_bar.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_filter_sheet.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_record_list_widgets.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_center_request_gate.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// Creates an inclusive, day-aligned recent date range ending today.
DateTimeRange couponRecordRecentDateRange(DateTime now, int days) {
  final today = DateTime(now.year, now.month, now.day);
  return DateTimeRange(
    start: today.subtract(Duration(days: days - 1)),
    end: today,
  );
}

/// Keeps a manually selected coupon record range within its 90-day query limit.
DateTime couponRecordClampDateToRange({
  required DateTime candidate,
  required bool editingStart,
  required DateTime startDate,
  required DateTime endDate,
  required DateTime today,
}) {
  const maxRangeDays = 90;
  final minimumDate = DateTime(2020);
  final latestDate = DateTime(today.year, today.month, today.day);
  var selectedDate = DateTime(candidate.year, candidate.month, candidate.day);
  if (selectedDate.isBefore(minimumDate)) selectedDate = minimumDate;
  if (selectedDate.isAfter(latestDate)) selectedDate = latestDate;

  if (editingStart) {
    final earliestAllowed = endDate.subtract(
      const Duration(days: maxRangeDays - 1),
    );
    if (selectedDate.isBefore(earliestAllowed)) {
      selectedDate = earliestAllowed;
    }
    if (selectedDate.isAfter(endDate)) selectedDate = endDate;
  } else {
    final latestAllowed = startDate.add(
      const Duration(days: maxRangeDays - 1),
    );
    if (selectedDate.isAfter(latestAllowed)) selectedDate = latestAllowed;
    if (selectedDate.isBefore(startDate)) selectedDate = startDate;
  }
  return selectedDate;
}

// ──────────────────────────────────────────────
// 卡券领取记录页（对应 RN 的 CardCenterRecord）
// ──────────────────────────────────────────────

/// 卡券领取记录页：
/// - AppBar（右侧含日期范围筛选按钮）
/// - 类型筛选下拉栏
/// - 日期范围展示行
/// - 记录列表（分页、骨架屏、空态）
class MSXCouponCenterRecordPage extends StatefulWidget {
  const MSXCouponCenterRecordPage({super.key, this.repository});

  final MSXCouponCenterRepository? repository;

  @override
  State<MSXCouponCenterRecordPage> createState() =>
      _MSXCouponCenterRecordPageState();
}

class _MSXCouponCenterRecordPageState extends State<MSXCouponCenterRecordPage> {
  // ── 筛选状态 ──────────────────────────────────
  String _selectedTypeKey = 'all';
  String? _activeSheet;

  // ── 日期范围（默认最近7天） ─────────────────────
  late DateTime _startDate;
  late DateTime _endDate;

  // ── 列表状态 ──────────────────────────────────
  bool _initialLoading = true;
  List<MSXCouponModel> _records = [];
  int _pageIndex = 0;
  bool _hasMore = true;
  late final _repository = widget.repository ?? MSXCouponCenterRepository();
  final MSXCouponCenterRequestGate _requestGate = MSXCouponCenterRequestGate();

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  @override
  void initState() {
    super.initState();
    // 默认日期范围：今天往前 6 天（共 7 天）
    final now = DateTime.now();
    _endDate = DateTime(now.year, now.month, now.day);
    _startDate = _endDate.subtract(const Duration(days: 6));
    _loadData(refresh: true);
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  // ── 类型选项 ──────────────────────────────────

  List<MSXCouponFilterOption> _typeOptions(BuildContext context) => [
        MSXCouponFilterOption(
            key: 'all', label: context.l10n().coupon_center_type_all),
        MSXCouponFilterOption(
            key: 'spot_fee', label: context.l10n().coupon_center_type_spot_fee),
        MSXCouponFilterOption(
            key: 'contract_fee',
            label: context.l10n().coupon_center_type_contract_fee),
        MSXCouponFilterOption(
            key: 'contract_trial',
            label: context.l10n().coupon_center_type_contract_trial),
      ];

  static const _typeKeyToValue = {
    'all': 0,
    'spot_fee': 1,
    'contract_fee': 2,
    'contract_trial': 3,
  };

  // ── 数据加载 ──────────────────────────────────

  Future<void> _loadData({required bool refresh}) async {
    final pageIndex = refresh ? 0 : _pageIndex + 1;
    final requestSerial = _requestGate.beginRequest(isRefresh: refresh);
    if (requestSerial == null) return;
    final couponType = _typeKeyToValue[_selectedTypeKey] ?? 0;

    // 起始时间取当天 0 时，结束时间取当天末尾
    final startAt = DateTime(_startDate.year, _startDate.month, _startDate.day)
        .millisecondsSinceEpoch;
    final endAt =
        DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59, 999)
            .millisecondsSinceEpoch;

    try {
      final result = await _repository.getCouponRecords(
        couponType: couponType,
        startAt: startAt,
        endAt: endAt,
        pageIndex: pageIndex,
        pageSize: 10,
      );

      if (!mounted || !_requestGate.isCurrent(requestSerial)) return;

      final newItems = result?.list ?? [];
      final hasMore = result?.hasMore ?? false;

      setState(() {
        if (refresh) {
          _records = newItems;
        } else {
          _records = _appendUniqueRecords(_records, newItems);
        }
        _pageIndex = pageIndex;
        _hasMore = hasMore;
        _initialLoading = false;
      });

      if (refresh) {
        _refreshController.refreshCompleted(resetFooterState: hasMore);
      } else {
        if (hasMore) {
          _refreshController.loadComplete();
        } else {
          _refreshController.loadNoData();
        }
      }
    } catch (error) {
      debugPrint(
          '[CouponCenterRecord] list request failed: ${error.runtimeType}');
      if (!mounted || !_requestGate.isCurrent(requestSerial)) return;
      setState(() => _initialLoading = false);
      if (refresh) {
        _refreshController.refreshFailed();
      } else {
        _refreshController.loadFailed();
      }
    } finally {
      _requestGate.completeRequest(requestSerial);
    }
  }

  void _onRefresh() => _loadData(refresh: true);
  void _onLoading() => _loadData(refresh: false);

  List<MSXCouponModel> _appendUniqueRecords(
    List<MSXCouponModel> current,
    List<MSXCouponModel> next,
  ) {
    final keys = <String>{
      for (final item in current) _recordKey(item),
    };
    final result = List<MSXCouponModel>.from(current);
    for (final item in next) {
      if (keys.add(_recordKey(item))) result.add(item);
    }
    return result;
  }

  String _recordKey(MSXCouponModel item) {
    if (item.recordId != null && item.recordId!.isNotEmpty) {
      return 'record:${item.recordId}';
    }
    if (item.id != null && item.id!.isNotEmpty) return 'id:${item.id}';
    return '${item.acquiredAt ?? ''}|${item.rewardId ?? ''}|${item.sourceName ?? ''}';
  }

  // ── 日期范围选择 ──────────────────────────────

  Future<void> _openDatePicker() async {
    final DateTimeRange? picked = await showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CouponRecordDateFilterSheet(),
    );
    if (picked != null && mounted) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
        _initialLoading = true;
      });
      _loadData(refresh: true);
    }
  }

  // ── 筛选 Sheet ────────────────────────────────

  void _openTypeSheet() {
    setState(() => _activeSheet = 'type');
    showMSXCouponFilterSheet(
      context: context,
      title: context.l10n().coupon_center_filter_type_title,
      options: _typeOptions(context),
      selectedKey: _selectedTypeKey,
      onSelect: (key) {
        setState(() {
          _selectedTypeKey = key;
          _activeSheet = null;
          _initialLoading = true;
        });
        _loadData(refresh: true);
      },
    ).then((_) {
      if (mounted && _activeSheet == 'type') {
        setState(() => _activeSheet = null);
      }
    });
  }

  // ── 日期格式化 ────────────────────────────────

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // ── UI ───────────────────────────────────────

  String _resolveTypeLabel() {
    final options = _typeOptions(context);
    return options
        .firstWhere(
          (option) => option.key == _selectedTypeKey,
          orElse: () => options.first,
        )
        .label;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().coupon_center_record_title,
        actions: [
          // 日期范围选择按钮
          InkWell(
            key: const ValueKey('coupon-record-date-filter'),
            onTap: _openDatePicker,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxCouponCenterFilter,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 类型筛选栏 + 日期范围展示
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 类型下拉按钮（record 模式：无外层水平 padding）
                MSXCouponFilterBar(
                  variant: 'record',
                  typeLabel: _resolveTypeLabel(),
                  activeSheet: _activeSheet,
                  onPressType: _openTypeSheet,
                ),
                const SizedBox(height: 8),
                // 日期范围行
                Row(
                  children: [
                    Text(
                      _formatDate(_startDate),
                      style: context.h4().copyWith(
                            color: context.cvColors().textSecond,
                          ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        context.l10n().coupon_center_record_date_to,
                        style: context.h4().copyWith(
                              color: context.cvColors().textSecond,
                            ),
                      ),
                    ),
                    Text(
                      _formatDate(_endDate),
                      style: context.h4().copyWith(
                            color: context.cvColors().textSecond,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 表头 + 列表
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: MSXCouponRecordListHeader(),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: _buildList(context),
          ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    // 骨架屏
    if (_initialLoading) {
      return ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(height: 20),
        itemBuilder: (_, __) => const MSXCouponRecordListItemSkeleton(),
      );
    }

    // 空态
    if (_records.isEmpty) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().coupon_center_record_no_data,
      );
    }

    // 正常列表
    return SmartRefresher(
      controller: _refreshController,
      enablePullDown: true,
      enablePullUp: _hasMore,
      onRefresh: _onRefresh,
      onLoading: _hasMore ? _onLoading : null,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _records.length,
        separatorBuilder: (_, __) => const SizedBox(height: 20),
        itemBuilder: (_, index) =>
            MSXCouponRecordListItem(item: _records[index]),
      ),
    );
  }
}

/// 单列数字滚轮，日期字段变化时将滚动位置同步到最新选中值。
class _CouponDateWheelColumn extends StatefulWidget {
  final int itemCount;
  final int selectedIndex;
  final String Function(int index) labelBuilder;
  final ValueChanged<int> onSelectedItemChanged;
  final Color selectedOverlayColor;
  final Color selectedTextColor;
  final Color otherTextColor;

  const _CouponDateWheelColumn({
    super.key,
    required this.itemCount,
    required this.selectedIndex,
    required this.labelBuilder,
    required this.onSelectedItemChanged,
    required this.selectedOverlayColor,
    required this.selectedTextColor,
    required this.otherTextColor,
  });

  @override
  State<_CouponDateWheelColumn> createState() => _CouponDateWheelColumnState();
}

class _CouponDateWheelColumnState extends State<_CouponDateWheelColumn> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: widget.selectedIndex);

  @override
  void didUpdateWidget(_CouponDateWheelColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.hasClients &&
        _controller.selectedItem != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _controller.hasClients &&
            _controller.selectedItem != widget.selectedIndex) {
          _controller.jumpToItem(widget.selectedIndex);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPicker.builder(
      scrollController: _controller,
      itemExtent: 48,
      diameterRatio: 1.6,
      useMagnifier: true,
      magnification: 1.1,
      squeeze: 1.1,
      selectionOverlay: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: widget.selectedOverlayColor),
              bottom: BorderSide(color: widget.selectedOverlayColor),
            ),
          ),
        ),
      ),
      childCount: widget.itemCount,
      onSelectedItemChanged: widget.onSelectedItemChanged,
      itemBuilder: (context, index) {
        final distance = (index - widget.selectedIndex).abs();
        return Center(
          child: Text(
            widget.labelBuilder(index),
            style: TextStyle(
              fontSize: distance == 0 ? 22 : (distance == 1 ? 16 : 14),
              color: distance == 0
                  ? widget.selectedTextColor
                  : widget.otherTextColor,
            ),
          ),
        );
      },
    );
  }
}

/// 记录日期弹层：快捷范围、日期切换、滚轮选择和底部确认操作。
class _CouponRecordDateFilterSheet extends StatefulWidget {
  const _CouponRecordDateFilterSheet();

  @override
  State<_CouponRecordDateFilterSheet> createState() =>
      _CouponRecordDateFilterSheetState();
}

class _CouponRecordDateFilterSheetState
    extends State<_CouponRecordDateFilterSheet> {
  late DateTime _startDate;
  late DateTime _endDate;
  late DateTime _today;
  bool _editingStart = false;
  int _pickerKey = 0;
  int _yearCenterIndex = 5000;
  int _monthCenterIndex = 5000;
  int _dayCenterIndex = 5000;
  int? _selectedDays;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    final defaultRange = couponRecordRecentDateRange(_today, 7);
    _startDate = defaultRange.start;
    _endDate = defaultRange.end;
    _selectedDays = 7;
  }

  DateTime get _wheelDate => _editingStart ? _startDate : _endDate;

  void _selectPreset(int days) {
    final range = couponRecordRecentDateRange(_today, days);
    setState(() {
      _selectedDays = days;
      _endDate = range.end;
      _startDate = range.start;
      _editingStart = false;
      _resetWheelPositions();
    });
  }

  // 将当前列滚动偏移换算为日期，并限制在可查询区间和另一端日期之内。
  void _onWheelChanged(String column, int index) {
    final current = _wheelDate;
    late DateTime selectedDate;
    switch (column) {
      case 'year':
        final year = current.year + index - _yearCenterIndex;
        final lastDay = DateTime(year, current.month + 1, 0).day;
        selectedDate = DateTime(
          year,
          current.month,
          current.day.clamp(1, lastDay).toInt(),
        );
        break;
      case 'month':
        final monthOffset = index - _monthCenterIndex;
        final monthDate =
            DateTime(current.year, current.month + monthOffset, 1);
        final lastDay = DateTime(monthDate.year, monthDate.month + 1, 0).day;
        selectedDate = DateTime(
          monthDate.year,
          monthDate.month,
          current.day.clamp(1, lastDay).toInt(),
        );
        break;
      default:
        selectedDate = DateTime(
          current.year,
          current.month,
          current.day + index - _dayCenterIndex,
        );
    }
    selectedDate = couponRecordClampDateToRange(
      candidate: selectedDate,
      editingStart: _editingStart,
      startDate: _startDate,
      endDate: _endDate,
      today: _today,
    );
    setState(() {
      _selectedDays = null;
      if (_editingStart) {
        _startDate = selectedDate;
      } else {
        _endDate = selectedDate;
      }
      switch (column) {
        case 'year':
          _yearCenterIndex = index;
          break;
        case 'month':
          _monthCenterIndex = index;
          break;
        default:
          _dayCenterIndex = index;
      }
    });
  }

  void _resetWheelPositions() {
    _yearCenterIndex = 5000;
    _monthCenterIndex = 5000;
    _dayCenterIndex = 5000;
    _pickerKey++;
  }

  void _reset() => _selectPreset(7);

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final textColor = colors.textFirst;
    final mutedColor = colors.textSecond;
    final editingStart = _editingStart;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: colors.bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n().date_filter,
                  style: textColor.s18W500,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Icon(Icons.close, size: 22, color: textColor),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              _presetButton(context.l10n().last_7_days, 7),
              const SizedBox(width: 8),
              _presetButton(context.l10n().last_30_days, 30),
              const SizedBox(width: 8),
              _presetButton(context.l10n().last_three_month, 90),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _dateField(_startDate, editingStart, true)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(context.l10n().coupon_center_record_date_to,
                    style: mutedColor.s14W400),
              ),
              Expanded(child: _dateField(_endDate, !editingStart, false)),
            ],
          ),
          // 三列数字滚轮共用日期状态，省略系统日期选择器附带的单位文本。
          SizedBox(
            // 七个完整行与 CupertinoDatePicker 一致，避免上下日期落入渐隐裁切区。
            height: 336,
            child: Row(
              children: [
                Expanded(
                  child: _CouponDateWheelColumn(
                    key: ValueKey('year-$_pickerKey'),
                    itemCount: 10001,
                    selectedIndex: _yearCenterIndex,
                    labelBuilder: (index) =>
                        '${_wheelDate.year + index - _yearCenterIndex}',
                    onSelectedItemChanged: (index) =>
                        _onWheelChanged('year', index),
                    selectedOverlayColor: colors.borderSubtle,
                    selectedTextColor: textColor,
                    otherTextColor: mutedColor,
                  ),
                ),
                Expanded(
                  child: _CouponDateWheelColumn(
                    key: ValueKey('month-$_pickerKey'),
                    itemCount: 10001,
                    selectedIndex: _monthCenterIndex,
                    labelBuilder: (index) {
                      final offset = index - _monthCenterIndex;
                      final month = DateTime(
                        _wheelDate.year,
                        _wheelDate.month + offset,
                        1,
                      ).month;
                      return month.toString().padLeft(2, '0');
                    },
                    onSelectedItemChanged: (index) =>
                        _onWheelChanged('month', index),
                    selectedOverlayColor: colors.borderSubtle,
                    selectedTextColor: textColor,
                    otherTextColor: mutedColor,
                  ),
                ),
                Expanded(
                  child: _CouponDateWheelColumn(
                    key: ValueKey('day-$_pickerKey'),
                    itemCount: 10001,
                    selectedIndex: _dayCenterIndex,
                    labelBuilder: (index) => _wheelDate
                        .add(Duration(days: index - _dayCenterIndex))
                        .day
                        .toString()
                        .padLeft(2, '0'),
                    onSelectedItemChanged: (index) =>
                        _onWheelChanged('day', index),
                    selectedOverlayColor: colors.borderSubtle,
                    selectedTextColor: textColor,
                    otherTextColor: mutedColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  label: context.l10n().reset,
                  background: colors.bgSecond,
                  foreground: textColor,
                  onTap: _reset,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _actionButton(
                  label: context.l10n().confirm,
                  background: textColor,
                  foreground: colors.bgFirst,
                  onTap: () => Navigator.of(context).pop(
                    DateTimeRange(start: _startDate, end: _endDate),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _presetButton(String label, int days) {
    final isSelected = _selectedDays == days;
    final color = context.cvColors();
    return Expanded(
      child: GestureDetector(
        onTap: () => _selectPreset(days),
        child: Container(
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.bgFirst,
            border: Border.all(
              color: isSelected ? color.textFirst : color.borderSubtle,
              width: isSelected ? 1.2 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label, style: color.textFirst.s14W400),
        ),
      ),
    );
  }

  Widget _dateField(DateTime date, bool selected, bool isStart) {
    final colors = context.cvColors();
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return GestureDetector(
      onTap: () => setState(() {
        _editingStart = isStart;
        _resetWheelPositions();
      }),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? colors.bgFirst : colors.bgSecond,
          border: Border.all(
            color: selected ? colors.textFirst : Colors.transparent,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('$y-$m-$d', style: colors.textFirst.s14W400),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: foreground.s14W400),
      ),
    );
  }
}
