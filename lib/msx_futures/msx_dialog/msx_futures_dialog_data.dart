import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_contract_quantity_display.dart';

/// 改单与止盈止损优先使用当前市场的交易配置；币对比较不依赖接口大小写。
MSXFuturesSymbolModel? futuresDialogSymbol(
  MSXFuturesState state,
  String symbol, {
  MSXFuturesMarketDataRepository? repository,
}) {
  final key = symbol.trim().toLowerCase();
  for (final model in [
    ...state.allSymbolList,
    state.symbolM,
    ...(repository ?? MSXFuturesMarketDataRepository.instance)
        .peek(state.coinType),
  ]) {
    if (key.isNotEmpty &&
        model.symbol.trim().toLowerCase() == key &&
        model.contractType.trim().isNotEmpty &&
        model.baseCoin.isNotEmpty &&
        model.quoteCoin.isNotEmpty &&
        (Decimal.tryParse(model.contractSizeString) ?? Decimal.zero) >
            Decimal.zero) {
      return model;
    }
  }
  return null;
}

/// 配置缺失时先补公共配置，再打开表单；失败不使用空配置或错误数量继续改单。
/// 只合并目标币对，不切换交易页当前币对，也不把局部配置误标成全市场完整快照。
Future<bool> ensureFuturesDialogConfig(
    BuildContext context, MSXKlineMarketType market, String symbol,
    {MSXFuturesMarketDataRepository? repository}) async {
  final provider = futuresStateProvider(type: market);
  final repo = repository ?? MSXFuturesMarketDataRepository.instance;
  try {
    var state = kGlobalRef.read(provider);
    var model = futuresDialogSymbol(state, symbol, repository: repo);
    if (model == null) {
      await repo.load(market, refresh: true);
      if (!context.mounted) return false;
      state = kGlobalRef.read(provider);
      model = futuresDialogSymbol(state, symbol, repository: repo);
    }
    if (model == null) throw StateError('Futures dialog config unavailable');
    // 独立页面解析到的配置也发布给共用表单；延后写入避免在 Widget 初始化中修改 Provider。
    await Future<void>.value();
    if (!context.mounted) return false;
    state = kGlobalRef.read(provider);
    if (!state.allSymbolList.any((item) => identical(item, model))) {
      final key = symbol.trim().toLowerCase();
      kGlobalRef.read(provider.notifier).updateAllSymbolList([
        ...state.allSymbolList
            .where((item) => item.symbol.trim().toLowerCase() != key),
        model,
      ], complete: false);
    }
    return true;
  } catch (error) {
    logger.w(
        'Futures dialog config failed: market=${market.name}, error=${error.runtimeType}');
    if (context.mounted) XCMToast.error(context.l10n().load_error);
    return false;
  }
}

MSXFuturesPriceModel? futuresDialogPrice(
    Map<String, MSXFuturesPriceModel> prices, String symbol) {
  final key = symbol.trim().toLowerCase();
  for (final value in prices.values) {
    if (value.s.trim().toLowerCase() == key) return value;
  }
  return null;
}

/// 缺失、零值和非法行情显示未知，不能伪装成真实的零价格。
String futuresDialogPriceText(String? raw, int digits) {
  final value = Decimal.tryParse(raw ?? '');
  return value == null || value <= Decimal.zero
      ? '--'
      : value.formatString(digits: digits);
}

/// 回填保留后台十进制张数及原始面值；未知值保持为空，由表单校验阻止提交。
String futuresDialogQuantity(
    {required MSXFuturesSymbolModel symbol,
    required MSXUnitType unit,
    required String contracts,
    required String price,
    required int leverage,
    required int digits}) {
  final value = MSXContractQuantityDisplay.convert(
      contracts: contracts,
      contractSize: symbol.contractSizeString,
      unit: unit,
      isUBased: symbol.isUBased,
      price: price,
      leverage: leverage);
  if (value == null) return '';
  return unit == MSXUnitType.cont
      ? value.toString()
      : value.scaleString(digits: digits);
}
