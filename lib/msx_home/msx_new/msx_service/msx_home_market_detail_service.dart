import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_leader_order_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_market_data_model.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager_v2.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'dart:async';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';

/// 市场币种详细信息服务
class MSXHomeMarketDetailService extends GetxController {
  late MSXSpotMarketConfigRepository _spotMarketConfigRepository;
  late MSXCurrencyConfigRepository _currencyConfigRepository;
  late MSXSpotRepository _spotRepository;

  // 合约相关仓库
  late MSXFuturesMarketConfigRepository _futuresMarketConfigRepository;
  late MSXFuturesRepository _futuresURepository; // U本位合约

  /// 当前 Spotlight 币种信息
  final Rx<MSXSpotlightDetailModel?> currentSpotlight = Rx<MSXSpotlightDetailModel?>(null);

  /// 当前 Upcoming 币种信息
  final Rx<MSXUpcomingDetailModel?> currentUpcoming = Rx<MSXUpcomingDetailModel?>(null);

  /// 是否正在加载
  final RxBool isLoading = false.obs;

  /// 错误信息
  final RxString errorMessage = ''.obs;

  /// WebSocket 连接状态
  final RxBool isWebSocketConnected = false.obs;

  /// 实时现货行情数据
  final RxMap<String, MSXTickerModel> _realTimeSpotTickers = <String, MSXTickerModel>{}.obs;

  /// 实时合约行情数据
  final RxMap<String, MSXFuturesTicker> _realTimeFuturesTickers = <String, MSXFuturesTicker>{}.obs;

  /// 正在监听的币种列表
  final Set<String> _listeningSymbols = <String>{};

  /// 自动刷新定时器
  Timer? _autoRefreshTimer;

  /// 自动刷新间隔（秒）
  final int _autoRefreshInterval = 30;

  /// 现货 WebSocket 监听器
  MSXHomeSpotPublicListener? _spotWebSocketListener;

  /// 合约 WebSocket 监听器
  MSXHomeFuturesListener? _futuresWebSocketListener;

  @override
  void onInit() {
    super.onInit();
    _initRepositories();
    // 延迟初始化 WebSocket，只有在真正需要时才建立连接
    // _initWebSocket();
    _startAutoRefresh();
  }

  /// 初始化
  void _initRepositories() {
    try {
      // 初始化现货相关仓库
      _spotMarketConfigRepository = MSXSpotMarketConfigRepository();
      _currencyConfigRepository = MSXCurrencyConfigRepository();
      _spotRepository = MSXSpotRepository();

      // 初始化合约相关仓库
      _futuresMarketConfigRepository = MSXFuturesMarketConfigRepository();
      _futuresURepository = MSXFuturesRepository(type: MSXKlineMarketType.uType); // U本位合约
    } catch (e) {
    }
  }

  /// 初始化 WebSocket
  void _initWebSocket() {
    try {
      // 如果已经初始化过，直接返回
      if (isWebSocketConnected.value) {
        return;
      }

      // 如果监听器已经设置，直接返回
      if (_spotWebSocketListener != null && _futuresWebSocketListener != null) {
        return;
      }

      // 防止重复初始化
      if (_isInitializing) {
        return;
      }

      _isInitializing = true;

      // 监听 WebSocket 连接状态
      _setupWebSocketListeners();

      // WebSocket 连接由 JCWebSocket 服务自动管理，不需要手动启动
    } catch (e) {
    } finally {
      _isInitializing = false;
    }
  }

  /// 设置 WebSocket 监听器
  void _setupWebSocketListeners() {
    // 检查是否已经设置了所有监听器
    if (_spotWebSocketListener != null && _futuresWebSocketListener != null) {
      return;
    }

    // 设置现货监听器
    if (_spotWebSocketListener == null) {
      _spotWebSocketListener = MSXHomeSpotPublicListener();
      SpotPublicWsManager().addListener(_spotWebSocketListener!);
    }

    // 设置合约监听器
    if (_futuresWebSocketListener == null) {
      _futuresWebSocketListener = MSXHomeFuturesListener();
      FuturesWsManager.manager.addListener(_futuresWebSocketListener!);
    }

  }

  /// 安排重连
  void _scheduleReconnect() {
    if (_isReconnecting || _reconnectAttempts >= _maxReconnectAttempts) return;

    _isReconnecting = true;
    _reconnectAttempts++;

    // 简化重连策略：固定延迟5秒、10秒、15秒
    final delaySeconds = 5 * _reconnectAttempts;


    Future.delayed(Duration(seconds: delaySeconds), () {
      _isReconnecting = false;
      if (!isWebSocketConnected.value && _shouldAttemptReconnect()) {
        _tryReconnect();
      }
    });
  }

  /// 判断是否应该尝试重连
  bool _shouldAttemptReconnect() {
    // 如果页面不可见，不重连
    if (!_isPageVisible) return false;

    return true;
  }

  /// 尝试重连
  void _tryReconnect() {
    try {

      if (isWebSocketConnected.value) {
        _resubscribeSymbols();
        _resetReconnectState();
      }
    } catch (e) {
      if (_reconnectAttempts < _maxReconnectAttempts) {
        _scheduleReconnect();
      } else {
        _resetReconnectState();
      }
    }
  }

