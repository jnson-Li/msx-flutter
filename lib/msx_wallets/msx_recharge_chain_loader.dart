import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';

/// 选链后拉取充值提示和地址的流程，与页面状态、弹窗解耦，便于单测。
///
/// - 提示 key 只在请求成功后才记录，失败后再选同一条链会重新请求；
/// - 每次 [load] 递增请求序号，旧请求返回时 [isStale] 为 true，调用方应丢弃结果，
///   避免快速切链时旧链的提示或地址覆盖新链。
class MSXRechargeChainLoader {
  MSXRechargeChainLoader({
    required this.fetchTips,
    required this.fetchAddress,
  });

  /// 请求 `币种 id + 链 id` 对应的提示。
  final Future<MSXWalletsCoinTipsModel> Function(String coinId, String chainId)
      fetchTips;

  /// 请求链关联 id 对应的充值地址。
  final Future<MSXWalletsCoinAddressModel> Function(String relationId)
      fetchAddress;

  final Set<String> _loadedTipKeys = {};
  int _requestId = 0;

  /// 切币或清空页面数据时调用，已请求过的提示需要重新拉取。
  void reset() {
    _requestId++;
    _loadedTipKeys.clear();
  }

  /// [token] 是 [load] 开始时领取的请求序号。
  bool isStale(int token) => token != _requestId;

  /// 加载选中链的提示和地址。
  ///
  /// 提示失败或地址失败都会以 [MSXRechargeChainResult.error] 返回，
  /// 由调用方负责关闭 Loading 和展示错误，这里不吞异常。
  Future<MSXRechargeChainResult> load({
    required String currency,
    required String coinId,
    required String chainId,
    required String relationId,
  }) async {
    final token = ++_requestId;
    final key = '$currency---$chainId';

    MSXWalletsCoinTipsModel? tips;
    if (!_loadedTipKeys.contains(key)) {
      try {
        tips = await fetchTips(coinId, chainId);
      } catch (e, stackTrace) {
        return MSXRechargeChainResult.failure(token, e, stackTrace);
      }
      if (isStale(token)) {
        return MSXRechargeChainResult.stale(token);
      }
      // 提示请求成功后才记录，失败时下次选同一条链仍会重试。
      _loadedTipKeys.add(key);
    }

    try {
      final address = await fetchAddress(relationId);
      if (isStale(token)) {
        return MSXRechargeChainResult.stale(token);
      }
      return MSXRechargeChainResult.success(token, tips, address);
    } catch (e, stackTrace) {
      if (isStale(token)) {
        return MSXRechargeChainResult.stale(token);
      }
      return MSXRechargeChainResult.failure(token, e, stackTrace);
    }
  }
}

/// [MSXRechargeChainLoader.load] 的结果，三种状态互斥。
class MSXRechargeChainResult {
  const MSXRechargeChainResult._({
    required this.token,
    this.tips,
    this.address,
    this.error,
    this.stackTrace,
    this.isStale = false,
  });

  factory MSXRechargeChainResult.success(
    int token,
    MSXWalletsCoinTipsModel? tips,
    MSXWalletsCoinAddressModel address,
  ) =>
      MSXRechargeChainResult._(token: token, tips: tips, address: address);

  factory MSXRechargeChainResult.failure(
    int token,
    Object error,
    StackTrace stackTrace,
  ) =>
      MSXRechargeChainResult._(
        token: token,
        error: error,
        stackTrace: stackTrace,
      );

  /// 已被新的请求取代，调用方不应更新页面，也不应关闭新请求的 Loading。
  factory MSXRechargeChainResult.stale(int token) =>
      MSXRechargeChainResult._(token: token, isStale: true);

  final int token;

  /// 本次新请求到的提示；该链提示此前已请求过时为 null。
  final MSXWalletsCoinTipsModel? tips;
  final MSXWalletsCoinAddressModel? address;
  final Object? error;
  final StackTrace? stackTrace;
  final bool isStale;

  bool get isSuccess => !isStale && error == null && address != null;
}
