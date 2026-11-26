import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_shared_future_tickers_map.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_quota_tabs.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';

/// 现货行情页面Controller - 负责WebSocket数据管理和分发
class MSXFutureQuotaPageController extends GetxController
    implements MSXTickersListener {
  /// 行情类型，U本位
  final MSXKlineMarketType marketType = MSXKlineMarketType.uType;

  String get apiType => marketType.futuresMarketKey();

  /// 行情订阅。测试可注入；为空时订阅 U 本位合约 ticker。
  late final MSXTickersRepo _wsRepo;

  /// 板块和折合单位。测试可注入；为空时请求真实接口。
  final MSXFuturesQuotaRepo _apiRepo;

  /// 当前折合币种单位
  final Rx<String> convertCoinUnit = Rx<String>('');

  /// 板块配置数据
  final RxList<MSXQuotaItemModel> tabs = <MSXQuotaItemModel>[].obs;

  /// 用户是否在横向滑动
  final RxBool isUserHorizontalScrolling = false.obs;

  /// 最新的Ticker数据Map，key为symbol，供所有列表Controller选择性监听
  late MSXSharedFutureTickersMap _shared;

  /// 是否正在进行WebSocket订阅
  final RxBool isWsSubscribed = false.obs;
  int _wsRequestSeq = 0;
  Future<void> _wsOpChain = Future.value();
  bool _wsDesired = false;

  /// 当前选中的Tab索引与对象
  final RxInt currentTabIndex = 0.obs;
  final Rxn<MSXQuotaItemModel> currentTab = Rxn<MSXQuotaItemModel>();

  /// 法币单位变化监听，用于折合显示
  late StreamSubscription<MSXCurrencyEvent> _currencyEventSubscription;

  /// 是否作为弹窗使用
  final bool isPopup;

  /// 是否已完成初始数据加载
  bool isInitialDataLoaded = false;

  MSXFutureQuotaPageController({
    this.isPopup = false,
    MSXFuturesQuotaRepo? apiRepo,
    MSXTickersRepo? tickersRepository,
  }) : _apiRepo = apiRepo ?? MSXFuturesQuotaRepo() {
    _wsRepo = tickersRepository ??
        MSXFuturesTickersRepo(
          delegate: this,
          type: marketType,
        );
  }

  @override
  void onInit() {
    super.onInit();
    _shared = Get.isRegistered<MSXSharedFutureTickersMap>()
        ? Get.find<MSXSharedFutureTickersMap>()
        : Get.put(MSXSharedFutureTickersMap(), permanent: true);
    _currencyEventSubscription = eventBus.on<MSXCurrencyEvent>().listen(
      (event) async {
        try {
          futureApiLog('[FutureQuotaPage] isPopup:$isPopup 法币单位改变 刷新数据');
          convertCoinUnit.value = await _apiRepo.obtainConvertCoinUnit();
        } catch (e, s) {
          futureError('[FutureQuotaPage] isPopup:$isPopup 获取折合币种单位失败', error: e, stackTrace: s);
        }
      },
    );
  }

  @override
  void onClose() {
    stopWsFollow();
    _currencyEventSubscription.cancel();
    super.onClose();
  }

  Future<void> loadInitialData(BuildContext context) async {
    try {
      isInitialDataLoaded = false;
      futureLog('[FutureQuotaPage] isPopup:$isPopup 开始加载数据...');
      // 保护：获取折合币种单位失败不影响后续流程
      try {
        convertCoinUnit.value = await _apiRepo.obtainConvertCoinUnit();
      } catch (e, s) {
        futureError('[FutureQuotaPage] isPopup:$isPopup 获取折合币种单位失败', error: e, stackTrace: s);
      }

      // 保护：板块列表请求失败时使用空列表，保证基础tab正常显示
      List<CexFuturesPlate>? plateList;
      try {
        plateList = await _apiRepo.obtainPlateListV2(typeApi: apiType);
      } catch (e, s) {
        futureError('[FutureQuotaPage] isPopup:$isPopup 获取板块列表失败，使用空列表',
            error: e, stackTrace: s);
        plateList = const [];
      }
      futureApiLog(
          '[FutureQuotaPage] isPopup:$isPopup plateList 加载完成，数量: ${plateList?.length ?? 0}');
      futureApiLog(
          '[FutureQuotaPage] isPopup:$isPopup plateList: ${plateList?.map((e) => e.plate).toList()}');

      final allTab = MSXQuotaItemModel(
        i18nNameBuilder: (context) => context.l10n().all,
        id: MSXQuotaItemIdEnum.all.value,
      );
      // 行情页是「全部」加一级板块；弹层在前面再加「自选」。
      final List<MSXQuotaItemModel> tabList = buildMSXFuturesQuotaTabs(
        plates: plateList ?? const [],
        isPopup: isPopup,
        allTab: allTab,
        optionalTab: isPopup
            ? MSXQuotaItemModel(
                i18nNameBuilder: (context) => context.l10n().futures_favorites,
                id: MSXQuotaItemIdEnum.optional.value,
              )
            : null,
      );
      futureApiLog('[FutureQuotaPage] isPopup:$isPopup tabList 初始数量: ${tabList.length}');
      futureApiLog(
          '[FutureQuotaPage] isPopup:$isPopup tabList: ${tabList.map((e) {
            return e.name ?? e.id;
          }).toList()}');

      tabs.clear();
      tabs.addAll(tabList);
      futureApiLog('[FutureQuotaPage] isPopup:$isPopup tabs 最终数量: ${tabs.length}');
      futureApiLog(
          '[FutureQuotaPage] isPopup:$isPopup tabs: ${tabs.map((e) {
            return e.name ?? e.id;
          }).toList()}');

      // 加载完成后延时开始WebSocket订阅，避免首屏卡顿
      Future.delayed(const Duration(milliseconds: 300), () {
        if (isClosed) return;
        startWsFollow();
      });
      isInitialDataLoaded = true;
    } catch (e, s) {
      futureError('[FutureQuotaPage] isPopup:$isPopup Error loading initial data',
          error: e, stackTrace: s);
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
          _wsRepo.startTickerFollow();
          isWsSubscribed.value = true;
          futureWsLog('[FutureQuotaPage] isPopup:$isPopup WS订阅: started');
        } else if (!_wsDesired && isWsSubscribed.value) {
          _wsRepo.stopTickerFollow();
          isWsSubscribed.value = false;
          futureWsLog('[FutureQuotaPage] isPopup:$isPopup WS订阅: stopped');
        }
      } catch (e) {
        futureError('[FutureQuotaPage] isPopup:$isPopup WS订阅切换异常', error: e);
      }
    });
    return _wsOpChain;
  }

  @override
  void didReceiveFuturesTickersData(
    List<MSXTickerModel> data,
    MSXKlineMarketType type,
  ) {
    if (data.isEmpty || type != MSXKlineMarketType.uType) {
      return;
    }

    try {
      // 将List数据转换为Map，key为symbol
      final Map<String, MSXTickerModel> newData = {};
      for (final ticker in data) {
        if (ticker.symbol == null) {
          continue;
        }
        newData[ticker.symbol!] = ticker;
      }

      if (kDebugMode && MSXFutureDebug.btcTicker) {
        MSXTickerModel? btcTicker;
        for (final ticker in newData.values) {
          final symbol = (ticker.symbol ?? '')
              .replaceAll(RegExp(r'[-_]'), '')
              .toLowerCase();
          if (symbol == 'btcusdt') {
            btcTicker = ticker;
            break;
          }
        }
        futureWsLog(
            '[FutureQuotaPage] WS BTCUSDT ticker: close=${btcTicker?.close ?? '--'}, changeRate=${btcTicker?.changeRate ?? '--'}');
      }

      if (newData.isNotEmpty) {
        // 记录更新前的Map大小
        final beforeSize = _shared.tickersDataMapShared.length;

        // 合并为新 Map，一次性 assignAll，减少刷新次数
        final Map<String, MSXTickerModel> merged =
        Map<String, MSXTickerModel>.from(_shared.tickersDataMapShared);
        merged.addAll(newData);
        _shared.tickersDataMapShared.assignAll(merged);

        final afterSize = _shared.tickersDataMapShared.length;
        futureWsLog(
            '[FutureQuotaPage] isPopup:$isPopup WS入库 count:${data.length}, 有效:${newData.length}, MapSize: $beforeSize->$afterSize');
      }
    } catch (e) {
      futureWsLog('[FutureQuotaPage] isPopup:$isPopup WebSocket数据处理失败');
    }
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    // 合约页面，不处理现货数据
  }
}