  /// 判断市场类型
  MSXKlineMarketType _getMarketType(String symbol) {
    // 首先检查是否是合约市场
    if (_futuresMarketConfigRepository.isContract(symbol: symbol)) {
      // 检查是否是U本位合约
      final uConfig = _futuresMarketConfigRepository.getFuturesMarketConfig(
        symbol: symbol,
        isUFutures: true
      );
      if (uConfig != null) {
        return MSXKlineMarketType.uType;
      }

      // 检查是否是币本位合约
      final cConfig = _futuresMarketConfigRepository.getFuturesMarketConfig(
        symbol: symbol,
        isUFutures: false
      );
      if (cConfig != null) {
        return MSXKlineMarketType.cType;
      }
    }

    // 默认为现货市场
    return MSXKlineMarketType.spot;
  }

  /// 将FuturesTicker转换为TickerModel（用于兼容现有数据模型）
  MSXTickerModel? _convertFuturesTickerToTickerModel(MSXFuturesTicker futuresTicker) {
    try {
      return MSXTickerModel(
        symbol: futuresTicker.symbol,
        changeRate: futuresTicker.changeRate,
        open: futuresTicker.open,
        low: futuresTicker.low,
        high: futuresTicker.high,
        close: futuresTicker.close,
        quantity: futuresTicker.quantity,
        volume: futuresTicker.volume,
      );
    } catch (e) {
      return null;
    }
  }

  /// 获取ticker数据（统一接口）
  Future<dynamic> getTickerData(String symbol) async {
    final marketType = _getMarketType(symbol);

    switch (marketType) {
      case MSXKlineMarketType.spot:
        return await getRealTimeSpotTicker(symbol);
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.cType:
        return await getRealTimeFuturesTicker(symbol);
      default:
        return null;
    }
  }

  /// 获取现货实时ticker
  Future<MSXTickerModel?> getRealTimeSpotTicker(String symbol) async {
    try {
      final ticker = await _spotRepository.symbolTicker(symbol: symbol);
      if (ticker != null) {
        _realTimeSpotTickers[symbol] = ticker;
      }
      return ticker;
    } catch (e) {
      return null;
    }
  }

  /// 获取合约实时ticker
  Future<MSXFuturesTicker?> getRealTimeFuturesTicker(String symbol) async {
    try {
      final ticker = await _futuresURepository.ticker(symbol: symbol);
      if (ticker != null) {
        _realTimeFuturesTickers[symbol] = ticker;
      }
      return ticker;
    } catch (e) {
      return null;
    }
  }

  /// 获取实时ticker（统一接口）
  dynamic getRealTimeTicker(String symbol) {
    final marketType = _getMarketType(symbol);

    switch (marketType) {
      case MSXKlineMarketType.spot:
        return _realTimeSpotTickers[symbol];
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.cType:
        return _realTimeFuturesTickers[symbol];
      default:
        return null;
    }
  }

  /// 更新现货实时ticker
  void updateRealTimeSpotTicker(String symbol, MSXTickerModel ticker) {
    _realTimeSpotTickers[symbol] = ticker;
    _updateCurrentSpotlightTicker(symbol, ticker);
  }

  /// 更新合约实时ticker
  void updateRealTimeFuturesTicker(String symbol, MSXFuturesTicker ticker) {
    _realTimeFuturesTickers[symbol] = ticker;
    // 将合约ticker转换为TickerModel以兼容现有逻辑
    final convertedTicker = _convertFuturesTickerToTickerModel(ticker);
    if (convertedTicker != null) {
      _updateCurrentSpotlightTicker(symbol, convertedTicker);
    }
  }

  /// 更新实时ticker（统一接口）
  void updateRealTimeTicker(String symbol, dynamic ticker) {
    if (ticker is MSXTickerModel) {
      updateRealTimeSpotTicker(symbol, ticker);
    } else if (ticker is MSXFuturesTicker) {
      updateRealTimeFuturesTicker(symbol, ticker);
    }
  }

  /// 更新当前Spotlight的ticker数据
  void _updateCurrentSpotlightTicker(String symbol, MSXTickerModel ticker) {
    final currentSpotlightValue = currentSpotlight.value;
    if (currentSpotlightValue?.spotlight.symbol == symbol) {
      if (currentSpotlightValue != null) {
        currentSpotlight.value = currentSpotlightValue.copyWith(ticker: ticker);
      }
    }
  }

  /// 清理资源
  @override
  void dispose() {
    // 停止自动刷新
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;

    // 清理监听器
    if (_spotWebSocketListener != null) {
      try {
        SpotPublicWsManager().removeListener(_spotWebSocketListener!);
        _spotWebSocketListener = null;
      } catch (e) {
      }
    }

    if (_futuresWebSocketListener != null) {
      try {
        FuturesWsManager.manager.removeListener(_futuresWebSocketListener!);
        _futuresWebSocketListener = null;
      } catch (e) {
      }
    }


    // 重置所有状态
    _resetReconnectState();
    _isInitializing = false;

    super.dispose();
  }

