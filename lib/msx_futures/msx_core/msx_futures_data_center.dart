import 'package:rational/rational.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_open_max_diagnostics.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

class MSXFuturesDataCenter {
  static final Map<MSXKlineMarketType, String> _availableRiskInputSignatures = {};
  static final Map<MSXKlineMarketType, String> _availableSkippedSymbols = {};

  /// 可用余额是否可以跳过配置列表外的全仓仓位。
  /// 只有本市场配置已从网络完整加载时，列表外才可认定为已下架；配置来自缓存、
  /// 加载失败或为空时不能区分「未加载」和「已下架」，必须保持未知，避免漏算亏损。
  static bool canSkipUnconfiguredPositions(MSXFuturesState state) =>
      state.allSymbolListComplete && state.allSymbolList.isNotEmpty;

  /// 当前会被可用余额跳过的全仓持仓币对（仅币对名，供诊断使用）。
  static List<String> unconfiguredCrossSymbols(MSXFuturesState state) {
    final known = {
      for (final item in state.allSymbolList) item.symbol.toLowerCase(),
    };
    return {
      for (final p in state.allPositionList)
        if (!p.isIsolated &&
            p.positionSize.decimal > Decimal.zero &&
            !known.contains(p.symbol.toLowerCase()))
          p.symbol.toLowerCase(),
    }.toList()
      ..sort();
  }
  /// 获取显示数量的精度
  //U本位: 数量单位币时，数量精度取合约面值
  //币本位: 数量单位usd时，数量精度取合约面值，
  static int getCountPrecision({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
  }) {
    final unitType = kGlobalRef.read(futuresStateProvider(type: coinType)).unitType;
    var precision =
        coinType.isUBased ? symbolM.quoteCoinDisplayPrecision : symbolM.baseCoinDisplayPrecision;
    switch (unitType) {
      case MSXUnitType.cont:
        precision = 0;
        break;
      case MSXUnitType.amount:
        precision = symbolM.parPrecision;
        break;
      case MSXUnitType.nominalValue:
      case MSXUnitType.costValue:
        break;
    }
    return precision;
  }

  /// 获取交易对的model
  /// TODO:此函数依赖于futuresStateProvider，可能会出现异常的情况，小心使用
  /// 全局获取市场配置请使用FuturesMarketConfigRepository()相关函数
  static MSXFuturesSymbolModel getSymbolModel({
    required MSXKlineMarketType coinType,
    required String symbol,
  }) {
    final list = kGlobalRef.read(futuresStateProvider(type: coinType)).allSymbolList;
    final infoItem = list.firstWhereOrNull((e) => e.symbol.toLowerCase() == symbol.toLowerCase());
    if (infoItem == null) {
      return MSXFuturesSymbolModel.fromMap({});
    }
    final m = MSXFuturesSymbolModel.fromNativeModel(infoItem);
    return m;
  }

  /// 获取币种的余额model
  static MSXFuturesBalanceModel? getUserBalance({
    required MSXKlineMarketType coinType,
    required String coin,
  }) {
    final balanceModelList = kGlobalRef.read(futuresStateProvider(type: coinType)).balanceModelList;
    final infoItem = balanceModelList
        .firstWhereOrNull((model) => model.coin.toUpperCase() == coin.toUpperCase());
    return infoItem;
  }

