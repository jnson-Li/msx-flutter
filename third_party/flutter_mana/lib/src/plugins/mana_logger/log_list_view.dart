import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:logger/logger.dart';

import 'log_item_widget.dart';
import 'mana_logger_collector.dart';

class LogListView extends StatefulWidget {
  final ScrollController scrollController;
  final String selectedLevel;
  final String filterKeywords;
  final bool filterEnabled;
  final VoidCallback onLogsUpdated;

  const LogListView({
    super.key,
    required this.scrollController,
    required this.selectedLevel,
    required this.filterKeywords,
    required this.filterEnabled,
    required this.onLogsUpdated,
  });

  @override
  State<LogListView> createState() => _LogListViewState();
}

class _LogListViewState extends State<LogListView> {
  List<OutputEvent> _lastVisible = [];
  bool _updateScheduled = false;

  // 只有筛选后的实际内容改变才触发一次布局后滚动，非 Error 日志不能驱动 Error 页滚动。
  void _notifyVisibleChange(List<OutputEvent> visible) {
    if (listEquals(_lastVisible, visible)) return;
    _lastVisible = visible;
    if (_updateScheduled) return;
    _updateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScheduled = false;
      if (mounted) widget.onLogsUpdated();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ValueListenableBuilder<List<OutputEvent>>(
        valueListenable: ManaLoggerCollector().logs,
        builder: (context, logs, _) {
          Iterable<OutputEvent> filteredByLevel = widget.selectedLevel == 'All'
              ? logs
              : logs.where((log) =>
                  log.level.name.toLowerCase() == widget.selectedLevel.toLowerCase());

          final filteredLogs = (widget.filterKeywords.isEmpty || !widget.filterEnabled)
              ? filteredByLevel.toList()
              : filteredByLevel
                  .where((log) =>
                      log.origin.message.toString().contains(widget.filterKeywords))
                  .toList();

          _notifyVisibleChange(filteredLogs);
          return ListView.separated(
            controller: widget.scrollController,
            itemCount: filteredLogs.length,
            padding: const EdgeInsets.only(bottom: 20),
            itemBuilder: (context, index) {
              final logEvent = filteredLogs[index];
              return LogItemWidget(key: ObjectKey(logEvent), index: index, log: logEvent);
            },
            separatorBuilder: (BuildContext context, int index) {
              return Divider(
                height: 1,
                color: Colors.grey[200],
              );
            },
          );
        },
      ),
    );
  }
}