  /// 防止重复初始化的标志
  bool _isInitializing = false;

  /// 防止重复重连的标志
  bool _isReconnecting = false;

  /// 重连尝试次数，用于指数退避
  int _reconnectAttempts = 0;

  /// 最大重连尝试次数
  static const int _maxReconnectAttempts = 3;

  /// 重置重连状态
  void _resetReconnectState() {
    _reconnectAttempts = 0;
    _isReconnecting = false;
  }

  /// 重新订阅币种
  void _resubscribeSymbols() {
    // 只有当页面可见且 Spotlight 显示时才重新订阅
    if (!_isPageVisible || !_isSpotlightVisible) {
      return;
    }

    if (_listeningSymbols.isNotEmpty) {
      for (final symbol in _listeningSymbols) {
        _subscribeSymbol(symbol);
      }
    }
  }

  /// 加载 Spotlight 币种详细信息
  Future<void> loadSpotlightDetail(MSXSpotlightModel spotlight) async {
          final symbol = spotlight.symbol;
          final tradeType = spotlight.tradeType;
      if (symbol == null || symbol.isEmpty) {
        return;
      }

      try {
        // 检查交易对是否变化，如果变化则清理旧数据
        final currentDetail = currentSpotlight.value;
        final currentSymbol = currentDetail?.spotlight.symbol;

        if (currentSymbol != null && currentSymbol != symbol) {
          // 停止旧交易对的 WebSocket 监听
          stopTickerFollow(currentSymbol);
          // 清理旧的详细信息
          currentSpotlight.value = null;
        }

        isLoading.value = true;
        errorMessage.value = '';

      if (!isWebSocketConnected.value && _spotWebSocketListener == null) {
        _initWebSocket();
      }

      // 1. 获取市场配置（仅用于获取基础信息，不依赖其币种字段）
      final marketConfig = _spotMarketConfigRepository.getSpotMarketConfig(
        symbol: symbol,
      );

      // 2. 直接从 symbol 解析币种，避免依赖市场配置
      String? baseCurrency;
      String? quoteCurrency;
      final parts = symbol.split('_');
      if (parts.length >= 2) {
        baseCurrency = parts[0];
        quoteCurrency = parts[1];
      } else {
        // 如果解析失败，尝试从市场配置获取（作为 fallback）
        if (marketConfig != null) {
          baseCurrency = marketConfig.baseCurrency;
          quoteCurrency = marketConfig.quoteCurrency;
        }
      }

      // 3. 直接获取币种配置，优先使用币种名称
      String? baseLogo;
      String? baseName;
      String? quoteLogo;
      String? quoteName;

      if (baseCurrency != null) {
        // 尝试多种方式获取币种配置
        var baseConfig = _currencyConfigRepository.getCurrencyConfig(currency: baseCurrency);

        // 如果通过币种名称获取失败，尝试通过币种ID获取
        if (baseConfig == null && marketConfig?.baseCurrencyId != null) {
          baseConfig = _currencyConfigRepository.getCurrencyConfigById(currencyId: marketConfig!.baseCurrencyId!);
        }

        // 如果仍然获取失败，尝试从 MSXAPI 强制刷新币种配置
        if (baseConfig == null) {
          try {
            final apiConfigs = await _currencyConfigRepository.getCurrencyConfigFromApi();
            for (var element in apiConfigs) {
              final coin = element.currency?.toLowerCase();
              if (coin == baseCurrency.toLowerCase()) {
                baseConfig = element;
                break;
              }
            }
          } catch (e) {
          }
        }

        baseLogo = baseConfig?.logo;
        baseName = baseConfig?.displayName ?? baseCurrency.toUpperCase();
      }

      if (quoteCurrency != null) {
        // 尝试多种方式获取币种配置
        var quoteConfig = _currencyConfigRepository.getCurrencyConfig(currency: quoteCurrency);

        // 如果通过币种名称获取失败，尝试通过币种ID获取
        if (quoteConfig == null && marketConfig?.quoteCurrencyId != null) {
          quoteConfig = _currencyConfigRepository.getCurrencyConfigById(currencyId: marketConfig!.quoteCurrencyId!);
        }

        // 如果仍然获取失败，尝试从 MSXAPI 强制刷新币种配置
        if (quoteConfig == null) {
          try {
            final apiConfigs = await _currencyConfigRepository.getCurrencyConfigFromApi();
            for (var element in apiConfigs) {
              final coin = element.currency?.toLowerCase();
              if (coin == quoteCurrency.toLowerCase()) {
                quoteConfig = element;
                break;
              }
            }
          } catch (e) {
          }
        }

        quoteLogo = quoteConfig?.logo;
        quoteName = quoteConfig?.displayName ?? quoteCurrency.toUpperCase();
      }

      // 4. 获取实时行情数据（自动判断市场类型）
      MSXTickerModel? ticker;
      try {
        final tickerData = await getTickerData(symbol);

        if (tickerData is MSXTickerModel) {
          ticker = tickerData;
        } else if (tickerData is MSXFuturesTicker) {
          // 将合约ticker转换为TickerModel以兼容现有数据模型
          ticker = _convertFuturesTickerToTickerModel(tickerData);
        }

        // 缓存行情数据
        if (ticker != null) {
          updateRealTimeTicker(symbol, tickerData);
        }
      } catch (e) {
      }

      // 5. 构建详细信息模型
      final detailModel = MSXSpotlightDetailModel(
        spotlight: spotlight,
        marketConfig: marketConfig,
        baseCurrency: baseCurrency,
        quoteCurrency: quoteCurrency,
        baseLogo: baseLogo,
        baseName: baseName,
        quoteLogo: quoteLogo,
        quoteName: quoteName,
        ticker: ticker,
      );

      currentSpotlight.value = detailModel;
      // 6. 根据页面和 Spotlight 显示状态决定是否开始实时行情监听
      if (_isPageVisible && _isSpotlightVisible) {
        startTickerFollow(symbol);
      }

    } catch (e) {
      errorMessage.value = '加载失败: $e';
    } finally {
      isLoading.value = false;
    }
  }