  /// 计算真实可用余额
/* 需求t126456:
逐仓可用调整:
1.可用保证金=Max(0,钱包余额-逐仓位保证金-冻结资产-全仓维持保证金)
所有全仓未实现盈亏>全仓仓位保证金-全仓维持保证金,此比时盈利较多
2.可用保证金=Max(0,钱包余额-全仓仓位保证金-逐仓仓立保证金-冻结资产+所有全仓未实现盈亏)
所有全仓未实现盈亏<全仓仓位保证金-全仓维持保证金,此时盈利较少
3.当用户设置仓位中即包含逐仓又包含全仓,此时使用逐仓可用计算公式

4.可用中全仓未实现盈亏计算规则
统一使用标记价格计算未实现盈亏，不再与最新价格的未实现盈亏取较小值
*/
  static String getRealAvailableBalance({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
    required int scale,
  }) {
    final value = tryGetAvailableBalanceRatio(coinType: coinType, symbolM: symbolM);
    if (value == null) return '--';
    final units = (value * Rational(BigInt.from(10).pow(scale))).floor();
    return Decimal.fromBigInt(units).shift(-scale).scaleString(digits: scale);
  }

  /// 下单计算缺少可靠余额时按零限制可开量；展示必须通过字符串接口保留未知状态。
  static Decimal getRealAvailableBalanceValue({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
  }) => tryGetRealAvailableBalanceValue(coinType: coinType, symbolM: symbolM) ?? Decimal.zero;

  /// null 表示公式必需的余额、行情或风险数据未就绪，不能与真实的零余额混淆。
  static Decimal? tryGetRealAvailableBalanceValue({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
  }) => tryGetAvailableBalanceRatio(coinType: coinType, symbolM: symbolM)
      ?.toDecimal(scaleOnInfinitePrecision: 32);

