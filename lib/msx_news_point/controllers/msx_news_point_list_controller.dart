import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_banner_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';

/// 单个分类的区块缓存
class _SectionCache {
  final List<MSXNewsPointSection> sections;
  final DateTime loadedAt;

  const _SectionCache(this.sections, this.loadedAt);
}

/// 麦点首页业务控制器
///
/// 管理分类列表、当前分类（聚合 / 单类目两种模式）、Hero Banner 与区块数据：
/// - 聚合模式并行请求精选、分类置顶与首页快讯三路数据，精选与快讯失败只隐藏对应区块；
/// - 单类目模式只展示所选分类：快讯分类取首页快讯，其余分类取分类文章第 1 页；
/// - 区块请求使用 ticket，快速切换分类或重复刷新时丢弃旧结果；
/// - 每个分类的区块缓存 [cacheTtl]，来回切换分类不重复请求，下拉刷新强制更新；
/// - Banner 与分类列表失败只影响自身（隐藏 Hero / 仅保留聚合分类），不让整页报错；
/// - 跑马灯标的接口每 10 秒轮询一次，失败时保留已有数据，页面被覆盖或 App 在后台时暂停。
class MSXNewsPointListController extends GetxController
    with WidgetsBindingObserver {
  /// 分类区块缓存有效期
  static const Duration cacheTtl = Duration(minutes: 5);

  /// 跑马灯标的接口轮询间隔（默认 10 秒）
  static const Duration defaultTickerPollInterval = Duration(seconds: 10);

  /// 每个分类请求的最大文章数：取各形态上限的最大值，再按分类配置在端上截断
  static const int requestArticleSize =
      MSXNewsPointSectionConfig.textGroupMaxItems;

  final MSXNewsPointRepository _repository;
  final DateTime Function() _now;
  final Duration? tickerPollInterval;
  final bool enableTicker;

  MSXNewsPointListController({
    MSXNewsPointRepository? repository,
    String initialClassKey = MSXNewsPointClassify.aggregateKey,
    DateTime Function()? now,
    this.tickerPollInterval = defaultTickerPollInterval,
    this.enableTicker = true,
  })  : _repository = repository ?? MSXNewsPointRepository(),
        _now = now ?? DateTime.now,
        currentClassKey = initialClassKey.trim().obs;

  /// 页面加载状态
  final RxBool isLoading = true.obs;

  /// 首次资讯请求结束后显示分类和搜索，后续分类切换保留入口。
  final RxBool isInitialSectionsLoading = true.obs;

  /// 网络或业务异常状态
  final RxBool isError = false.obs;

  /// 当前分类下的区块列表
  final RxList<MSXNewsPointSection> sections = <MSXNewsPointSection>[].obs;

  /// 分类弹窗选项（首项固定为聚合分类）
  final RxList<MSXNewsPointClassify> classifies =
      <MSXNewsPointClassify>[MSXNewsPointClassify.aggregate].obs;

  /// 顶部 Hero Banner
  final RxList<MSXNewsPointBanner> banners = <MSXNewsPointBanner>[].obs;

  /// 行情跑马灯标的
  final RxList<MSXNewsPointTickerSymbol> tickerSymbols =
      <MSXNewsPointTickerSymbol>[].obs;

  /// 仅首次可见的请求完成前展示骨架，后续刷新保留当前展示。
  final RxBool isTickerInitialLoading = true.obs;

  /// 当前选中分类 key（聚合分类为空字符串）
  final RxString currentClassKey;

  /// 请求序列号（防止并发重复刷新时旧结果覆盖新结果）
  int _ticket = 0;

  final Map<String, _SectionCache> _cache = {};

  /// 跑马灯标的轮询定时器
  Timer? _tickerPollTimer;
  bool _fetchingTicker = false;
  bool _active = true;
  bool _appInForeground = true;
  int _tickerTicket = 0;
  bool _closed = false;

  /// 跑马灯是否处于轮询状态（供单测断言）
  @visibleForTesting
  bool get isTickerPolling => _tickerPollTimer?.isActive ?? false;

  /// 当前分类实体；分类列表尚未返回时按 key 兜底构造（名称为空，展示时回落到 key 对应的文案）
  MSXNewsPointClassify get currentClassify {
    for (final classify in classifies) {
      if (classify.classKey == currentClassKey.value) return classify;
    }
    return MSXNewsPointClassify(classKey: currentClassKey.value, name: '');
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    loadSections();
    loadClassifies();
    loadBanners();
    if (enableTicker) {
      loadTickerSymbols();
      _startTickerPolling();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _appInForeground) return;
    _appInForeground = foreground;
    if (!foreground) {
      // 进入后台时暂停跑马灯轮询
      _stopTickerPolling();
    } else if (_active && enableTicker) {
      // 回到前台立即刷新并恢复轮询
      loadTickerSymbols();
      _startTickerPolling();
    }
  }

  /// 页面进入覆盖状态（如打开详情页或搜索页）时暂停跑马灯标的轮询
  void pauseTickerPolling() {
    _active = false;
    _stopTickerPolling();
  }

  /// 页面恢复可见（如从详情页返回）时恢复跑马灯标的轮询，立即补拉并重启定时器
  void resumeTickerPolling() {
    if (_active) return;
    _active = true;
    if (_appInForeground && enableTicker) {
      loadTickerSymbols();
      _startTickerPolling();
    }
  }

  void _startTickerPolling() {
    _stopTickerPolling();
    final interval = tickerPollInterval;
    if (interval == null || !_appInForeground || !_active) return;
    _tickerPollTimer = Timer.periodic(interval, (_) {
      if (_fetchingTicker) return;
      loadTickerSymbols();
    });
  }

  void _stopTickerPolling() {
    _tickerPollTimer?.cancel();
    _tickerPollTimer = null;
  }

  @override
  void onClose() {
    _closed = true;
    _ticket++;
    _tickerTicket++;
    WidgetsBinding.instance.removeObserver(this);
    _stopTickerPolling();
    super.onClose();
  }

  /// 加载当前分类的区块
  ///
  /// [isRefresh] 为 true 时保留旧内容不展示整页 loading，且忽略缓存。
  Future<void> loadSections({bool isRefresh = false}) async {
    final classify = currentClassify;
    final currentTicket = ++_ticket;

    if (!isRefresh) {
      isLoading.value = true;
    }
    isError.value = false;

    try {
      final result = classify.isAggregate
          ? await _loadAggregateSections()
          : await _loadSingleSection(classify);

      // 如果当前请求已不是最新发起的请求，则丢弃旧结果
      if (currentTicket != _ticket) return;

      sections.assignAll(result);
      _cache[classify.classKey] =
          _SectionCache(List.unmodifiable(result), _now());
      isError.value = false;
    } catch (error) {
      if (currentTicket != _ticket) return;
      debugPrint(
          'MSXNewsPointListController loadSections failed: classKey=${classify.classKey}, error=${error.runtimeType}');
      // 刷新失败时保留已展示的内容，仅首次加载失败才进入整页错误态
      isError.value = !isRefresh || sections.isEmpty;
    } finally {
      if (currentTicket == _ticket) {
        isLoading.value = false;
        isInitialSectionsLoading.value = false;
      }
    }
  }

  /// 聚合模式：精选 + 分类置顶 + 首页快讯三路并行
  ///
  /// - 分类置顶失败直接抛出，由调用方进入整页错误态；
  /// - 精选、快讯失败只隐藏对应区块；
  /// - 快讯分类的文章不在分类置顶接口内，用首页快讯补齐；分类置顶未返回快讯分类时插在精选之后；
  /// - 补齐后仍没有文章的区块丢弃。
  Future<List<MSXNewsPointSection>> _loadAggregateSections() async {
    final featuredFuture = _optional(
        'featured',
        () => _repository.getSelectedArticles(
            size: MSXNewsPointSectionConfig.featuredMaxItems));
    final flashFuture = _optional('homeFlashes',
        () => _repository.getHomeMarketFlashes(size: requestArticleSize));
    final positionFuture =
        _repository.getClassifyPosition(articleSize: requestArticleSize);

    final position = await positionFuture;
    final featured = await featuredFuture;
    final flashes = await flashFuture;

    final result = <MSXNewsPointSection>[];
    if (featured.isNotEmpty) {
      result.add(MSXNewsPointSection(
        title: '',
        articleList: featured,
        config: MSXNewsPointSectionConfig.featured,
      ));
    }

    var flashInserted = false;
    for (final section in position) {
      if (section.config.isMarketFlash) {
        flashInserted = true;
        if (flashes.isNotEmpty) {
          result.add(section.copyWith(articleList: flashes));
        }
      } else if (section.articleList.isNotEmpty) {
        result.add(section);
      }
    }
    if (!flashInserted && flashes.isNotEmpty) {
      result.insert(
        featured.isNotEmpty ? 1 : 0,
        _marketSection(flashes),
      );
    }
    return result;
  }

  /// 单类目模式：只渲染所选分类 1 个区块，条数按分类配置
  Future<List<MSXNewsPointSection>> _loadSingleSection(
      MSXNewsPointClassify classify) async {
    final config = classify.config;
    final List<MSXNewsPointArticleItem> articles;
    if (classify.isMarketFlash) {
      articles = await _repository.getHomeMarketFlashes(size: config.maxItems);
    } else {
      final page = await _repository.getClassifyArticles(
          classKey: classify.classKey, page: 1, size: config.maxItems);
      articles = page.list;
    }
    if (articles.isEmpty) return const [];
    return [
      MSXNewsPointSection(
        title: classify.name,
        articleList: articles,
        classKey: classify.classKey,
        config: config,
      ),
    ];
  }

  /// 分类置顶未返回快讯分类时构造的 Market News 区块；标题优先使用分类列表中的名称，
  /// 分类列表尚未返回时留空，由页面使用本地化文案
  MSXNewsPointSection _marketSection(List<MSXNewsPointArticleItem> flashes) {
    final classify = classifies.firstWhereOrNull((e) => e.isMarketFlash);
    return MSXNewsPointSection(
      title: classify?.name ?? '',
      articleList: flashes,
      classKey: MSXNewsPointClassify.marketFlashKey,
      config: MSXNewsPointSectionConfig.marketNews,
    );
  }

  /// 辅助区块请求：失败时记录日志并返回空列表，不影响整页
  Future<List<MSXNewsPointArticleItem>> _optional(String name,
      Future<List<MSXNewsPointArticleItem>> Function() load) async {
    try {
      return await load();
    } catch (error) {
      debugPrint(
          'MSXNewsPointListController load $name failed: ${error.runtimeType}');
      return const [];
    }
  }

  /// 切换分类：命中未过期缓存时直接展示，否则重新请求
  Future<void> selectClassify(String classKey) async {
    if (classKey == currentClassKey.value) return;
    currentClassKey.value = classKey;

    final cached = _cache[classKey];
    if (cached != null && _now().difference(cached.loadedAt) < cacheTtl) {
      // 作废进行中的旧分类请求，避免其返回后覆盖缓存内容
      _ticket++;
      sections.assignAll(cached.sections);
      isError.value = false;
      isLoading.value = false;
      return;
    }
    sections.clear();
    await loadSections();
  }

  /// 加载分类列表；失败时只保留聚合分类，不影响区块展示
  Future<void> loadClassifies() async {
    try {
      final result = await _repository.getClassifyList();
      if (_closed) return;
      classifies.assignAll([
        MSXNewsPointClassify.aggregate,
        ...result.where((e) => !e.isAggregate),
      ]);
    } catch (error) {
      debugPrint(
          'MSXNewsPointListController loadClassifies failed: ${error.runtimeType}');
    }
  }

  /// 加载 Hero Banner；失败时隐藏 Hero，保留上次成功的数据
  Future<void> loadBanners() async {
    try {
      final result = await _repository.getBanners();
      if (_closed) return;
      banners.assignAll(result);
    } catch (error) {
      debugPrint(
          'MSXNewsPointListController loadBanners failed: ${error.runtimeType}');
    }
  }

  /// 加载跑马灯标的；失败时保留上次成功的数据，避免闪烁或消失
  Future<void> loadTickerSymbols() async {
    if (_fetchingTicker) return;
    _fetchingTicker = true;
    final currentTicket = ++_tickerTicket;
    try {
      final list = await _repository.getTickerSymbols();
      if (currentTicket != _tickerTicket || !_active) return;
      if (!_isTickerListEqual(tickerSymbols, list)) {
        tickerSymbols.assignAll(list);
      }
    } catch (error) {
      debugPrint(
          'MSXNewsPointListController loadTickerSymbols failed: ${error.runtimeType}');
    } finally {
      if (currentTicket == _tickerTicket) {
        _fetchingTicker = false;
        if (_active) isTickerInitialLoading.value = false;
      }
    }
  }

  static bool _isTickerListEqual(
    List<MSXNewsPointTickerSymbol> a,
    List<MSXNewsPointTickerSymbol> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!a[i].sameContentAs(b[i])) return false;
    }
    return true;
  }

  /// 下拉刷新回调：强制刷新当前分类区块、Banner 与跑马灯标的
  Future<void> onRefresh() async {
    await Future.wait([
      loadSections(isRefresh: true),
      loadBanners(),
      if (enableTicker) loadTickerSymbols(),
    ]);
    if (enableTicker && _active && _appInForeground) {
      _startTickerPolling();
    }
  }
}