  /// 加载 Upcoming 币种详细信息
  Future<void> loadUpcomingDetail(MSXUpcomingModel upcoming) async {
    final symbol = upcoming.symbol;
    if (symbol == null || symbol.isEmpty) {
      return;
    }

    try {
      isLoading.value = true;
      errorMessage.value = '';

      // 确保 WebSocket 已初始化（延迟初始化）
      // 只有在真正需要时才初始化，避免重复初始化
      if (!isWebSocketConnected.value && _spotWebSocketListener == null && _futuresWebSocketListener == null) {
        _initWebSocket();
      }

      // 1. 获取市场配置（仅用于获取基础信息，不依赖其币种字段）
      final marketConfig = _spotMarketConfigRepository.getSpotMarketConfig(
        symbol: symbol,
      );

      // 2. 直接从 symbol 解析币种，避免依赖市场配置
      String? baseCurrency;
      String? quoteCurrency;
      final parts = symbol.split('_');
      if (parts.length >= 2) {
        baseCurrency = parts[0];
        quoteCurrency = parts[1];
      } else {
        // 如果解析失败，尝试从市场配置获取（作为 fallback）
        if (marketConfig != null) {
          baseCurrency = marketConfig.baseCurrency;
          quoteCurrency = marketConfig.quoteCurrency;
        }
      }

      // 3. 直接获取币种配置，优先使用币种名称
      String? baseLogo;
      String? baseName;
      String? quoteLogo;
      String? quoteName;

      if (baseCurrency != null) {
        // 尝试多种方式获取币种配置，与 Spotlight 保持一致
        var baseConfig = _currencyConfigRepository.getCurrencyConfig(currency: baseCurrency);

        // 如果通过币种名称获取失败，尝试通过币种ID获取
        if (baseConfig == null && marketConfig?.baseCurrencyId != null) {
          baseConfig = _currencyConfigRepository.getCurrencyConfigById(currencyId: marketConfig!.baseCurrencyId!);
        }

        // 如果仍然获取失败，尝试从 MSXAPI 强制刷新币种配置
        if (baseConfig == null) {
          try {
            final apiConfigs = await _currencyConfigRepository.getCurrencyConfigFromApi();
            for (var element in apiConfigs) {
              final coin = element.currency?.toLowerCase();
              if (coin == baseCurrency.toLowerCase()) {
                baseConfig = element;
                break;
              }
            }
          } catch (e) {
          }
        }

        baseLogo = baseConfig?.logo;
        baseName = baseConfig?.displayName ?? baseCurrency.toUpperCase();
      }

      if (quoteCurrency != null) {
        // 尝试多种方式获取币种配置，与 Spotlight 保持一致
        var quoteConfig = _currencyConfigRepository.getCurrencyConfig(currency: quoteCurrency);

        // 如果通过币种名称获取失败，尝试通过币种ID获取
        if (quoteConfig == null && marketConfig?.quoteCurrencyId != null) {
          quoteConfig = _currencyConfigRepository.getCurrencyConfigById(currencyId: marketConfig!.quoteCurrencyId!);
        }

        // 如果仍然获取失败，尝试从 MSXAPI 强制刷新币种配置
        if (quoteConfig == null) {
          try {
            final apiConfigs = await _currencyConfigRepository.getCurrencyConfigFromApi();
            for (var element in apiConfigs) {
              final coin = element.currency?.toLowerCase();
              if (coin == quoteCurrency.toLowerCase()) {
                quoteConfig = element;
                break;
              }
            }
          } catch (e) {
          }
        }

        quoteLogo = quoteConfig?.logo;
        quoteName = quoteConfig?.displayName ?? quoteCurrency.toUpperCase();
      }

      // 4. 构建详细信息模型（Upcoming 没有实时行情数据）
      final detailModel = MSXUpcomingDetailModel(
        upcoming: upcoming,
        marketConfig: marketConfig,
        baseCurrency: baseCurrency,
        quoteCurrency: quoteCurrency,
        baseLogo: baseLogo,
        baseName: baseName,
        quoteLogo: quoteLogo,
        quoteName: quoteName,
      );

      currentUpcoming.value = detailModel;
    } catch (e) {
      errorMessage.value = '加载失败: $e';
    } finally {
      isLoading.value = false;
    }
  }