  /// 下单保留未舍入的余额，币本位盈亏和维持保证金可含循环小数。
  /// 只校验当前分支会使用的字段；全仓不依赖逐仓公式的保证金字段。
  static Rational? tryGetAvailableBalanceRatio({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
  }) {
    if (symbolM.symbol.isEmpty || symbolM.buySymble.trim().isEmpty) return null;
    final math = MSXFuturesPositionMath(
        coinType: coinType, position: MSXFuturesPositionModel.init(), symbolM: symbolM);
    final riskState = kGlobalRef.read(futuresStateProvider(type: coinType));
    // 配置完整时才跳过列表外（已下架）的全仓仓位；否则缺配置仍返回 "--"，可用按 0 保守处理。
    final skipUnconfigured = canSkipUnconfiguredPositions(riskState);
    // 可用中全仓未实现盈亏
    final pnl = math.crossUnrealizedPnl(
        isContainOwn: true, skipUnconfiguredPositions: skipUnconfigured);
    // ∑全仓维持保证金
    final crossMaintainMargin =
        math.crossMaintenanceMargin(skipUnconfiguredPositions: skipUnconfigured);
    // 双向全仓公式仅使用账户可用余额与全仓盈亏；只有逐仓分支才依赖维持保证金。
    // 其他持仓的风险档位异常不得阻断不使用它的公式，逐仓和强平仍保留原有未知保护。
    final longType = riskState.getLeverType(MSXLongShortDirection.LONG);
    final shortType = riskState.getLeverType(MSXLongShortDirection.SHORT);
    final isBothCross =
        longType == MSXLeverageType.CROSS && shortType == MSXLeverageType.CROSS;
    final maintenanceKnown = crossMaintainMargin != null;
    final pnlKnown = pnl != null;
    final ready = pnlKnown && (isBothCross || maintenanceKnown);
    // 仅在风险输入就绪状态变化时记录结构信息，区分余额变零与风险暂不可计算。
    // 不记录账号、金额、持仓数量或请求原文，避免高频行情重复输出。
    if (MSXFuturesRefreshDiagnostics.enabled) {
      final riskIssues = maintenanceKnown ? '' : math.crossRiskInputIssues(
          skipUnconfiguredPositions: skipUnconfigured);
      final readiness = '$ready:$isBothCross:$maintenanceKnown:$pnlKnown:$riskIssues';
      if (_availableRiskInputSignatures[coinType] != readiness) {
        _availableRiskInputSignatures[coinType] = readiness;
        MSXFuturesRefreshDiagnostics.log('balance.risk-inputs.readiness', {
          'market': coinType.name,
          'symbol': symbolM.symbol,
          'ready': ready,
          'maintenanceRequired': !isBothCross,
          'maintenanceKnown': maintenanceKnown,
          'pnlKnown': pnlKnown,
          'riskIssues': riskIssues,
          'configComplete': riskState.allSymbolListComplete,
          'positionCount': riskState.allPositionList.length,
          'configCount': riskState.allSymbolList.length,
          'markCount': riskState.allMarkPriceMap.length,
          'bracketCount': riskState.allLeverList.length,
        });
      }
      // 跳过的币对集合变化时记录一次，便于确认线上下架仓位的实际出现频率；只记录公开币对名。
      final skipped =
          skipUnconfigured ? unconfiguredCrossSymbols(riskState).join(',') : '';
      if ((_availableSkippedSymbols[coinType] ?? '') != skipped) {
        _availableSkippedSymbols[coinType] = skipped;
        MSXFuturesRefreshDiagnostics.log('balance.risk-inputs.skipped', {
          'market': coinType.name,
          'symbols': skipped,
        });
      }
    }
    // 公式必需的盈亏或维持保证金未知时保持保护；全仓公式不引用维持保证金。
    if (!ready) {
      MSXFuturesOpenMaxDiagnostics.log(
        key: '${symbolM.symbol}:balance-source',
        message: 'stage=balance source=invalid-cross-risk '
            'maintainKnown=$maintenanceKnown pnlKnown=$pnlKnown '
            'configComplete=${riskState.allSymbolListComplete} result=unknown calculationLimit=0',
      );
      return null;
    }

    var balanceM = getUserBalance(coinType: coinType, coin: symbolM.buySymble.toLowerCase());
    // list 尚未就绪时，回退到当前交易对已拉取的 balance/detail
    if (balanceM == null) {
      final current = kGlobalRef.read(futuresStateProvider(type: coinType)).balanceM;
      if (current.coin.toLowerCase() == symbolM.buySymble.toLowerCase()) {
        balanceM = current;
      } else {
        final balanceCoins = kGlobalRef
            .read(futuresStateProvider(type: coinType))
            .balanceModelList
            .map((balance) => balance.coin)
            .join(',');
        MSXFuturesOpenMaxDiagnostics.log(
          key: '${symbolM.symbol}:balance-source',
          message: 'stage=balance source=missing-settlement-balance '
              'expectedCoin=${symbolM.buySymble} currentCoin=${current.coin} '
              'balanceListCoins=$balanceCoins result=unknown calculationLimit=0',
        );
        return null;
      }
    }
    // 缺失或非法字段不能通过 decimal 的容错转换被伪装成零余额。
    final available = Decimal.tryParse(balanceM.availableBalanceBase);
    if (available == null) return null;
    // 诊断只记录币种和正负状态，不输出余额、保证金或盈亏金额。
    if (available <= Decimal.zero) {
      MSXFuturesOpenMaxDiagnostics.log(
        key: '${symbolM.symbol}:balance-source',
        message: 'stage=balance source=settlement-balance '
            'coin=${balanceM.coin} availablePositive=false',
      );
    }
    final crossPnl = pnl;
    var value = available.toRational() + crossPnl;

    // 所有全仓未实现盈亏>全仓仓位保证金-全仓维持保证金,此比时盈利较多
    if (!isBothCross) {
      final crossedMargin = Decimal.tryParse(balanceM.crossedMargin);
      if (crossedMargin == null) return null;
      final maintenance = crossMaintainMargin!;
      if (crossPnl >= crossedMargin.toRational() - maintenance) {
        final wallet = Decimal.tryParse(balanceM.walletBalance);
        final isolated = Decimal.tryParse(balanceM.isolatedMargin);
        final frozen = Decimal.tryParse(balanceM.openOrderMarginFrozen);
        if (wallet == null || isolated == null || frozen == null) return null;
        value = (wallet - isolated - frozen).toRational() - maintenance;
      }
    }
    final result = value > Rational.zero ? value : Rational.zero;
    if (result == Rational.zero) {
      MSXFuturesOpenMaxDiagnostics.log(
        key: '${symbolM.symbol}:balance-result',
        message: 'stage=balance-result sourceCoin=${balanceM.coin} '
            'availablePositive=${balanceM.availableBalanceBase.decimal > Decimal.zero} '
            'crossPnlNegative=${crossPnl < Rational.zero} '
            'bothCross=$isBothCross result=zero',
      );
    }
    return result;
  }

