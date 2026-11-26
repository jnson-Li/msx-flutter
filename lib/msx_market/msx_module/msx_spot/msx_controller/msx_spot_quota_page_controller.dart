import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_repository/msx_spot_plate_repository.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:get/get.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_shared_spot_tickers_map.dart';

/// 现货行情页面Controller - 负责WebSocket数据管理和分发
class MSXSpotQuotaPageController extends GetxController
    implements MSXTickersListener {
  final RxList<MSXQuotaItemModel> tabs = <MSXQuotaItemModel>[].obs;

  /// 是否正在进行WebSocket订阅
  final RxBool isWsSubscribed = false.obs;

  /// 是否已完成初始数据加载
  final RxBool isInitialDataLoaded = false.obs;

  int _wsRequestSeq = 0;
  Future<void> _wsOpChain = Future.value();
  bool _wsDesired = false;

  /// 基础 Tab 和折合单位。测试可注入；为空时使用真实仓库。
  final MSXQuotaRepo _quotaRepository;

  /// 现货板块。测试可注入；为空时请求真实板块。
  final MSXSpotPlateRepository _spotPlateRepository;

  /// 测试注入的行情订阅。为空时在 onReady 里创建真实现货订阅。
  final MSXTickersRepo? _tickersRepositoryOverride;
  late MSXTickersRepo _tickersRepository;

  /// 当前折合币种单位
  final Rx<String> convertCoinUnit = Rx<String>('');

  /// 用户是否在横向滑动
  final RxBool isUserHorizontalScrolling = false.obs;

  /// 当前选中的Tab索引与对象
  final RxInt currentTabIndex = 0.obs;
  final Rxn<MSXQuotaItemModel> currentTab = Rxn<MSXQuotaItemModel>();

  late StreamSubscription<MSXCurrencyEvent> _currencyEventSubscription;

  final bool isPopup;

  late MSXSharedSpotTickersMap _shared;

  MSXSpotQuotaPageController({
    this.isPopup = false,
    MSXQuotaRepo? quotaRepository,
    MSXSpotPlateRepository? plateRepository,
    MSXTickersRepo? tickersRepository,
  })  : _quotaRepository = quotaRepository ?? MSXQuotaRepo(),
        _spotPlateRepository = plateRepository ?? MSXSpotPlateRepository(),
        _tickersRepositoryOverride = tickersRepository;

  @override
  void onInit() {
    super.onInit();
    _shared = Get.isRegistered<MSXSharedSpotTickersMap>()
        ? Get.find<MSXSharedSpotTickersMap>()
        : Get.put(MSXSharedSpotTickersMap(), permanent: true);
    _currencyEventSubscription =
        eventBus.on<MSXCurrencyEvent>().listen((event) async {
      try {
        spotApiLog('[MSXSpotQuotaPage] 法币单位改变 刷新数据');
        convertCoinUnit.value = await _quotaRepository.obtainConvertCoinUnit();
      } catch (e, s) {
        spotError('[MSXSpotQuotaPage] 获取折合币种单位失败', error: e, stackTrace: s);
      }
    });
  }

  @override
  void onReady() {
    super.onReady();
    _initRepositories();
  }

  @override
  void onClose() {
    stopWsFollow();
    _currencyEventSubscription.cancel();
    super.onClose();
  }

  /// 初始化Repository
  void _initRepositories() {
    _tickersRepository =
        _tickersRepositoryOverride ?? MSXSpotTickersRepos(delegate: this);
  }

  Future<void> loadInitialData(BuildContext context) async {
    return await MSXSentryHomePerformance.observePageData(
        'market_crypto_directory', () => _sentryLoadInitialData(context),
        pages: {'/main/market'});
  }

  Future<void> _sentryLoadInitialData(BuildContext context) async {
    try {
      // Tab 文案依赖 context，在异步请求前生成，避免请求返回后使用失效的 context。
      final List<MSXQuotaItemModel> tabList = _quotaRepository.obtainQuotaTabList(
        context,
        bizType: MSXBizType.spot,
        isPopup: isPopup,
      );
      isInitialDataLoaded.value = false;
      spotLog('[MSXSpotQuotaPage] 开始加载数据...');
      // 保护：获取折合币种单位失败不影响后续流程
      try {
        convertCoinUnit.value = await _quotaRepository.obtainConvertCoinUnit();
      } catch (e, s) {
        spotError('[MSXSpotQuotaPage] 获取折合币种单位失败', error: e, stackTrace: s);
      }

      // 保护：板块列表请求失败时使用空列表，保证基础tab正常显示
      List<CexSpotPlate>? plateList;
      try {
        plateList = await _spotPlateRepository.getSpotPlateList();
      } catch (e, s) {
        spotError('[MSXSpotQuotaPage] 获取板块列表失败，使用空列表', error: e, stackTrace: s);
        plateList = const [];
      }
      spotApiLog('[MSXSpotQuotaPage] plateList 加载完成，数量: ${plateList.length}');
      spotApiLog(
          '[MSXSpotQuotaPage] A plateList: ${plateList.map((e) => e.plate).toList()}');

      spotApiLog('[MSXSpotQuotaPage] tabList 初始数量: ${tabList.length}');
      spotApiLog(
          '[MSXSpotQuotaPage] A tabList: ${tabList.map((e) => e.name).toList()}');

      for (var element in plateList) {
        if (element.plateCode == 'new_list') {
          tabList.add(MSXQuotaItemModel(
              name: element.plate,
              id: MSXQuotaItemIdEnum.newest.value,
              plateCode: element.plateCode));
        } else {
          final List<MSXQuotaItemModel> subPlates = element.subPlates
                  ?.map<MSXQuotaItemModel>((e) => MSXQuotaItemModel(
                        name: e.plate,
                        id: e.id.toString(),
                        plateCode: e.plateCode,
                      ))
                  .toList(growable: false) ??
              const <MSXQuotaItemModel>[];
          tabList.add(MSXQuotaItemModel(
              name: element.plate,
              id: element.id.toString(),
              plateCode: element.plateCode,
              subplates: subPlates));
        }
      }

      tabs.clear();
      tabs.addAll(tabList);
      spotApiLog('[MSXSpotQuotaPage] tabs 最终数量: ${tabs.length}');
      spotApiLog(
          '[MSXSpotQuotaPage] A tabs: ${tabs.map((e) => e.name).toList()}');

      // 加载完成后延时开始WebSocket订阅，避免首屏卡顿
      Future.delayed(const Duration(milliseconds: 300), () {
        if (isClosed) return;
        startWsFollow();
        spotApiLog(
            '[MSXSpotQuotaPage] loadInitialData startWsFollow 1: ${isWsSubscribed.value}');
      });
      isInitialDataLoaded.value = true;
    } catch (e, s) {
      spotError('Error loading initial data', error: e, stackTrace: s);
    }
  }

  /// 开始WebSocket订阅
  void startWsFollow() {
    // 向前兼容：作为串行请求的包装器
    requestWsFollow(true);
  }

  /// 停止WebSocket订阅
  void stopWsFollow() {
    // 向前兼容：作为串行请求的包装器
    requestWsFollow(false);
  }

  /// 串行请求 WS 订阅状态，确保按请求顺序生效（最后一次请求赢）
  Future<void> requestWsFollow(bool enable) {
    _wsDesired = enable;
    final int currentSeq = ++_wsRequestSeq;
    _wsOpChain = _wsOpChain.then((_) async {
      // 只处理“最后一次”请求
      if (currentSeq != _wsRequestSeq) return;
      try {
        if (_wsDesired && !isWsSubscribed.value) {
          _tickersRepository.startTickerFollow();
          isWsSubscribed.value = true;
        } else if (!_wsDesired && isWsSubscribed.value) {
          _tickersRepository.stopTickerFollow();
          isWsSubscribed.value = false;
        }
      } catch (e) {
        spotError('[MSXSpotQuotaPage] WS订阅切换异常', error: e);
      }
    });
    return _wsOpChain;
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    if (data.isEmpty) {
      return;
    }

    try {
      // 将List数据转换为Map，key为symbol
      final Map<String, MSXTickerModel> newData = {};
      for (final ticker in data) {
        if (ticker.symbol == null) {
          continue;
        }
        // 页面列表和 WS 可能返回不同大小写或分隔符，统一 key 后才能被
        // 各个行情列表 controller 稳定匹配并触发对应行刷新。
        final symbol = ticker.symbol!.replaceAll('-', '_').toLowerCase();
        newData[symbol] = ticker;
      }

      if (kDebugMode && MSXSpotDebug.btcTicker) {
        final btcTicker = newData['btc_usdt'];
        spotWsLog(
            '[MSXSpotQuotaPage] WS BTC ticker: close=${btcTicker?.close ?? '--'}, changeRate=${btcTicker?.changeRate ?? '--'}');
      }

      if (newData.isNotEmpty) {
        // 记录更新前的Map大小
        final beforeSize = _shared.tickersDataMapShared.length;

        // 合并为新 Map，一次性 assignAll，减少刷新次数
        final Map<String, MSXTickerModel> merged =
            Map<String, MSXTickerModel>.from(_shared.tickersDataMapShared);
        merged.addAll(newData);
        _shared.tickersDataMapShared.assignAll(merged);

        spotWsLog(
            '[MSXSpotQuotaPage] WS batch tickersDataMap size: ${_shared.tickersDataMapShared.length} isPopup: $isPopup');

        final afterSize = _shared.tickersDataMapShared.length;
        spotWsLog(
            '[MSXSpotQuotaPage] WS入库 count:${data.length}, 有效:${newData.length}, MapSize: $beforeSize->$afterSize');
      }
    } catch (e, stackTrace) {
      spotError('[MSXSpotQuotaPage] WebSocket数据处理失败',
          error: e, stackTrace: stackTrace);
    }
  }

  @override
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    // 现货页面不处理期货数据
  }
}
