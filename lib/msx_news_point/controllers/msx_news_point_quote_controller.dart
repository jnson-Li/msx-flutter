import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';

/// 麦点行情数据源（便于单元测试注入）
abstract class MSXNewsPointQuoteSource {
  /// 拉取指定标的（代码 + 类型码）的行情与时段快照，轮询由控制器负责
  Future<List<MSXNewsPointQuote>> fetchQuotes(
      Iterable<MSXNewsPointCoinRef> coins);

  /// 轮询间隔：返回 null 表示只在激活时拉取一次、不轮询
  Duration? get pollInterval;
}

/// 默认数据源：走麦点专属 HTTP 接口 `POST /api/v1/m_point/article/coin-data`，由控制器每 10 秒轮询
class MSXNewsPointHttpQuoteSource implements MSXNewsPointQuoteSource {
  /// coin-data 接口没有推送，页面可见期间每 10 秒轮询一次
  static const Duration defaultPollInterval = Duration(seconds: 10);

  final MSXNewsPointRepository _repository;

  MSXNewsPointHttpQuoteSource({MSXNewsPointRepository? repository})
      : _repository = repository ?? MSXNewsPointRepository();

  @override
  Duration? get pollInterval => defaultPollInterval;

  @override
  Future<List<MSXNewsPointQuote>> fetchQuotes(
      Iterable<MSXNewsPointCoinRef> coins) async {
    // 按标的各自的类型码请求，与调用方（跑马灯、文章详情）无关
    final payload = [
      for (final coin in coins)
        if (coin.symbol.trim().isNotEmpty)
          {'coin': coin.symbol.trim(), 'coin_type': coin.coinType},
    ];
    if (payload.isEmpty) return const [];
    return _repository.getCoinData(payload);
  }
}

/// 麦点行情控制器
///
/// 默认使用麦点专属 HTTP 接口（`POST /api/v1/m_point/article/coin-data`）拉取报价，
/// 并按数据源的 [MSXNewsPointQuoteSource.pollInterval]（coin-data 为 10 秒）轮询：
/// - [resume] 立即拉取一次并启动轮询，[pause] 停止轮询并作废进行中的请求；
/// - 上一次请求未返回时跳过本轮，避免请求堆积；
/// - App 进入后台时停止轮询，回到前台且页面仍处于激活状态时立即补拉并恢复轮询；
/// - 控制器销毁时释放定时器与生命周期监听。
class MSXNewsPointQuoteController extends GetxController
    with WidgetsBindingObserver {
  final MSXNewsPointQuoteSource _source;

  MSXNewsPointQuoteController({MSXNewsPointQuoteSource? source})
      : _source = source ?? MSXNewsPointHttpQuoteSource();

  /// 关注标的的报价，key 见 [msxNewsPointQuoteKey]（美股现货为归一化交易对）
  final RxMap<String, MSXNewsPointQuote> quotes =
      <String, MSXNewsPointQuote>{}.obs;

  List<MSXNewsPointCoinRef> _watchedCoins = [];
  Set<String> _watchedKeys = {};
  bool _active = false;

  /// 快照请求序列号：关注列表变化或暂停后，丢弃旧快照结果
  int _ticket = 0;

  /// 轮询定时器，仅在页面激活且 App 处于前台时存在
  Timer? _pollTimer;

  /// 是否有请求在途：轮询时用于跳过本轮，避免请求堆积
  bool _fetching = false;

  /// App 是否处于前台；后台期间不轮询
  bool _appInForeground = true;

  /// 当前是否在轮询（供单测断言）
  @visibleForTesting
  bool get isPolling => _pollTimer?.isActive ?? false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _appInForeground) return;
    _appInForeground = foreground;
    if (!foreground) {
      // 进入后台：只停轮询，保留激活状态，回到前台后继续
      _stopPolling();
    } else if (_active && _watchedKeys.isNotEmpty) {
      _fetch();
      _startPolling();
    }
  }

  /// 设置关注标的（代码 + 类型码）并拉取麦点专属行情；标的为空时停止拉取
  ///
  /// 报价按 [MSXNewsPointCoinRef.quoteKey] 缓存，同名不同类型的标的互不覆盖。
  Future<void> watchCoins(Iterable<MSXNewsPointCoinRef> coins) async {
    final list = <MSXNewsPointCoinRef>[];
    final keys = <String>{};
    for (final coin in coins) {
      if (coin.symbol.trim().isEmpty) continue;
      // 同一标的重复出现时只请求一次
      if (keys.add(coin.quoteKey)) list.add(coin);
    }
    _watchedCoins = list;
    _watchedKeys = keys;
    quotes.removeWhere((key, _) => !keys.contains(key));
    if (keys.isEmpty) {
      pause();
      return;
    }
    await resume();
  }

  /// 恢复：立即拉取最新行情与时段，并按数据源间隔启动轮询
  Future<void> resume() async {
    if (_watchedKeys.isEmpty) return;
    _active = true;
    // 关注列表变化或重新可见时作废在途请求，立即按最新标的拉取
    _ticket++;
    _fetching = false;
    _startPolling();
    await _fetch();
  }

  /// 暂停：停止轮询并作废进行中的请求，保留已有报价
  void pause() {
    _active = false;
    _ticket++;
    _fetching = false;
    _stopPolling();
  }

  /// 拉取一次报价：旧请求（序列号变化）或已暂停时丢弃结果
  Future<void> _fetch() async {
    final currentTicket = _ticket;
    _fetching = true;
    try {
      final snapshot = await _source.fetchQuotes(_watchedCoins);
      if (currentTicket != _ticket || !_active) return;
      _applyQuotes(snapshot);
    } catch (error) {
      // 失败时保留已有报价，缺失报价展示 `--`，等待下一轮轮询重试
      debugPrint(
          'MSXNewsPointQuoteController fetchQuotes failed: ${error.runtimeType}, watched=${_watchedKeys.length}');
    } finally {
      if (currentTicket == _ticket) _fetching = false;
    }
  }

  /// 启动轮询：数据源不轮询或 App 在后台时不启动；重复调用会重置计时
  void _startPolling() {
    _stopPolling();
    final interval = _source.pollInterval;
    if (interval == null || !_appInForeground) return;
    _pollTimer = Timer.periodic(interval, (_) {
      // 上一轮未返回时跳过，避免慢网络下请求堆积
      if (!_active || _fetching || _watchedKeys.isEmpty) return;
      _fetch();
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// 只写入关注标的且内容有变化的报价，减少无效刷新
  void _applyQuotes(List<MSXNewsPointQuote> list) {
    if (!_active) return;
    final changed = <String, MSXNewsPointQuote>{};
    for (final quote in list) {
      final key = quote.quoteKey;
      if (!_watchedKeys.contains(key)) continue;
      final old = quotes[key];
      // 主行情与盘前盘后行情都没变化时跳过，避免无效刷新
      if (old != null && old.sameContentAs(quote)) continue;
      changed[key] = quote;
    }
    if (changed.isNotEmpty) quotes.addAll(changed);
  }

  @override
  void onClose() {
    pause();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
