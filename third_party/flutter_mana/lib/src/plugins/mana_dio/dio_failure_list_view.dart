import 'package:flutter/material.dart';

import 'dio_list_view.dart';
import 'mana_dio_collector.dart';
import 'mana_dio_failure.dart';

/// 宿主应用从本地化资源注入文案；独立使用插件时保留英文默认文案。
class ManaDioFailureLabels {
  const ManaDioFailureLabels({
    this.category = 'No response',
    this.empty = 'No matching requests without a response',
    this.description =
        'Requests that failed without an HTTP response. Sensitive request data is omitted.',
  });

  final String category;
  final String empty;
  final String description;
}

List<ManaDioFailure> sortManaDioFailures(Iterable<ManaDioFailure> failures,
    {required bool ascending}) {
  final indexed = failures.toList().asMap().entries.toList();
  indexed.sort((a, b) {
    final aTime = a.value.startedAt ?? a.value.failedAt;
    final bTime = b.value.startedAt ?? b.value.failedAt;
    final comparison = aTime.compareTo(bTime);
    // 同毫秒保留采集顺序；前置拦截失败没有开始时间时用失败时间排序。
    return comparison == 0
        ? a.key.compareTo(b.key)
        : ascending
            ? comparison
            : -comparison;
  });
  return indexed.map((entry) => entry.value).toList();
}

class DioFailureListView extends StatelessWidget {
  const DioFailureListView({
    super.key,
    required this.scrollController,
    required this.filterKeywords,
    required this.filterEnabled,
    required this.sortAscending,
    required this.labels,
    required this.onFailuresUpdated,
  });

  final ScrollController scrollController;
  final String filterKeywords;
  final bool filterEnabled;
  final bool sortAscending;
  final ManaDioFailureLabels labels;
  final VoidCallback onFailuresUpdated;

  @override
  Widget build(BuildContext context) {
    // 无响应列表与原 HTTP 响应列表独立；只展示安全快照，不提供原始请求/cURL/异常复制。
    return Expanded(
      child: ValueListenableBuilder<List<ManaDioFailure>>(
        valueListenable: ManaDioCollector().failures,
        builder: (context, failures, _) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => onFailuresUpdated());
          final sorted =
              sortManaDioFailures(failures, ascending: sortAscending);
          final filtered = filterEnabled && filterKeywords.isNotEmpty
              ? sorted
                  .where((item) =>
                      matchesManaDioPathFilter(item.endpoint, filterKeywords))
                  .toList()
              : sorted;
          return Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(labels.description,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: Text(labels.empty))
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filtered.length,
                        padding: const EdgeInsets.only(bottom: 20),
                        itemBuilder: (context, index) =>
                            _FailureItem(item: filtered[index]),
                        separatorBuilder: (_, __) => const Divider(height: 1),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FailureItem extends StatelessWidget {
  const _FailureItem({required this.item});
  final ManaDioFailure item;

  @override
  Widget build(BuildContext context) {
    final time = item.startedAt ?? item.failedAt;
    final formatted = '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:'
        '${time.second.toString().padLeft(2, '0')}.'
        '${time.millisecond.toString().padLeft(3, '0')}';
    final duration = item.duration;
    // 第一行显示方法和脱敏端点；第二行区分 Dio 分类及底层异常类型，避免把取消当成 DNS。
    // 不展示异常 message、请求头、参数或请求体；未知开始时间的耗时不伪造为 0ms。
    return ListTile(
      leading: const Icon(Icons.cloud_off, color: Colors.redAccent, size: 20),
      title: Text('${item.method} ${item.endpoint}',
          style: const TextStyle(fontSize: 13)),
      subtitle: Wrap(
        spacing: 8,
        children: [
          Text(item.type.name, style: const TextStyle(color: Colors.redAccent)),
          if (item.errorClass != null) Text(item.errorClass!),
          Text(formatted),
          Text(duration == null ? '--' : '${duration.inMilliseconds}ms'),
        ],
      ),
    );
  }
}
