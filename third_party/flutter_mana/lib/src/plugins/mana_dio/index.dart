import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_mana/src/plugins/mana_dio/dio_list_view.dart';

import 'dio_failure_list_view.dart';
import 'filter_input.dart';
import 'icon.dart';
import 'top_bar.dart';

class ManaDio extends StatefulWidget implements ManaPluggable {
  const ManaDio({super.key, this.failureLabelsBuilder});

  final ManaDioFailureLabels Function(BuildContext)? failureLabelsBuilder;

  @override
  State<ManaDio> createState() => _ManaDioState();

  @override
  Widget? buildWidget(BuildContext? context) => this;

  @override
  String getLocalizedDisplayName(Locale locale) {
    switch (locale.languageCode) {
      case 'zh':
        return 'Dio网络检查器';
      default:
        return 'Dio Inspector';
    }
  }

  @override
  ImageProvider<Object> get iconImageProvider => iconImage;

  @override
  String get name => 'mana_dio';

  @override
  void onTrigger() {}
}

class _ManaDioState extends State<ManaDio> {
  final ScrollController _scrollController = ScrollController();
  String _selectedMethod = 'All';
  bool _filter = false;
  String _filterKeywords = '';
  bool _sortAscending = true;

  final List<String> _methods = [
    'All',
    'Get',
    'Post',
    'Error',
    'NoResponse'
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    // 分类切换/清空后控制器可能尚未附着；迟到绘制回调不能访问已释放的列表。
    if (!mounted || !_scrollController.hasClients || !_sortAscending) return;
    final double currentPosition = _scrollController.position.pixels;
    final double maxScroll = _scrollController.position.maxScrollExtent;
    if (maxScroll - currentPosition <= 200) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    }
  }

  void _onMethodSelected(String method) {
    setState(() {
      _selectedMethod = method;
    });
  }

  void _toggleFilterVisibility() {
    setState(() {
      _filter = !_filter;
    });
  }

  void _onFilterKeywordsChanged(String keywords) {
    setState(() {
      _filterKeywords = keywords;
    });
  }

  void _toggleSortOrder() {
    setState(() {
      _sortAscending = !_sortAscending;
    });
  }

  @override
  Widget build(BuildContext context) {
    final failureLabels = widget.failureLabelsBuilder?.call(context) ??
        const ManaDioFailureLabels();
    return ManaFloatingWindow(
      name: widget.name,
      showModal: false,
      initialWidth: double.infinity,
      position: PositionType.bottom,
      drag: false,
      header: Column(
        children: [
          Divider(height: 1, color: Colors.grey[200]),
          // 无响应数量随采集实时更新；独立分类不混入原 All/Error HTTP 响应列表。
          ValueListenableBuilder<List<ManaDioFailure>>(
            valueListenable: ManaDioCollector().failures,
            builder: (context, failures, _) => TopBar(
              methods: _methods,
              selectedMethod: _selectedMethod,
              onMethodSelected: _onMethodSelected,
              filterEnabled: _filter,
              onToggleFilter: _toggleFilterVisibility,
              sortAscending: _sortAscending,
              onToggleSort: _toggleSortOrder,
              noResponseLabel: '${failureLabels.category} (${failures.length})',
            ),
          ),
          if (_filter) ...[
            Divider(height: 1, color: Colors.grey[200]),
            FilterInput(
              onFilterKeywordsChanged: _onFilterKeywordsChanged,
            ),
          ],
          Divider(height: 1, color: Colors.grey[200]),
        ],
      ),
      // 内容区按分类切换独立数据源，沿用同一套端点搜索和时间排序状态。
      body: Column(
        children: [
          if (_selectedMethod == 'NoResponse')
            DioFailureListView(
              scrollController: _scrollController,
              filterKeywords: _filterKeywords,
              filterEnabled: _filter,
              sortAscending: _sortAscending,
              labels: failureLabels,
              onFailuresUpdated: _scrollToBottom,
            )
          else
            DioListView(
              scrollController: _scrollController,
              selectedMethod: _selectedMethod,
              filterKeywords: _filterKeywords,
              filterEnabled: _filter,
              sortAscending: _sortAscending,
              onResponsesUpdated: _scrollToBottom,
            )
        ],
      ),
    );
  }
}
