import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';

import 'response_item_widget.dart';

List<Response> sortManaDioResponses(
  Iterable<Response> responses, {
  required bool ascending,
}) {
  final indexedResponses = responses.toList().asMap().entries.toList();
  indexedResponses.sort((a, b) {
    final aTime =
        a.value.requestOptions.extra['manaDioRequestStartTime'] as DateTime? ??
            DateTime.fromMillisecondsSinceEpoch(0);
    final bTime =
        b.value.requestOptions.extra['manaDioRequestStartTime'] as DateTime? ??
            DateTime.fromMillisecondsSinceEpoch(0);
    final comparison = aTime.compareTo(bTime);
    if (comparison != 0) {
      return ascending ? comparison : -comparison;
    }
    // 相同时间保持采集顺序，避免排序按钮点击后同毫秒请求随机跳动。
    return a.key.compareTo(b.key);
  });
  return indexedResponses.map((entry) => entry.value).toList();
}

bool matchesManaDioPathFilter(String path, String keywords) {
  return path.toLowerCase().contains(keywords.toLowerCase());
}

bool isManaDioErrorResponse(Response response) {
  if (response.statusCode != 200) return true;

  final responseData = response.data;
  if (responseData is! Map) return false;

  // 业务接口可能以 HTTP 200 返回错误码；与项目响应解析规则一致判断业务成功码。
  if (responseData['rc'] == 0 ||
      responseData['code'] == 0 ||
      responseData['code'] == 200 ||
      responseData['returnCode'] == 0) {
    return false;
  }

  return responseData.containsKey('code') ||
      responseData.containsKey('rc') ||
      responseData.containsKey('returnCode') ||
      responseData['mc'] != null ||
      responseData['error'] != null;
}

class DioListView extends StatelessWidget {
  final ScrollController scrollController;
  final String selectedMethod;
  final String filterKeywords;
  final bool filterEnabled;
  final bool sortAscending;
  final VoidCallback onResponsesUpdated;

  const DioListView({
    super.key,
    required this.scrollController,
    required this.selectedMethod,
    required this.filterKeywords,
    required this.filterEnabled,
    required this.sortAscending,
    required this.onResponsesUpdated,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ValueListenableBuilder<List<Response>>(
        valueListenable: ManaDioCollector().responses,
        builder: (context, responses, _) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onResponsesUpdated();
          });

          final sortedResponses = sortManaDioResponses(
            responses,
            ascending: sortAscending,
          );
          // Error 是按 HTTP 响应码筛选的独立分类；请求方法、path 搜索仍沿用原筛选流程。
          Iterable<Response> filteredByMethods;
          if (selectedMethod == 'All') {
            filteredByMethods = sortedResponses;
          } else if (selectedMethod == 'Error') {
            filteredByMethods = sortedResponses.where(isManaDioErrorResponse);
          } else {
            filteredByMethods = sortedResponses.where((response) =>
                response.requestOptions.method.toLowerCase() ==
                selectedMethod.toLowerCase());
          }

          final filteredResponses = (filterKeywords.isEmpty || !filterEnabled)
              ? filteredByMethods.toList()
              : filteredByMethods
                  .where((response) => matchesManaDioPathFilter(
                        response.requestOptions.uri.toString(),
                        filterKeywords,
                      ))
                  .toList();

          return ListView.separated(
            controller: scrollController,
            itemCount: filteredResponses.length,
            padding: const EdgeInsets.only(bottom: 20),
            itemBuilder: (context, index) {
              final response = filteredResponses[index];
              return ResponseItemWidget(response: response);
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