  /// 刷新 Spotlight 行情数据
  Future<void> refreshSpotlightTickerData() async {
    final spotlight = currentSpotlight.value;
    final symbol = spotlight?.spotlight.symbol;
    final tradeType = spotlight?.spotlight.tradeType;

    // 安全检查：确保 symbol 不为空
    if (symbol == null || symbol.isEmpty) {
      return;
    }

    try {
      final tickerData = await getTickerData(symbol);

      if (tickerData != null && currentSpotlight.value != null) {
        final currentValue = currentSpotlight.value;
        if (currentValue != null) {
          MSXTickerModel? ticker;

          if (tickerData is MSXTickerModel) {
            ticker = tickerData;
          } else if (tickerData is MSXFuturesTicker) {
            ticker = _convertFuturesTickerToTickerModel(tickerData);
          }

          if (ticker != null) {
            currentSpotlight.value = currentValue.copyWith(ticker: ticker);
            updateRealTimeTicker(symbol, tickerData);
          }
        }
      }
    } catch (e) {
    }
  }

  /// 开始实时行情监听
  void startTickerFollow(String symbol) {
    if (_listeningSymbols.contains(symbol)) {
      return;
    }

    try {
      // 只有当页面可见且 Spotlight 显示时才订阅
      if (_isPageVisible && _isSpotlightVisible && _listeningSymbols.length < _maxConcurrentSymbols) {
        _subscribeSymbol(symbol);
        _listeningSymbols.add(symbol);
      } else {
      }
    } catch (e) {
    }
  }

  /// 最大同时监听的币种数量
  static const int _maxConcurrentSymbols = 5;

  /// 订阅单个币种行情
  void _subscribeSymbol(String symbol) {
    try {
      // 根据市场类型选择正确的 WebSocket 管理器和主题
      final marketType = _getMarketType(symbol);

      if (marketType == MSXKlineMarketType.uType || marketType == MSXKlineMarketType.cType) {
        // 订阅合约单个币种行情
        FuturesWsManager.manager.addChannel(
          FuturesTopic(FuturesEvent.ticker, args: [symbol]),
        );
      } else {
        // 订阅现货单个币种行情
        SpotPublicWsManager().addChannel(
          SpotPublicTopic(SpotPublicEvent.ticker, args: [symbol]),
        );
      }
    } catch (e) {
    }
  }

  /// 停止实时行情监听
  void stopTickerFollow([String? symbol]) {
    if (symbol != null) {
      _unsubscribeSymbol(symbol);
      _listeningSymbols.remove(symbol);
    } else {
      // 停止所有监听
      for (final symbol in _listeningSymbols) {
        _unsubscribeSymbol(symbol);
      }
      _listeningSymbols.clear();
    }
  }

  /// 取消订阅单个币种行情
  void _unsubscribeSymbol(String symbol) {
    try {
      // 根据市场类型选择正确的 WebSocket 管理器和主题
      final marketType = _getMarketType(symbol);

      if (marketType == MSXKlineMarketType.uType || marketType == MSXKlineMarketType.cType) {
        // 取消订阅合约单个币种行情
        FuturesWsManager.manager.removeChannel(
          FuturesTopic(FuturesEvent.ticker, args: [symbol]),
        );
      } else {
        // 取消订阅现货单个币种行情
        SpotPublicWsManager().removeChannel(
          SpotPublicTopic(SpotPublicEvent.ticker, args: [symbol]),
        );
      }
    } catch (e) {
    }
  }

  /// 启动自动刷新定时器
  void _startAutoRefresh() {
    final timer = _autoRefreshTimer;
    if (timer != null) {
      timer.cancel();
    }

    // 只在页面可见且用户活跃时运行
    _autoRefreshTimer = Timer.periodic(Duration(seconds: _autoRefreshInterval), (timer) {
      // 检查是否应该刷新
      if (_shouldAutoRefresh()) {
        refreshSpotlightTickerData();
      }
    });
  }

  /// 判断是否应该自动刷新
  bool _shouldAutoRefresh() {
    // 如果页面不可见，不刷新
    if (!_isPageVisible) return false;

    // 如果 Spotlight 不显示，不刷新
    if (!_isSpotlightVisible) return false;

    return true;
  }

  /// 页面可见状态
  bool _isPageVisible = false;

  /// Spotlight 是否显示
  bool _isSpotlightVisible = false;

  /// 设置页面可见状态
  void setPageVisible(bool visible) {
    final wasVisible = _isPageVisible;
    _isPageVisible = visible;

    // 如果页面可见性变化，更新推送状态
    if (wasVisible != visible) {
      _updateSpotlightPushState();
    }
  }

  /// 设置 Spotlight 显示状态
  void setSpotlightVisible(bool visible) {
    final wasVisible = _isSpotlightVisible;
    _isSpotlightVisible = visible;

    // 如果 Spotlight 显示状态变化，更新推送状态
    if (wasVisible != visible) {
      _updateSpotlightPushState();
    }
  }

