import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_export_task.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_controllers.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:url_launcher/url_launcher.dart';

/// 打开导出文件下载链接，返回是否成功打开；单测替换为记录器。
typedef MSXConsoleUrlOpener = Future<bool> Function(Uri uri);

/// 弹出我的表现数据导出浮层，与 Web 导出弹窗一致：选择时间范围生成文件，在生成列表中下载。
Future<void> showMSXPerformanceExportSheet(
  BuildContext context, {
  required String title,
  required MSXConsoleExportTasks tasks,
  DateTime Function()? now,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => MSXPerformanceExportPanel(
      title: title,
      tasks: tasks,
      now: now,
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

/// 我的表现列表上方的「导出」按钮，点击打开对应类型的导出浮层，标题与 Web 一致为数据类型名称。
class MSXPerformanceExportButton extends StatelessWidget {
  const MSXPerformanceExportButton({super.key, required this.tasks});

  final MSXConsoleExportTasks tasks;

  static const buttonKey = Key('partner_console_performance_export');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return KeyedSubtree(
      key: buttonKey,
      child: MSXGeneralButton(
        label: l10n.partner_console_export,
        style: MSXGeneralButtonStyle.secondary,
        size: MSXGeneralButtonSize.s40,
        onTap: () => showMSXPerformanceExportSheet(
          context,
          title: tasks.biz.label(l10n),
          tasks: tasks,
        ),
      ),
    );
  }
}

/// 导出浮层内容：时间范围、立即生成、生成列表和导出规则说明。
///
/// 打开期间每 [pollInterval] 刷新一次生成列表，浮层关闭时停止。
class MSXPerformanceExportPanel extends StatefulWidget {
  const MSXPerformanceExportPanel({
    super.key,
    required this.title,
    required this.tasks,
    required this.onClose,
    this.now,
  });

  final String title;
  final MSXConsoleExportTasks tasks;
  final VoidCallback onClose;
  final DateTime Function()? now;

  static const pollInterval = Duration(seconds: 5);

  /// 自定义范围最早可选到今天往前 90 天，与 Web 一致
  static const maxRangeDays = 90;

  static MSXConsoleUrlOpener openUrl = _openExternal;

  static const generateKey = Key('partner_console_export_generate');
  static const customRangeKey = Key('partner_console_export_custom_range');
  static const emptyKey = Key('partner_console_export_tasks_empty');

  static Key downloadKey(String id) =>
      Key('partner_console_export_download_$id');

  static Future<bool> _openExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      logger.e('partner console export download failed: '
          'errorType=${error.runtimeType}');
      return false;
    }
  }

  @override
  State<MSXPerformanceExportPanel> createState() =>
      _MSXPerformanceExportPanelState();
}

class _MSXPerformanceExportPanelState extends State<MSXPerformanceExportPanel> {
  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  /// 时间范围选项：0 近 7 天、1 近 30 天、2 自定义
  int _preset = 0;
  MSXConsoleDateRange? _custom;

  List<MSXConsoleExportTask> _tasks = const [];
  bool _loading = true;
  bool _fetching = false;
  bool _creating = false;
  Timer? _timer;

  DateTime get _now => (widget.now ?? DateTime.now)();

  MSXConsoleDateRange? get _range {
    switch (_preset) {
      case 0:
        return MSXConsoleDateRange.preset(MSXConsoleDatePreset.last7Days,
            now: _now);
      case 1:
        return MSXConsoleDateRange.preset(MSXConsoleDatePreset.last30Days,
            now: _now);
      default:
        return _custom;
    }
  }

