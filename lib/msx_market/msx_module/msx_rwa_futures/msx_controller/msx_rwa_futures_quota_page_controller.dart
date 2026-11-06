import 'dart:async';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:get/get.dart';

/// RWA 合约行情页：板块来自合约板块接口，实时行情订阅 `tickers@rwa`。
class MSXRwaFuturesQuotaPageController extends GetxController
    implements MSXTickersListener {
  MSXRwaFuturesQuotaPageController({
    this.isPopup = false,
    MSXRwaFuturesQuotaRepository? repository,
  }) : _repository = repository ?? MSXRwaFuturesQuotaRepository();

  final bool isPopup;
  final MSXRwaFuturesQuotaRepository _repository;

  final RxList<MSXQuotaItemModel> tabs = <MSXQuotaItemModel>[].obs;

  final RxInt currentTabIndex = 0.obs;

  /// 首屏板块加载完成前，生命周期不订阅行情，和合约页一致。
  final RxBool isInitialDataLoaded = false.obs;

  /// 行情快照刷新序号。下拉刷新后通知各板块列表重读缓存。
  final RxInt marketRevision = 0.obs;

  /// `tickers@rwa` 推送。key 已按合约列表的币对格式归一化。
  final RxMap<String, MSXTickerModel> tickers = <String, MSXTickerModel>{}.obs;

  late final MSXTickersRepo _tickersRepository = MSXFuturesTickersRepo(
    delegate: this,
    type: MSXKlineMarketType.uType,
    scope: msxRwaFuturesTickersScope,
  );

  int _configRequestSeq = 0;
  Timer? _initialFollowTimer;
  int _wsRequestSeq = 0;
  Future<void> _wsOpChain = Future.value();
  bool _wsDesired = false;
  bool _wsSubscribed = false;

  @override
  void onClose() {
    _configRequestSeq++;
    _initialFollowTimer?.cancel();
    stopWsFollow();
    super.onClose();
  }

  Future<void> loadInitialData({
    required String allTabName,
    bool force = false,
  }) async {
    if (isClosed) return;
    final sequence = ++_configRequestSeq;
    _initialFollowTimer?.cancel();
    var servedCached = false;
    try {
      isInitialDataLoaded.value = false;
      // 交易页已有目录时先给弹层「自选/全部」及可选币对，辅助资料后台补齐。
      // 无缓存仍走原来的骨架和失败兜底，不能把空目录伪装成加载成功。
      servedCached = isPopup && !force && tabs.isEmpty &&
          (_repository.peekSymbols(plateId: msxRwaFuturesAllPlateId)?.isNotEmpty ?? false);
      if (servedCached) {
        tabs.assignAll(msxRwaFuturesQuotaTabs(
          plates: const [], allTabName: allTabName, isPopup: true));
        startWsFollow();
      }
      final plates = await _repository.getPlates(
        allTabName: allTabName,
        force: force,
      );
      if (isClosed || sequence != _configRequestSeq) return;
      // 行情页是「全部」加一级板块；弹层顺序是自选、全部、一级板块。
      tabs.assignAll(
        msxRwaFuturesQuotaTabs(
          plates: plates,
          allTabName: allTabName,
          isPopup: isPopup,
        ),
      );
      if ((force || servedCached) && !isClosed) {
        marketRevision.value++;
      }
    } catch (e, s) {
      if (isClosed || sequence != _configRequestSeq) return;
      logger.e('RWA合约板块加载失败', error: e, stackTrace: s);
      if (tabs.isEmpty) {
        final fallback = [
          MSXQuotaItemModel(
            name: allTabName,
            id: msxRwaFuturesAllPlateId,
          ),
        ];
        tabs.assignAll(
          msxRwaFuturesQuotaTabs(
            plates: fallback,
            allTabName: allTabName,
            isPopup: isPopup,
          ),
        );
      }
    }
    // 板块到位后再订阅；仅最新请求可启动，关闭弹窗或重载时取消延迟任务。
    _initialFollowTimer = Timer(const Duration(milliseconds: 300), () {
      if (isClosed || sequence != _configRequestSeq) {
        return;
      }
      startWsFollow();
    });
    isInitialDataLoaded.value = true;
  }

  /// 重新拉取交易对、板块和 24 小时行情，并通知已经打开的列表。
  Future<void> reloadMarket() async {
    try {
      await _repository.load(force: true);
      if (!isClosed) {
        marketRevision.value++;
      }
    } catch (e, s) {
      logger.e('RWA合约行情刷新失败', error: e, stackTrace: s);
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
        logger.e('RWA合约行情订阅切换失败', error: e, stackTrace: s);
      }
    });
    return _wsOpChain;
  }

  @override
  void didReceiveFuturesTickersData(
    List<MSXTickerModel> data,
    MSXKlineMarketType type,
  ) {
    if (data.isEmpty || isClosed || type != MSXKlineMarketType.uType) {
      return;
    }
    final merged = Map<String, MSXTickerModel>.from(tickers);
    for (final ticker in data) {
      final symbol = msxRwaFuturesSymbolKey(ticker.symbol);
      if (symbol.isEmpty) {
        continue;
      }
      merged[symbol] = ticker;
    }
    tickers.assignAll(merged);
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    // 合约 tickers 通道不会走现货回调，RWA 合约列表只消费 didReceiveFuturesTickersData。
  }
}