  /// 更新 Spotlight 推送状态
  /// 只有当页面可见且 Spotlight 显示时才推送
  void _updateSpotlightPushState() {
    final shouldPush = _isPageVisible && _isSpotlightVisible;

    if (shouldPush) {
      // 恢复推送
      _resumeSpotlightPush();
    } else {
      // 暂停推送
      _pauseSpotlightPush();
    }
  }

  /// 暂停 Spotlight 推送
  void _pauseSpotlightPush() {
    // 暂停自动刷新
    _autoRefreshTimer?.cancel();

    // 停止 Spotlight 的 WebSocket 订阅
    final spotlight = currentSpotlight.value;
    if (spotlight != null) {
      final symbol = spotlight.spotlight.symbol;
      if (symbol != null && symbol.isNotEmpty) {
        stopTickerFollow(symbol);
      }
    }
  }

  /// 恢复 Spotlight 推送
  void _resumeSpotlightPush() {
    // 恢复自动刷新
    _startAutoRefresh();

    // 恢复 Spotlight 的 WebSocket 订阅
    final spotlight = currentSpotlight.value;
    if (spotlight != null) {
      final symbol = spotlight.spotlight.symbol;
      if (symbol != null && symbol.isNotEmpty) {
        startTickerFollow(symbol);
      }
    }
  }

  /// 暂停监听以节省资源（已废弃，使用 _pauseSpotlightPush）
  @Deprecated('使用 _pauseSpotlightPush 替代')
  void _pauseListening() {
    _pauseSpotlightPush();
  }

  /// 恢复监听（已废弃，使用 _resumeSpotlightPush）
  @Deprecated('使用 _resumeSpotlightPush 替代')
  void _resumeListening() {
    _resumeSpotlightPush();
  }

  @override
  void onClose() {
    stopTickerFollow();
    if (_spotWebSocketListener != null) {
      SpotPublicWsManager().removeListener(_spotWebSocketListener!);
    }
    if (_futuresWebSocketListener != null) {
      FuturesWsManager.manager.removeListener(_futuresWebSocketListener!);
    }
    super.onClose();
  }
}

/// Spotlight 币种详细信息模型
class MSXSpotlightDetailModel {
  final MSXSpotlightModel spotlight;
  final dynamic marketConfig; // MSXSpotMarketConfig
  final String? baseCurrency;
  final String? quoteCurrency;
  final String? baseLogo;
  final String? baseName;
  final String? quoteLogo;
  final String? quoteName;
  final MSXTickerModel? ticker;

  const MSXSpotlightDetailModel({
    required this.spotlight,
    this.marketConfig,
    this.baseCurrency,
    this.quoteCurrency,
    this.baseLogo,
    this.baseName,
    this.quoteLogo,
    this.quoteName,
    this.ticker,
  });

  MSXSpotlightDetailModel copyWith({
    MSXSpotlightModel? spotlight,
    dynamic marketConfig,
    String? baseCurrency,
    String? quoteCurrency,
    String? baseLogo,
    String? baseName,
    String? quoteLogo,
    String? quoteName,
    MSXTickerModel? ticker,
  }) {
    return MSXSpotlightDetailModel(
      spotlight: spotlight ?? this.spotlight,
      marketConfig: marketConfig ?? this.marketConfig,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      baseLogo: baseLogo ?? this.baseLogo,
      baseName: baseName ?? this.baseName,
      quoteCurrency: quoteCurrency ?? this.quoteCurrency,
      quoteLogo: quoteLogo ?? this.quoteLogo,
      quoteName: quoteName ?? this.quoteName,
      ticker: ticker ?? this.ticker,
    );
  }

  /// 获取币种显示名称
  String get displayName {
    if (baseName != null && quoteName != null) {
      return '$baseName/$quoteName';
    }
    return spotlight.symbol?.toUpperCase() ?? 'Unknown';
  }

  /// 获取币种图标
  String? get logo {
    final result = baseLogo ?? quoteLogo;
    return result;
  }

  /// 获取当前价格
  String? get currentPrice => ticker?.close;

  /// 获取涨跌幅
  String? get changeRate => ticker?.changeRate;

  /// 获取涨跌幅数值
  double? get changeRateValue {
    final rate = ticker?.changeRate;
    if (rate == null) return null;
    return double.tryParse(rate.replaceAll('%', ''));
  }

  /// 判断是否上涨
  bool get isUp => (changeRateValue ?? 0) > 0;

  /// 判断是否下跌
  bool get isDown => (changeRateValue ?? 0) < 0;

  /// 获取24小时成交量
  String? get volume24h => ticker?.volume;

  /// 获取24小时最高价
  String? get high24h => ticker?.high;

  /// 获取24小时最低价
  String? get low24h => ticker?.low;

  @override
  String toString() {
    return 'MSXSpotlightDetailModel(symbol: ${spotlight.symbol}, price: $currentPrice, changeRate: $changeRate)';
  }
}

/// Upcoming 币种详细信息模型
class MSXUpcomingDetailModel {
  final MSXUpcomingModel upcoming;
  final dynamic marketConfig; // MSXSpotMarketConfig
  final String? baseCurrency;
  final String? quoteCurrency;
  final String? baseLogo;
  final String? baseName;
  final String? quoteLogo;
  final String? quoteName;