  @override
  void initState() {
    super.initState();
    _fetch();
    _timer = Timer.periodic(MSXPerformanceExportPanel.pollInterval, (_) {
      _fetch(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// 刷新生成列表；轮询时静默刷新，上一次请求未返回时跳过，失败保留已有列表
  Future<void> _fetch({bool silent = false}) async {
    if (_fetching) {
      return;
    }
    _fetching = true;
    if (!silent && !_loading) {
      setState(() => _loading = true);
    }
    try {
      final tasks = await widget.tasks.fetch();
      if (mounted) {
        setState(() => _tasks = tasks);
      }
    } catch (error) {
      logger.e('partner console export tasks failed: '
          'biz=${widget.tasks.biz.apiName}, errorType=${error.runtimeType}');
    } finally {
      _fetching = false;
      if (mounted && _loading) {
        setState(() => _loading = false);
      }
    }
  }

  void _onPresetChanged(int index) {
    if (index == 2) {
      _pickCustom();
      return;
    }
    setState(() => _preset = index);
  }

  /// 自定义范围只能选今天往前 90 天以内，超出时提示并保留原来的选择
  Future<void> _pickCustom() async {
    final today = MSXConsoleDateRange.dateOnly(_now);
    final picked = await showMSXConsoleDateRangeSheet(
      context,
      initial: _custom ??
          MSXConsoleDateRange.preset(MSXConsoleDatePreset.custom, now: today),
      now: widget.now,
    );
    if (picked == null || !mounted) {
      return;
    }
    final earliest = DateTime(today.year, today.month,
        today.day - MSXPerformanceExportPanel.maxRangeDays);
    if (picked.start!.isBefore(earliest) || picked.end!.isAfter(today)) {
      XCMToast.error(context.l10n().partner_console_export_range_limit);
      return;
    }
    setState(() {
      _custom = picked;
      _preset = 2;
    });
  }

  /// 创建导出任务后刷新列表；当日次数用尽时提示，接口失败提示导出失败
  Future<void> _generate() async {
    final range = _range;
    if (range == null || _creating) {
      return;
    }
    final l10n = context.l10n();
    setState(() => _creating = true);
    try {
      final result = await widget.tasks.create(range);
      if (!mounted) {
        return;
      }
      if (result == MSXConsoleExportCreateResult.limitReached) {
        XCMToast.message(l10n.partner_console_export_limit_reached);
      }
      await _fetch();
    } catch (error) {
      logger.e('partner console export create failed: '
          'biz=${widget.tasks.biz.apiName}, errorType=${error.runtimeType}');
      if (mounted) {
        XCMToast.error(l10n.partner_console_export_failed);
      }
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  Future<void> _download(MSXConsoleExportTask task) async {
    final failedText = context.l10n().partner_console_export_failed;
    final opened =
        await MSXPerformanceExportPanel.openUrl(Uri.parse(task.downloadUrl));
    if (!opened && mounted) {
      XCMToast.error(failedText);
    }
  }

  String _rangeText(DateTime? start, DateTime? end) {
    if (start == null || end == null) {
      return '--';
    }
    return '${_dateFormat.format(start)} ~ ${_dateFormat.format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final custom = _custom;
    return MSXModal(
      title: widget.title,
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      bodyPadding: EdgeInsets.zero,
      onClose: widget.onClose,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 时间范围：近 7 天 / 近 30 天 / 自定义，自定义时下方展示所选日期，可点击重新选择
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  MSXUIConstants.spacing16,
                  0,
                  MSXUIConstants.spacing16,
                  MSXUIConstants.spacing8,
                ),
                child: Text(
                  l10n.partner_console_export_select_range,
                  style: colors.textThird.s12W400.copyWith(height: 1.3),
                ),
              ),
              MSXConsoleSegmented(
                labels: [l10n.last_seven_day, l10n.last_month, l10n.customize],
                selectedIndex: _preset,
                onChanged: _onPresetChanged,
              ),
              if (_preset == 2 && custom != null)
                GestureDetector(
                  key: MSXPerformanceExportPanel.customRangeKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: _pickCustom,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MSXUIConstants.spacing16,
                      MSXUIConstants.spacing8,
                      MSXUIConstants.spacing16,
                      0,
                    ),
                    child: Text(
                      _rangeText(custom.start, custom.end),
                      style: colors.textFirst.s14W400.copyWith(height: 1.3),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(MSXUIConstants.spacing16),
                child: KeyedSubtree(
                  key: MSXPerformanceExportPanel.generateKey,
                  child: MSXGeneralButton(
                    label: l10n.partner_console_export_generate,
                    size: MSXGeneralButtonSize.s40,
                    expanded: true,
                    loading: _creating,
                    enabled: _range != null,
                    onTap: _generate,
                  ),
                ),
              ),
              // 生成列表：每条任务展示数据时间范围、类型、申请时间和状态，已生成的可下载
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.spacing16,
                ),
                child: Text(
                  l10n.partner_console_export_task_list,
                  style: colors.textFirst.s16W500.copyWith(height: 1.3),
                ),
              ),
              const SizedBox(height: MSXUIConstants.spacing12),
              _taskList(context),
              // 导出规则说明，与 Web 弹窗底部三条一致
              Padding(
                padding: const EdgeInsets.all(MSXUIConstants.spacing16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final tip in [
                      l10n.partner_console_export_tip_daily_limit,
                      l10n.partner_console_export_tip_link_days,
                      l10n.partner_console_export_tip_max_rows,
                    ])
                      Text(
                        tip,
                        style: colors.textThird.s12W400.copyWith(height: 1.5),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _taskList(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    if (_loading && _tasks.isEmpty) {
      // 导出任务首屏加载：与代理商中心统一使用 Logo loading
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: MSXUIConstants.spacing24),
        child: Center(child: MSXLogoLoadingIndicator()),
      );
    }
    if (_tasks.isEmpty) {
      return Padding(
        key: MSXPerformanceExportPanel.emptyKey,
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing24),
        child: Center(
          child: Text(l10n.no_data, style: colors.textThird.s14W400),
        ),
      );
    }
    return Column(
      children: [
        for (final task in _tasks)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MSXUIConstants.spacing16,
              0,
              MSXUIConstants.spacing16,
              MSXUIConstants.spacing8,
            ),
            child: _taskItem(context, task),
          ),
      ],
    );
  }

  Widget _taskItem(BuildContext context, MSXConsoleExportTask task) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    // 状态文案与颜色：生成中为涨色（与 Web 绿色一致），失败为错误色
    String statusText;
    Color statusColor;
    switch (task.status) {
      case MSXConsoleExportTaskStatus.pending:
        statusText = l10n.partner_console_export_generating;
        statusColor = colors.tradeBuy;
        break;
      case MSXConsoleExportTaskStatus.success:
        statusText = l10n.partner_console_export_generated;
        statusColor = colors.textFirst;
        break;
      case MSXConsoleExportTaskStatus.failed:
        statusText = l10n.partner_console_export_generate_failed;
        statusColor = colors.textError;
        break;
      case MSXConsoleExportTaskStatus.unknown:
        statusText = '--';
        statusColor = colors.textThird;
        break;
    }
    final appliedAt = task.appliedAt;
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.spacing12),
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _rangeText(task.start, task.end),
                  style: colors.textFirst.s14W500.copyWith(height: 1.3),
                ),
                const SizedBox(height: MSXUIConstants.spacing4),
                Text(
                  '${task.biz?.label(l10n) ?? '--'} · '
                  '${l10n.partner_console_export_apply_time} '
                  '${appliedAt == null ? '--' : _timeFormat.format(appliedAt)}',
                  style: colors.textThird.s12W400.copyWith(height: 1.3),
                ),
                const SizedBox(height: MSXUIConstants.spacing4),
                Text(
                  statusText,
                  style: statusColor.s12W500.copyWith(height: 1.3),
                ),
              ],
            ),
          ),
          KeyedSubtree(
            key: MSXPerformanceExportPanel.downloadKey(task.id),
            child: MSXGeneralTextButton(
              label: l10n.download,
              enabled: task.canDownload,
              onTap: task.canDownload ? () => _download(task) : null,
            ),
          ),
        ],
      ),
    );
  }
}