  /// 获取交易对的计算价格： 最新价格/标记价格
  static String getMathPrice({
    required MSXKlineMarketType coinType,
    required String symbol,
    MSXJCCoinSelectedPrice? priceType,
  }) {
    final cachePType = kGlobalRef.read(priceTypeProvider);
    final pType = priceType ?? cachePType;
    var price = "";
    switch (pType) {
      case MSXJCCoinSelectedPrice.NEW:
        // 最新价与盘口保持一致：真实最近成交优先，ticker 作为备用。
        price = kGlobalRef.read(futuresStateProvider(type: coinType)).latestTradeOrTickerPriceFor(symbol);
        if (price.isEmpty) price = "0";
        break;
      case MSXJCCoinSelectedPrice.INDEX:
        final map = kGlobalRef.read(futuresStateProvider(type: coinType)).allIndexPriceMap;
        price = map[symbol]?.p ?? "0";
        break;
      case MSXJCCoinSelectedPrice.MARK:
        final markMap = kGlobalRef.read(futuresStateProvider(type: coinType)).allMarkPriceMap;
        price = markMap[symbol]?.p ?? "0";
        break;
    }
    return price;
  }

  /// 对应单位的数量转为张
  static Decimal getZhang({
    required MSXKlineMarketType coinType,
    required String symbol,
    required String count,
    MSXLongShortDirection? longshortType,
    BigInt? leverage,
    String? inputPrice,
  }) {
    final symbolM = getSymbolModel(coinType: coinType, symbol: symbol);
    final unitType = kGlobalRef.read(futuresStateProvider(type: coinType)).unitType;
    final latestPrice = kGlobalRef.read(futuresStateProvider(type: coinType)).latestTradeOrTickerPriceFor(symbol);
    final newestPrice = latestPrice.isEmpty ? "0" : latestPrice;
    // count转为张数
    final zhang = MSXUnitConverter.getDecimalZhang(
      unitType: unitType,
      sideType: longshortType ?? MSXLongShortDirection.LONG,
      isUBased: coinType.isUBased,
      par: symbolM.contractSizeString,
      amounts: count,
      inputPrice: inputPrice ?? newestPrice,
      newestPrice: inputPrice ?? newestPrice,
      leverage: leverage ?? BigInt.one,
    );
    // 手动币数量和张数不可静默截断；金额模式由系统换算为可交易整数张。
    if (unitType == MSXUnitType.cont || unitType == MSXUnitType.amount) return zhang;
    return MSXFuturesOrderQuantity.floor(zhang, minQty: symbolM.minQty.decimal);
  }

  /// 张转为对应单位的数量
  static String zhangToShowAmounts({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
    required BigInt zhang,
    String? price,
    int leverage = 1,
  }) {
    final unitType = kGlobalRef.read(futuresStateProvider(type: coinType)).unitType;
    final par = symbolM.contractSize.toString();
    price ??= MSXFuturesDataCenter.getMathPrice(coinType: coinType, symbol: symbolM.symbol);
    final res = MSXUnitConverter.getShowAmounts(
      unitType: unitType,
      isUBased: symbolM.isUBased,
      zhang: zhang,
      par: par,
      price: price,
      lever: leverage,
    );
    return res;
  }