  const MSXUpcomingDetailModel({
    required this.upcoming,
    this.marketConfig,
    this.baseCurrency,
    this.quoteCurrency,
    this.baseLogo,
    this.baseName,
    this.quoteLogo,
    this.quoteName,
  });

  MSXUpcomingDetailModel copyWith({
    MSXUpcomingModel? upcoming,
    dynamic marketConfig,
    String? baseCurrency,
    String? quoteCurrency,
    String? baseLogo,
    String? baseName,
    String? quoteLogo,
    String? quoteName,
  }) {
    return MSXUpcomingDetailModel(
      upcoming: upcoming ?? this.upcoming,
      marketConfig: marketConfig ?? this.marketConfig,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      baseLogo: baseLogo ?? this.baseLogo,
      baseName: baseName ?? this.baseName,
      quoteCurrency: quoteCurrency ?? this.quoteCurrency,
      quoteLogo: quoteLogo ?? this.quoteLogo,
      quoteName: quoteName ?? this.quoteName,
    );
  }

  /// 获取币种显示名称
  String get displayName {
    if (baseName != null && quoteName != null) {
      return '$baseName/$quoteName';
    }
    return upcoming.symbol?.toUpperCase() ?? 'Unknown';
  }

  /// 获取币种图标
  String? get logo => baseLogo ?? quoteLogo;

  /// 获取上线时间
  DateTime? get startTime => upcoming.startDateTime;

  /// 获取距离上线的时间差
  Duration? get timeRemaining {
    final startTime = this.startTime;
    if (startTime == null) return null;
    final now = DateTime.now();
    if (now.isAfter(startTime)) return Duration.zero;
    return startTime.difference(now);
  }

  /// 判断是否即将上线
  bool get isUpcoming {
    final startTime = this.startTime;
    if (startTime == null) return false;
    return DateTime.now().isBefore(startTime);
  }

  /// 判断是否已经上线
  bool get isLaunched {
    final startTime = this.startTime;
    if (startTime == null) return true;
    return DateTime.now().isAfter(startTime);
  }

  @override
  String toString() {
    return 'MSXUpcomingDetailModel(symbol: ${upcoming.symbol}, startTime: $startTime)';
  }
}

/// 现货 WebSocket 监听器实现
class MSXHomeSpotPublicListener extends SpotPublicListener {
  @override
  void didReceiveTickerData(SpotPublicWsManager manager, MSXSpotTicker24h data, String symbol) {
    // 将 MSXSpotTicker24h 转换为 MSXTickerModel
    final ticker = data.toTickerModel();

    // 通知 MSXHomeMarketDetailService 更新数据
    final service = Get.find<MSXHomeMarketDetailService>();
    service.updateRealTimeSpotTicker(symbol, ticker);
  }

  @override
  void didReceiveTickersData(SpotPublicWsManager manager, List<MSXSpotTicker24h> list) {
    // 处理全市场行情数据
    for (final data in list) {
      final symbol = data.symbol;
      if (symbol != null && symbol.isNotEmpty) {
        final ticker = data.toTickerModel();
        final service = Get.find<MSXHomeMarketDetailService>();
        service.updateRealTimeSpotTicker(symbol, ticker);
      }
    }
  }

  @override
  void didReceiveKlineData(SpotPublicWsManager manager, MSXSpotKline data, String symbol, String interval, int timezone) {
    // K线数据暂时不需要处理
  }

  @override
  void didReceiveDepthData(SpotPublicWsManager manager, MSXSpotDepth data, String symbol, int levels) {
    // 深度数据暂时不需要处理
  }

  @override
  void didReceiveDepthUpdateData(SpotPublicWsManager manager, MSXSpotDepth data, String symbol) {
    // 增量深度数据暂时不需要处理
  }

  @override
  void didReceiveTradeData(SpotPublicWsManager manager, MSXSpotTrade data, String symbol) {
    // 成交数据暂时不需要处理
  }

  @override
  void didReceiveNetAssetData(SpotPublicWsManager manager, MSXEtfNetAsset data, String symbol) {
    // 净值数据暂时不需要处理
  }

  @override
  void didReceiveResponseData(WebSocketManager manager, int code, String message, String? id) {
    // 响应数据暂时不需要处理
  }

  @override
  void networkDidChanged(WebSocketManager manager, bool isConnected) {
    // 网络状态变化时更新连接状态，避免重复日志打印
    final service = Get.find<MSXHomeMarketDetailService>();
    if (service.isWebSocketConnected.value != isConnected) {
      service.isWebSocketConnected.value = isConnected;

      if (isConnected) {
        // 重新订阅之前监听的币种
        service._resubscribeSymbols();
      } else {
        // 连接断开时，启动重连机制
        service._scheduleReconnect();
      }
    }
  }
}

/// 合约 WebSocket 监听器实现，继承默认回调以兼容新增的可选行情事件。
class MSXHomeFuturesListener extends FuturesListener {

  /// 合约成交记录
  @override
  void didReceiveFuturesTradeData(FuturesWsManager manager, MSXFuturesTrade data, String symbol) {
  }

