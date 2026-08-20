import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_routers_host.dart';

/// 现货交易页面合约导流入口组件
class MSXSpotFuturesEntranceWidget extends StatefulWidget {
  final MSXSpotMarketConfig? currentSymbolConfig;

  const MSXSpotFuturesEntranceWidget({
    super.key,
    required this.currentSymbolConfig,
  });

  @override
  State<MSXSpotFuturesEntranceWidget> createState() =>
      MSX_SpotFuturesEntranceWidgetState();
}

class MSX_SpotFuturesEntranceWidgetState
    extends State<MSXSpotFuturesEntranceWidget> implements MSXTickerListener {
  MSXFuturesSymbolModel? _futuresSymbolConfig;
  MSXTickerModel? _tickerData;
  MSXFuturesTickerRepository? _tickerRepository;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // 延迟一点时间，确保缓存可能已经加载
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndLoadFuturesData();
    });
  }

  @override
  void didUpdateWidget(MSXSpotFuturesEntranceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentSymbolConfig?.symbol !=
        widget.currentSymbolConfig?.symbol) {
      _checkAndLoadFuturesData();
    }
  }

  @override
  void dispose() {
    _tickerRepository?.stopTickerFollow();
    _tickerRepository = null;
    super.dispose();
  }

  /// 检查并加载合约数据
  Future<void> _checkAndLoadFuturesData() async {
    final spotSymbol = widget.currentSymbolConfig?.symbol;

    if (spotSymbol == null || spotSymbol.isEmpty) {
      setState(() {
        _futuresSymbolConfig = null;
        _isLoading = false;
      });
      return;
    }

    // 将现货交易对转换为合约交易对（例如：btc_usdt -> btc_usdt）
    final futuresSymbol = _convertSpotSymbolToFuturesSymbol(spotSymbol);

    if (futuresSymbol == null) {
      setState(() {
        _futuresSymbolConfig = null;
        _isLoading = false;
      });
      return;
    }

    // 先尝试从缓存获取单个交易对配置（更快）
    final repository = MSXFuturesMarketConfigRepository();
    
    // 尝试多次从缓存获取（因为缓存可能是异步加载的）
    MSXFuturesSymbolModel? cachedConfig;
    for (int i = 0; i < 3; i++) {
      cachedConfig = repository.getFuturesMarketConfig(
        symbol: futuresSymbol,
        isUFutures: true,
      );
      
      if (cachedConfig != null) {
        break;
      }
      
      // 如果缓存为空，等待一下再重试
      if (i < 2) {
        await Future.delayed(Duration(milliseconds: 100 * (i + 1)));
      }
    }
    
    if (cachedConfig != null) {
      // 检查缓存配置是否符合条件
      final contractTypeMatch = cachedConfig.contractType.toUpperCase() == 'PERPETUAL';
      final stateMatch = cachedConfig.state == 0; // 0表示可用/交易中
      
      if (contractTypeMatch && stateMatch) {
        setState(() {
          _futuresSymbolConfig = cachedConfig;
          _isLoading = false;
        });
        // 订阅行情数据
        _subscribeTickerData(futuresSymbol);
        return;
      } else {
      }
    } else {
    }

    // 缓存中没有或不符合条件，从API获取全部配置
    try {
      final futuresConfigList =
          await repository.getFuturesMarketConfigFromApi(
        isUFutures: true,
      );
      

      // 打印前几个配置用于调试
      if (futuresConfigList.isNotEmpty) {
        for (int i = 0; i < futuresConfigList.length && i < 5; i++) {
          final config = futuresConfigList[i];
        }
      }
      
      final futuresConfig = futuresConfigList.firstOrNullWhere((config) {
        final symbolMatch = config.symbol.toLowerCase() == futuresSymbol.toLowerCase();
        final contractTypeMatch = config.contractType.toUpperCase() == 'PERPETUAL';
        final stateMatch = config.state == 0; // 0表示可用/交易中
        final match = symbolMatch && contractTypeMatch && stateMatch;
        if (symbolMatch) {
        }
        return match;
      });

      if (futuresConfig == null) {
        setState(() {
          _futuresSymbolConfig = null;
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _futuresSymbolConfig = futuresConfig;
        _isLoading = false;
      });

      // 订阅行情数据
      _subscribeTickerData(futuresSymbol);
    } catch (e, stackTrace) {
      // 获取失败，不显示
      setState(() {
        _futuresSymbolConfig = null;
        _isLoading = false;
      });
    }

  }

  /// 将现货交易对转换为合约交易对
  /// 例如：btc_usdt -> btcusdt
  String? _convertSpotSymbolToFuturesSymbol(String spotSymbol) {
    final parts = spotSymbol.split('_');
    if (parts.length != 2) {
      return null;
    }
    return '${parts[0]}_${parts[1]}'; // 保持下划线格式，合约也是用下划线
  }

  /// 订阅行情数据
  void _subscribeTickerData(String symbol) {
    // 取消之前的订阅
    final oldSymbol = _futuresSymbolConfig?.symbol;
    if (oldSymbol != null && oldSymbol.isNotEmpty && _tickerRepository != null) {
      _tickerRepository!.stopTickerFollow();
      _tickerRepository = null;
    }

    // 创建新的订阅
    _tickerRepository = MSXFuturesTickerRepository(
      type: MSXKlineMarketType.uType,
      delegate: this,
    );
    _tickerRepository!.startTickerFollow(symbol: symbol);
  }

  @override
  Widget build(BuildContext context) {
    if (_futuresSymbolConfig == null) {
      return const SizedBox.shrink();
    }

    final symbolName = _futuresSymbolConfig!.symbol
        .replaceAll('_', '')
        .toUpperCase();
    final price = _tickerData?.close != null
        ? double.tryParse(_tickerData!.close!) ?? 0.0
        : 0.0;
    final changePercent = _tickerData?.changeRate != null
        ? (double.tryParse(_tickerData!.changeRate!) ?? 0.0) * 100
        : 0.0;
    final isPositive = changePercent >= 0;
    final leverage = _futuresSymbolConfig!.initLeverage;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: context.cvColors().borderSubtle,
            width: 0.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 左侧内容：交易对名称、标签、价格、涨跌幅
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 第一行：交易对名称、标签
                  Row(
                    children: [
                      // 交易对名称
                      Text(
                        symbolName,
                        style: context.cvColors().textFirst.s14W600,
                      ),
                      const SizedBox(width: 6),
                      // Perp 标签
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: context.cvColors().bgThird,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(
                          context.l10n().flutter_futures_contract_swap,
                          style: context.cvColors().textSecond.s10W400,
                        ),
                      ),
                      const SizedBox(width: 4),
                      // 杠杆倍数标签
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: context.cvColors().bgThird,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(
                          '${leverage}X',
                          style: context.cvColors().textSecond.s10W400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // 第二行：价格、涨跌幅
                  Row(
                    children: [
                      Text(
                        _formatPrice(price),
                        style: context.cvColors().textFirst.s14W400,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(${isPositive ? '+' : ''}${changePercent.toStringAsFixed(2)}%)',
                        style: (isPositive
                                ? context.cvColors().positive
                                : context.cvColors().negative)
                            .s12W400,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // 交易按钮
            GestureDetector(
              onTap: () {
                // 跳转到合约交易页面
                pushToFuturesUsdMTrade(symbol: _futuresSymbolConfig!.symbol);
              },
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: context.cvColors().borderStrong,
                    width: 0.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  context.l10n().home_trade,
                  style: context.cvColors().textFirst.s12W500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 格式化价格
  String _formatPrice(double price) {
    if (price == 0) {
      return '--';
    }
    final precision = _futuresSymbolConfig?.pricePrecision ?? 2;
    // 添加千位分隔符
    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final priceStr = price.toStringAsFixed(precision);
    final parts = priceStr.split('.');
    final integerPart = parts[0].replaceAllMapped(formatter, (Match m) => '${m[1]},');
    if (parts.length > 1) {
      return '$integerPart.${parts[1]}';
    }
    return integerPart;
  }

  // MARK: - MSXTickerListener

  @override
  void didReceiveTickerData(MSXTickerModel data) {
    if (mounted && data.symbol == _futuresSymbolConfig?.symbol) {
      setState(() {
        _tickerData = data;
      });
    }
  }

  @override
  void didReceiveMarkIndexPriceData(MSXFuturesMarkIndexPrice data) {
    // 不需要处理
  }
}

