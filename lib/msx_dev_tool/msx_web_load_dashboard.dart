import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';

import '../msx_performance/msx_page_performance.dart';
import '../msx_performance/msx_web_load_history.dart';

class MSXWebLoadDashboard extends StatelessWidget implements ManaPluggable {
  const MSXWebLoadDashboard({super.key});

  @override
  String get name => 'msx_web_load_dashboard';

  @override
  String getLocalizedDisplayName(Locale locale) => 'WebView 耗时';

  @override
  ImageProvider<Object> get iconImageProvider =>
      const ManaFpsMonitor().iconImageProvider;

  @override
  void onTrigger() {}

  @override
  // ManaOverlay 在可见状态变化时重新调用此方法，让遮罩跟随窗体更新。
  Widget buildWidget(BuildContext? context) => Builder(builder: build);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF008577),
      brightness: theme.brightness,
      surface: theme.brightness == Brightness.dark
          ? const Color(0xFF142522)
          : const Color(0xFFF2FAF8),
    );
    return ManaFloatingWindow(
      name: name,
      initialWidth: double.infinity,
      initialHeight: (media.size.height - media.padding.vertical) * 0.8,
      position: PositionType.bottom,
      showModal:
          ManaPluginManager.instance.manaPluginManagerWindowMainVisibility,
      drag: false,
      body: Theme(
        data: theme.copyWith(colorScheme: colorScheme),
        child: Material(
          color: colorScheme.surface,
          child: SafeArea(
            top: false,
            child: MSXWebLoadDashboardBody(history: MSXWebLoadHistory.instance),
          ),
        ),
      ),
    );
  }
}

enum _ContainerFilter {
  all('全部'),
  webView('通用 WebView'),
  webGame('WebGame');

  const _ContainerFilter(this.label);
  final String label;
}

class MSXWebLoadDashboardBody extends StatefulWidget {
  const MSXWebLoadDashboardBody({super.key, required this.history});

  final MSXWebLoadHistory history;

  @override
  State<MSXWebLoadDashboardBody> createState() =>
      _MSXWebLoadDashboardBodyState();
}

class _MSXWebLoadDashboardBodyState extends State<MSXWebLoadDashboardBody> {
  _ContainerFilter _filter = _ContainerFilter.all;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.history,
      builder: (context, _) {
        final samples = widget.history.newestFirst;
        final groups = <String, List<MSXWebLoadSample>>{};
        for (final sample in samples) {
          if (_filter != _ContainerFilter.all &&
              sample.webGame != (_filter == _ContainerFilter.webGame)) {
            continue;
          }
          (groups[sample.groupKey] ??= []).add(sample);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'H5 加载耗时',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: samples.isEmpty ? null : widget.history.clear,
                    child: const Text('清空'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final filter in _ContainerFilter.values)
                    ChoiceChip(
                      label: Text(filter.label),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: groups.isEmpty
                  ? const Center(child: Text('暂无加载记录'))
                  : ListView(
                      // 浮窗已定位，列表无需再加屏幕顶部安全区。
                      padding: EdgeInsets.zero,
                      children: [
                        for (final group in groups.entries)
                          _RouteSamples(
                            key: PageStorageKey(group.key),
                            samples: group.value,
                          ),
                      ],
                    ),
            ),
            if (_filter != _ContainerFilter.webGame)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Text(
                  '两个耗时都从同一次导航开始计算。\n'
                  'DOM 就绪：HTML 已解析，图片和首屏数据可能还在加载。\n'
                  '完成（onPageFinished）：WebView 报告主文档导航完成。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RouteSamples extends StatelessWidget {
  const _RouteSamples({super.key, required this.samples});

  final List<MSXWebLoadSample> samples;

  @override
  Widget build(BuildContext context) {
    final latest = samples.first;
    final successCount = samples
        .where((sample) => sample.outcome == MSXLoadOutcome.success)
        .length;
    final failureCount = samples
        .where((sample) =>
            sample.outcome == MSXLoadOutcome.error ||
            sample.outcome == MSXLoadOutcome.timeout)
        .length;
    final container = latest.webGame ? 'AI 量化 WebGame' : '通用 WebView';
    final counts = '成功 $successCount · 失败 $failureCount';
    final latestTiming = latest.webGame
        ? '${latest.elapsedMs} ms · $counts'
        : '${_webViewTiming(latest)}\n$counts';

    return ExpansionTile(
      title: Text(latest.path),
      subtitle: Text(
        '${latest.environment.name} · $container · ${samples.length} 条\n'
        '最近 $latestTiming',
      ),
      children: [
        for (final sample in samples)
          ListTile(
            dense: true,
            title: Text(_outcomeLabel(sample.outcome)),
            subtitle: Text([
              sample.finishedAt
                  .toIso8601String()
                  .substring(0, 19)
                  .replaceFirst('T', ' '),
              if (!sample.webGame) _webViewTiming(sample),
              if (!sample.webGame && sample.pageFinishedMs == null)
                '结束前经过 ${sample.elapsedMs} ms',
            ].join('\n')),
            trailing: sample.webGame ? Text('${sample.elapsedMs} ms') : null,
          ),
      ],
    );
  }

  String _webViewTiming(MSXWebLoadSample sample) {
    final dom = sample.domReadyMs;
    final finished = sample.pageFinishedMs;
    return 'DOM 就绪 ${dom == null ? '—' : '$dom ms'} · '
        'onPageFinished ${finished == null ? '—' : '$finished ms'}';
  }

  String _outcomeLabel(MSXLoadOutcome outcome) {
    switch (outcome) {
      case MSXLoadOutcome.success:
        return '成功';
      case MSXLoadOutcome.error:
        return '失败';
      case MSXLoadOutcome.cancelled:
        return '取消';
      case MSXLoadOutcome.timeout:
        return '超时';
      case MSXLoadOutcome.background:
        return '退后台';
    }
  }
}