  /// 合约K线数据
  @override
  void didReceiveFuturesKlineData(FuturesWsManager manager, MSXFuturesKline data, String symbol, String interval, int timezone) {
  }

  /// 合约有限深度数据
  @override
  void didReceiveFuturesDepthData(FuturesWsManager manager, MSXFuturesDepth data, String symbol, int levels) {
  }

  /// 合约增量深度数据
  @override
  void didReceiveFuturesDepthUpdateData(FuturesWsManager manager, MSXFuturesDepthUpdate data, String symbol) {
  }

  /// 合约单个ticker数据
  @override
  void didReceiveFuturesTickerData(FuturesWsManager manager, MSXFuturesTicker data, String symbol) {
    try {
      final service = Get.find<MSXHomeMarketDetailService>();
      service.updateRealTimeFuturesTicker(symbol, data);
    } catch (e) {
    }
  }

  /// 合约所有ticker数据
  @override
  void didReceiveFuturesTickersData(FuturesWsManager manager, List<MSXFuturesTicker> list) {
    try {
      // 处理全市场合约行情数据
      final service = Get.find<MSXHomeMarketDetailService>();
      for (final data in list) {
        final symbol = data.symbol;
        if (symbol != null && symbol.isNotEmpty) {
          service.updateRealTimeFuturesTicker(symbol, data);
        }
      }
    } catch (e) {
    }
  }

  @override
  void didReceiveScopedFuturesTickersData(
    FuturesWsManager manager,
    List<MSXFuturesTicker> list,
    String scope,
  ) {
    // 首页只消费不带范围的普通合约 tickers，RWA 的 tickers@rwa 不写入这里。
  }

  /// 合约指数价格
  @override
  void didReceiveFuturesIndexPriceData(FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {
  }

  /// 合约标记价格
  @override
  void didReceiveFuturesMarkPriceData(FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {
  }

  /// 合约资金费率
  @override
  void didReceiveFuturesFundRateData(FuturesWsManager manager, MSXFuturesFundRate data, String symbol) {
  }

  // MARK: - 用户相关数据

  /// 用户余额
  @override
  void didReceiveFuturesUserBalanceData(FuturesWsManager manager, MSXFuturesBalance data) {
  }

  /// 用户仓位
  @override
  void didReceiveFuturesUserPositionData(FuturesWsManager manager, MSXFuturesPosition data) {
  }

  /// 用户成交
  @override
  void didReceiveFuturesUserTradeData(FuturesWsManager manager, MSXFuturesTradeOrder data) {
  }

  /// 用户订单
  @override
  void didReceiveFuturesUserOrderData(FuturesWsManager manager, MSXFuturesOrder data) {
  }

  /// 用户当前带单 (明细)
  @override
  void didReceiveFuturesUserLeaderOrderData(FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
  }

  /// 用户当前带单 (汇总)
  @override
  void didReceiveFuturesUserLeaderOrderSummaryData(FuturesWsManager manager, List<MSXFuturesLeaderOrderModel> list) {
  }

  /// 用户当前跟单 (明细)
  @override
  void didReceiveFuturesUserFollowOrderData(FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
  }

  /// 用户当前跟单 (汇总)
  @override
  void didReceiveFuturesUserFollowOrderSummaryData(FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
  }

  /// 用户消息
  @override
  void didReceiveFuturesUserNotifyData(FuturesWsManager manager, MSXFuturesNotify data) {
  }

  /// 用户计划委托
  @override
  void didReceiveFuturesUserEntrustData(FuturesWsManager manager, MSXFuturesOrder data) {
  }

  /// 用户止盈止损
  @override
  void didReceiveFuturesUserProfitData(FuturesWsManager manager, MSXFuturesProfitOrder data) {
  }

  /// 触发价格
  @override
  void didReceiveFuturesUserTrackEntrustData(FuturesWsManager manager, MSXFuturesOrderModel data) {
  }

  /// 杠杆模式
  @override
  void didReceiveFuturesUserProfileData(FuturesWsManager manager, MSXJCLeverageMode data) {
  }


  /// 响应数据
  @override
  void didReceiveResponseData(WebSocketManagerV2 manager, int code, String message, String? id) {
    if (code != 200) {
    }
  }

  /// 网络状态变化
  @override
  void connectionDidChanged(WebSocketManagerV2 manager, bool isConnected) {
    try {
      // 网络状态变化时更新连接状态，避免重复日志打印
      final service = Get.find<MSXHomeMarketDetailService>();
      if (service.isWebSocketConnected.value != isConnected) {
        service.isWebSocketConnected.value = isConnected;

        if (isConnected) {
          // 重新订阅之前监听的币种
          service._resubscribeSymbols();
          // 重置重连状态
          service._resetReconnectState();
        } else {
          // 连接断开时，启动重连机制
          service._scheduleReconnect();
        }
      }
    } catch (e) {
    }
  }

  @override
  void didReceiveFuturesUserFollowBalanceData(FuturesWsManager manager, MSXFuturesBalance data) {
    // TODO: implement didReceiveFuturesUserFollowBalanceData
  }
}
