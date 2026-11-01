import 'package:flutter/foundation.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';

typedef MSXQuotaCelebrityErrorReporter = void Function(
  String message,
  StackTrace stackTrace,
);

/// 拉取美股总览的名人持仓。重复刷新时丢弃旧请求结果，页面销毁后不再通知。
class MSXQuotaCelebrityController extends ChangeNotifier {
  MSXQuotaCelebrityController({
    required MSXQuotaCelebritySource source,
    this.onError,
  }) : _source = source;

  final MSXQuotaCelebritySource _source;
  final MSXQuotaCelebrityErrorReporter? onError;

  List<MSXQuotaCelebrity> items = const [];

  /// 按名人 id 存放 250 日曲线。名单先返回，曲线随后补上。
  Map<int, List<double>> sparks = const {};
  bool loading = true;
  bool failed = false;

  int _ticket = 0;
  bool _closed = false;

  Future<void> reload() async {
    final ticket = ++_ticket;
    loading = true;
    failed = false;
    _publish();
    try {
      final value = await _source.fetchTop();
      if (!_isCurrent(ticket)) {
        return;
      }
      items = value;
      // 曲线键先空着。界面看到缺这条 id，就继续闪走势图骨架。
      sparks = const {};
      loading = false;
      _publish();
      // 两条名人各自请求曲线。一条失败只空掉自己的线，不盖住另一条。
      await _loadCharts(ticket, value);
    } catch (error, stackTrace) {
      if (!_isCurrent(ticket)) {
        return;
      }
      items = const [];
      sparks = const {};
      failed = true;
      onError?.call(
        '名人持仓加载失败 type=${error.runtimeType}',
        stackTrace,
      );
    } finally {
      if (_isCurrent(ticket)) {
        loading = false;
        _publish();
      }
    }
  }

  Future<void> _loadCharts(int ticket, List<MSXQuotaCelebrity> people) async {
    if (people.isEmpty || !_isCurrent(ticket)) {
      return;
    }
    final loaded = <int, List<double>>{};
    await Future.wait(people.map((person) async {
      final entry = await _oneChart(ticket, person.id);
      if (!_isCurrent(ticket)) {
        return;
      }
      // 谁先回来谁先替换骨架，另一条继续占位。
      loaded[person.id] = entry.value;
      sparks = Map<int, List<double>>.from(loaded);
      _publish();
    }));
  }

  Future<MapEntry<int, List<double>>> _oneChart(int ticket, int id) async {
    try {
      final chart = await _source.fetchChart(id: id);
      return MapEntry(id, chart.spark);
    } catch (error, stackTrace) {
      if (_isCurrent(ticket)) {
        onError?.call(
          '名人持仓曲线加载失败 id=$id type=${error.runtimeType}',
          stackTrace,
        );
      }
      return MapEntry(id, const []);
    }
  }

  bool _isCurrent(int ticket) => !_closed && ticket == _ticket;

  void _publish() {
    if (_closed) {
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _ticket++;
    super.dispose();
  }
}