  /// 后台下发或基于后台数量计算的显示换算保留 Decimal，不经 BigInt 截断。
  static String zhangDecimalToShowAmounts({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
    required Decimal zhang,
    String? price,
    int leverage = 1,
  }) {
    final unitType = kGlobalRef.read(futuresStateProvider(type: coinType)).unitType;
    // 张单位直接展示后台原值；其他单位才按面值、价格和杠杆计算展示值。
    if (unitType == MSXUnitType.cont) return zhang.toString();
    price ??= MSXFuturesDataCenter.getMathPrice(coinType: coinType, symbol: symbolM.symbol);
    return MSXUnitConverter.getShowDecimalAmounts(
      unitType: unitType,
      isUBased: symbolM.isUBased,
      zhang: zhang,
      par: symbolM.contractSizeString,
      price: price,
      lever: leverage,
    );
  }

  /// 持仓数量, 张转为对应单位的数量
  static String zhangToPositionAmounts({
    required MSXKlineMarketType coinType,
    required MSXFuturesPositionModel positionM,
    MSXFuturesSymbolModel? symbolM,
  }) {
    symbolM ??= MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: positionM.symbol);
    final zhang = positionM.positionSize.decimal - positionM.closeOrderSize.decimal;
    final res = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: coinType,
        symbolM: symbolM,
        zhang: zhang,
        leverage: positionM.leverage);
    return res;
  }

  /// 获取交易对的杠杆分层数据
  static List<MSXFuturesLeverageModel> getLeverList({
    required MSXKlineMarketType coinType,
    required String symbol,
  }) {
    final list = kGlobalRef.read(futuresStateProvider(type: coinType)).allLeverList;
    final result = list.firstWhereOrNull((e) => e.symbol == symbol);
    if (result == null) {
      return [];
    }
    final res = result.leverageBrackets;
    return res;
  }

  /// 获取交易对的所有仓位
  static List<MSXFuturesPositionModel> getPositionList({
    required MSXKlineMarketType coinType,
    String? symbol,
  }) {
    final list = kGlobalRef.read(futuresStateProvider(type: coinType)).allPositionList;
    if (symbol == null) {
      return list;
    }
    final res = [
      for (final m in list)
        if (m.symbol.toLowerCase() == symbol.toLowerCase()) m
    ];
    return res;
  }

  /// 获取交易对的对应方向的仓位
  static MSXFuturesPositionModel getPositionModel({
    required MSXKlineMarketType coinType,
    required MSXLongShortDirection longshortType,
    required String symbol,
  }) {
    final list = kGlobalRef.read(futuresStateProvider(type: coinType)).allPositionList;
    final m = list.firstWhereOrNull(
      (e) =>
          e.symbol.toLowerCase() == symbol.toLowerCase() &&
          e.welfareAccount == false &&
          e.positionSide == longshortType.value,
    );
    return m ?? MSXFuturesPositionModel.fromMap({});
  }

  // 切换保证金模式或杠杆时，交易规则按当前合约账户检查所有交易对。
  static bool isHaveAnyPositionOrEntrust({
    required MSXKlineMarketType coinType,
  }) {
    final allPositions = kGlobalRef.read(futuresStateProvider(type: coinType)).allPositionList;
    final allOrders = kGlobalRef.read(allEntrustProvider(coinType));
    return hasAnyPositionOrEntrust(
      positions: allPositions,
      orders: allOrders,
    );
  }

  /// 判断该合约账户是否存在有效持仓或未完成委托，不限制交易对和方向。
  static bool hasAnyPositionOrEntrust({
    required Iterable<MSXFuturesPositionModel> positions,
    required Iterable<MSXFuturesOrderModel> orders,
  }) {
    final hasPosition = positions.any((position) =>
        !position.welfareAccount &&
        position.positionSize.decimal > Decimal.zero);
    if (hasPosition) return true;

    return orders.any((order) =>
        !order.welfareAccount &&
        !order.needRemove);
  }
}
