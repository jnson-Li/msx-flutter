import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_market/msx_module/msx_market_popup_tabs.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:get/get.dart';

/// RWA 现货行情页：板块来自现货板块接口，实时行情订阅 `tickers@rwa`。
class MSXRwaSpotQuotaPageController extends GetxController
    implements MSXTickersListener {
  MSXRwaSpotQuotaPageController({
    this.isPopup = false,
    MSXRwaSpotQuotaRepository? repository,
  }) : _repository = repository ?? MSXRwaSpotQuotaRepository();

  final bool isPopup;
  final MSXRwaSpotQuotaRepository _repository;

  final RxList<MSXQuotaItemModel> tabs = <MSXQuotaItemModel>[].obs;

  final RxInt currentTabIndex = 0.obs;

  /// 首屏板块加载完成前，生命周期不订阅行情，和现货页一致。
  final RxBool isInitialDataLoaded = false.obs;

  /// 行情快照刷新序号。时区或下拉刷新后通知各板块列表重读缓存。
  final RxInt marketRevision = 0.obs;

  /// `tickers@rwa` 推送。key 已按现货列表的币对格式归一化。
  final RxMap<String, MSXTickerModel> tickers = <String, MSXTickerModel>{}.obs;

  late final MSXTickersRepo _tickersRepository = MSXSpotTickersRepos(
    delegate: this,
    scope: msxRwaSpotTickersScope,
  );

  Worker? _zoneWorker;
  int _wsRequestSeq = 0;
  Future<void> _wsOpChain = Future.value();
  bool _wsDesired = false;
  bool _wsSubscribed = false;

  @override
  void onInit() {
    super.onInit();
    // 时区变化后开盘价和涨跌幅都要重算，和现货开盘价刷新时机一致。
    _zoneWorker = ever(timeZoneSettingController.timezoneRx, (_) {
      reloadMarket();
    });
    // 目录在后台校验后发生变化（版本更新）时，复用现有通道通知各板块列表重读。
    _repository.addDirectoryChangedListener(_onDirectoryChanged);
  }

  @override
  void onClose() {
    _zoneWorker?.dispose();
    _repository.removeDirectoryChangedListener(_onDirectoryChanged);
    stopWsFollow();
    super.onClose();
  }

  /// 后台版本校验发现目录变化。列表从仓库重读最新目录，板块和行情沿用现有快照。
  void _onDirectoryChanged() {
    if (isClosed) {
      return;
    }
    marketRevision.value++;
  }

  Future<void> loadInitialData({
    required String allTabName,
    bool force = false,
  }) async {
    try {
      isInitialDataLoaded.value = false;
      final plates = await _repository.getPlates(
        allTabName: allTabName,
        force: force,
      );
      // 弹层在板块前加自选，行情页仍只展示板块。
      tabs.assignAll(isPopup ? msxMarketPopupTabs(plates) : plates);
      if (force && !isClosed) {
        marketRevision.value++;
      }
    } catch (e, s) {
      logger.e('RWA现货板块加载失败', error: e, stackTrace: s);
      if (tabs.isEmpty) {
        final fallback = [
          MSXQuotaItemModel(
            name: allTabName,
            id: MSXQuotaItemIdEnum.all.value,
          ),
        ];
        tabs.assignAll(isPopup ? msxMarketPopupTabs(fallback) : fallback);
      }
    }
    // 板块到位后再订阅，避免首屏和生命周期抢先建立连接。
    Future.delayed(const Duration(milliseconds: 300), () {
      if (isClosed) {
        return;
      }
      startWsFollow();
    });
    isInitialDataLoaded.value = true;
  }

  /// 重新拉取交易对、板块、24h 和开盘价，并通知已经打开的列表。
  Future<void> reloadMarket() async {
    try {
      await _repository.load(force: true);
      if (!isClosed) {
        marketRevision.value++;
      }
    } catch (e, s) {
      logger.e('RWA现货行情刷新失败', error: e, stackTrace: s);
    }
  }

  void startWsFollow() {
    requestWsFollow(true);
  }

  void stopWsFollow() {
    requestWsFollow(false);
  }

  /// 串行切换 `tickers@rwa` 订阅，后一次请求覆盖前一次。
  Future<void> requestWsFollow(bool enable) {
    _wsDesired = enable;
    final currentSeq = ++_wsRequestSeq;
    _wsOpChain = _wsOpChain.then((_) async {
      if (currentSeq != _wsRequestSeq) {
        return;
      }
      try {
        if (_wsDesired && !_wsSubscribed) {
          _tickersRepository.startTickerFollow();
          _wsSubscribed = true;
        } else if (!_wsDesired && _wsSubscribed) {
          _tickersRepository.stopTickerFollow();
          _wsSubscribed = false;
        }
      } catch (e, s) {
        logger.e('RWA现货行情订阅切换失败', error: e, stackTrace: s);
      }
    });
    return _wsOpChain;
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    if (data.isEmpty || isClosed) {
      return;
    }
    final merged = Map<String, MSXTickerModel>.from(tickers);
    for (final ticker in data) {
      final symbol = msxRwaSpotSymbolKey(ticker.symbol);
      if (symbol.isEmpty) {
        continue;
      }
      merged[symbol] = ticker;
    }
    tickers.assignAll(merged);
  }

  @override
  void didReceiveFuturesTickersData(
    List<MSXTickerModel> data,
    MSXKlineMarketType type,
  ) {
    // 现货 tickers 通道不会走合约回调，RWA 现货列表只消费 didReceiveTickersData。
  }
}
