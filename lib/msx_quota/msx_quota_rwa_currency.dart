import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

/// 财报、派息日历行需要的币种展示信息：logo 地址和公司全称。
@immutable
class MSXQuotaRwaCurrencyInfo {
  const MSXQuotaRwaCurrencyInfo({this.logo, this.fullName});

  final String? logo;
  final String? fullName;

  /// logo、全称都为空时视为没有可用数据，调用方回退到接口原有字段。
  bool get isEmpty =>
      (logo?.trim().isEmpty ?? true) && (fullName?.trim().isEmpty ?? true);
}

/// 把日历行上的代码换成 RWA 币种名。
/// `AAPL`、`AAPL.M`、`aapl_usdt` 都取到 `aapl`；无法识别为交易对时返回 null。
String? msxQuotaRwaBaseCurrency(String symbol) {
  final spot = msxQuotaEarningsRwaSpotSymbol(symbol);
  if (spot == null) {
    return null;
  }
  final split = spot.lastIndexOf('_');
  if (split <= 0) {
    return null;
  }
  return spot.substring(0, split);
}

/// 财报、派息日历共用的 RWA 币种内存表。
/// 数据来自 `/ex/spot/balance/public/currencies?assetType=1`，只放内存，不落盘。
/// 行情页已经加载过同一份接口数据时直接复用，避免重复请求。
class MSXQuotaRwaCurrencyDirectory extends ChangeNotifier {
  MSXQuotaRwaCurrencyDirectory({
    Future<Map<String, MSXCurrencyConfig>> Function()? fetch,
    Map<String, MSXCurrencyConfig>? Function()? sharedCurrencies,
    DateTime Function()? now,
  })  : _fetch = fetch ?? MSXRwaSpotHttpMarketSource().fetchCurrencies,
        _sharedCurrencies = sharedCurrencies ??
            (() => MSXRwaSpotQuotaRepository.sharedCurrencies),
        _now = now ?? DateTime.now;

  /// 失败后至少间隔这么久才允许再次请求，避免多行同时构建时反复打接口。
  static const retryInterval = Duration(seconds: 30);

  static MSXQuotaRwaCurrencyDirectory _instance =
      MSXQuotaRwaCurrencyDirectory();

  static MSXQuotaRwaCurrencyDirectory get instance => _instance;

  /// 测试替换为注入了假数据源的实例。
  @visibleForTesting
  static set instance(MSXQuotaRwaCurrencyDirectory value) => _instance = value;

  final Future<Map<String, MSXCurrencyConfig>> Function() _fetch;
  final Map<String, MSXCurrencyConfig>? Function() _sharedCurrencies;
  final DateTime Function() _now;

  Map<String, MSXCurrencyConfig> _currencies = const {};
  Future<void>? _inflight;
  DateTime? _failedAt;

  /// 取不到时返回 null，调用方回退到财报、派息接口自带的名称。
  MSXQuotaRwaCurrencyInfo? infoOf(String symbol) {
    final base = msxQuotaRwaBaseCurrency(symbol);
    if (base == null) {
      return null;
    }
    final config = _sharedCurrencies()?[base] ?? _currencies[base];
    if (config == null) {
      return null;
    }
    final info = MSXQuotaRwaCurrencyInfo(
      logo: config.logo,
      fullName: config.fullName,
    );
    return info.isEmpty ? null : info;
  }

  /// 保证币种表已加载。已有数据、正在请求或失败冷却中都不会重复发起。
  Future<void> ensureLoaded() {
    final shared = _sharedCurrencies();
    if (_currencies.isNotEmpty || (shared != null && shared.isNotEmpty)) {
      return Future.value();
    }
    final inflight = _inflight;
    if (inflight != null) {
      return inflight;
    }
    final failedAt = _failedAt;
    if (failedAt != null && _now().difference(failedAt) < retryInterval) {
      return Future.value();
    }
    final loading = _load();
    _inflight = loading;
    return loading.whenComplete(() {
      if (identical(_inflight, loading)) {
        _inflight = null;
      }
    });
  }

  Future<void> _load() async {
    try {
      final loaded = await _fetch();
      _currencies = loaded;
      _failedAt = null;
      notifyListeners();
    } catch (e, s) {
      _failedAt = _now();
      logger.e('日历币种配置加载失败', error: e, stackTrace: s);
    }
  }
}

/// 日历行的币种信息容器。首次挂载时触发加载，数据到达后只重建这一行。
class MSXQuotaRwaCurrencyBuilder extends StatefulWidget {
  const MSXQuotaRwaCurrencyBuilder({
    super.key,
    required this.symbol,
    required this.builder,
    this.directory,
  });

  /// 行上的代码，例如 AAPL 或 aapl_usdt。
  final String symbol;
  final Widget Function(BuildContext context, MSXQuotaRwaCurrencyInfo? info)
      builder;
  final MSXQuotaRwaCurrencyDirectory? directory;

  @override
  State<MSXQuotaRwaCurrencyBuilder> createState() =>
      _MSXQuotaRwaCurrencyBuilderState();
}

class _MSXQuotaRwaCurrencyBuilderState
    extends State<MSXQuotaRwaCurrencyBuilder> {
  MSXQuotaRwaCurrencyDirectory get _directory =>
      widget.directory ?? MSXQuotaRwaCurrencyDirectory.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_directory.ensureLoaded());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _directory,
      builder: (context, _) =>
          widget.builder(context, _directory.infoOf(widget.symbol)),
    );
  }
}
