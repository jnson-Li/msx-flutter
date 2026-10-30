import 'package:decimal/decimal.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

/// 提现扣款来源。USDT 扣资金账户，其他币种（RWA 币）扣 RWA 现货。
/// 普通配置和 RWA 配置（assetType=1）的 id、符号不重叠，按币种明确分流，
/// 不在两份配置之间互相兜底，避免以后出现同名币时查错。
class MSXWithdrawBalanceSource {
  static const fundCurrency = 'usdt';

  static bool usesFundAccount(String? currency) =>
      _key(currency) == fundCurrency;

  /// 提现页可用额旁的划转入口只给 USDT（币币现货划入资金账户），RWA 代币不展示。
  static bool showTransferEntry(String? currency) => usesFundAccount(currency);

  /// 提现主页内容：配置返回前显示加载，避免先初始化提现表单；
  /// withdrawStatus 为 0 显示暂停页。配置查询失败（null）沿用原行为显示表单，由后端兜底。
  static MSXWithdrawMainBody withdrawMainBody({
    required bool configLoaded,
    required MSXCurrencyConfig? config,
  }) {
    if (!configLoaded) {
      return MSXWithdrawMainBody.loading;
    }
    if (config?.withdrawStatus == 0) {
      return MSXWithdrawMainBody.suspended;
    }
    return MSXWithdrawMainBody.form;
  }

  /// USDT + RWA 代币池，与网页 `usdtAndRwaCurrencies` 一致：RWA 配置全部币种；
  /// RWA 中没有 USDT 时，从普通配置补 USDT 放在最前。用于充值列表和充值/提现热门。
  /// 不过滤下线币，暂停由点击时按 depositStatus / withdrawStatus 处理。
  static List<MSXCurrencyConfig> usdtAndRwaCurrencies({
    required List<MSXCurrencyConfig>? spotConfigs,
    required List<MSXCurrencyConfig>? rwaConfigs,
  }) {
    final rwa = List<MSXCurrencyConfig>.of(rwaConfigs ?? const []);
    if (rwa.any((config) => usesFundAccount(config.currency))) {
      return rwa;
    }
    final usdt = configOf(
      fundCurrency,
      spotConfigs: spotConfigs,
      rwaConfigs: null,
    );
    return usdt == null ? rwa : [usdt, ...rwa];
  }

  /// 充值/提现选币页「热门」：从 USDT + RWA 代币池中排除下线（isListing == 0），
  /// 按权重从高到低取前 [count] 个，同权重按符号排序；USDT 不置顶，暂停币保留。
  static List<MSXCurrencyConfig> hotCurrencies(
    List<MSXCurrencyConfig> pool, {
    int count = 6,
  }) {
    final listed = pool.where((config) => config.isListing != 0).toList()
      ..sort((a, b) {
        final byWeight = (b.weight ?? 0).compareTo(a.weight ?? 0);
        if (byWeight != 0) {
          return byWeight;
        }
        return _key(a.currency).compareTo(_key(b.currency));
      });
    return listed.take(count).toList();
  }

  static const otherSectionKey = '#';

  /// 选币列表分组：a–z 开头取小写首字母，数字、中文等其他开头统一归入「#」。
  static String currencySectionKey(String? currency) {
    final text = currency?.trim() ?? '';
    if (text.isEmpty) {
      return otherSectionKey;
    }
    final first = text[0].toLowerCase();
    return RegExp(r'^[a-z]$').hasMatch(first) ? first : otherSectionKey;
  }

  /// 分组排序：字母 A–Z 在前，「#」固定最后。
  static int compareCurrencySectionKeys(String a, String b) {
    if (a == b) {
      return 0;
    }
    if (a == otherSectionKey) {
      return 1;
    }
    if (b == otherSectionKey) {
      return -1;
    }
    return a.toUpperCase().compareTo(b.toUpperCase());
  }

  /// 充值到账账户：USDT 入资金账户，其他币种（RWA 代币）入 RWA 现货。仅用于展示。
  static bool depositAccountIsFund(String? currency) =>
      usesFundAccount(currency);

  /// 充值到账账户名称，充值页与充值详情页共用；仅按币种推断，不代表历史记录的实际入账账户。
  static String depositAccountName(String? currency, Lt l10n) =>
      depositAccountIsFund(currency)
          ? l10n.wallet_new_funding_account
          : l10n.wallet_rwa_spot_tab;

  /// 提现主页标题里的币种：有展示名用展示名（如 AAPL.M），否则用大写符号。
  static String withdrawTitleCoin(String coin, MSXCurrencyConfig? config) {
    final displayName = config?.displayName?.trim();
    if (displayName == null || displayName.isEmpty) {
      return coin.toUpperCase();
    }
    return displayName;
  }

  /// USDT 在普通配置里找，其他币种在 RWA 配置里找。
  static MSXCurrencyConfig? configOf(
    String? currency, {
    required List<MSXCurrencyConfig>? spotConfigs,
    required List<MSXCurrencyConfig>? rwaConfigs,
  }) {
    final key = _key(currency);
    if (key.isEmpty) {
      return null;
    }
    final configs = usesFundAccount(key) ? spotConfigs : rwaConfigs;
    for (final config in configs ?? const <MSXCurrencyConfig>[]) {
      if (_key(config.currency) == key) {
        return config;
      }
    }
    return null;
  }

  /// RWA 现货指定币种可用额。没有该币或金额无法解析时按 0。
  static String rwaAvailableOf(MSXWalletSpotViewModel model, String currency) {
    final asset = _rwaAssetOf(model, currency);
    final amount = asset?.availableAmount;
    if (Decimal.tryParse(amount ?? '') == null) {
      return '0';
    }
    return amount!;
  }

  /// 提现详情页路由。币种名可能是中文或带符号（如「赎回代币」），需要编码。
  static String withdrawMainLocation({
    required String path,
    required int type,
    required String currency,
  }) {
    return '$path?type=$type&coin=${Uri.encodeComponent(currency)}';
  }

  /// 选币页列表：资金账户只取 USDT，RWA 现货只取非 USDT。
  /// 任一份余额为 null（请求或解析失败）时只合并另一份；只保留可用额大于 0 的币。
  /// 按可用额折 U 从高到低排序；[convertUsdt] 把折 U 换成法币展示值，失败返回 null。
  static List<MSXWalletUserBalanceModel> mergeBalances({
    required MSXFundAccountBalances? fund,
    required MSXWalletSpotViewModel? rwa,
    required List<MSXCurrencyConfig>? spotConfigs,
    required List<MSXCurrencyConfig>? rwaConfigs,
    required String fiatUnit,
    required String? Function(String usdtAmount) convertUsdt,
  }) {
    final drafts = <_WithdrawBalanceDraft>[];

    // 资金账户：只有 USDT，可用额为 walletBalance，折 U 即自身。
    final fundAsset = fund?.assetOf(fundCurrency);
    final fundAvailable = _positive(fundAsset?.walletBalance);
    if (fundAsset != null && fundAvailable != null) {
      drafts.add(_WithdrawBalanceDraft(
        usdtValue: fundAvailable,
        model: _buildModel(
          currency: fundAsset.currency,
          currencyId: fundAsset.currencyId,
          available: fundAsset.walletBalance!,
          total: fundAsset.totalAmount,
          frozen: fundAsset.frozen,
          usdtValue: fundAvailable,
          config: configOf(
            fundAsset.currency,
            spotConfigs: spotConfigs,
            rwaConfigs: rwaConfigs,
          ),
          fiatUnit: fiatUnit,
          convertUsdt: convertUsdt,
        ),
      ));
    }

    // RWA 现货：排除 USDT（USDT 以资金账户为准），同一币种只取第一条。
    final used = <String>{};
    for (final asset in rwa?.assets ?? const <MSXAsset?>[]) {
      final currency = asset?.currency?.trim() ?? '';
      final key = _key(currency);
      if (key.isEmpty || usesFundAccount(key) || !used.add(key)) {
        continue;
      }
      final available = _positive(asset!.availableAmount);
      if (available == null) {
        continue;
      }
      final usdtValue = _availableUsdtValue(
        available: available,
        total: asset.totalAmount,
        totalUsdt: asset.convertUsdtAmount,
      );
      drafts.add(_WithdrawBalanceDraft(
        usdtValue: usdtValue ?? Decimal.zero,
        model: _buildModel(
          currency: currency,
          currencyId: asset.currencyId,
          available: asset.availableAmount!,
          total: asset.totalAmount,
          frozen: asset.frozenAmount,
          usdtValue: usdtValue,
          config: configOf(
            currency,
            spotConfigs: spotConfigs,
            rwaConfigs: rwaConfigs,
          ),
          fiatUnit: fiatUnit,
          convertUsdt: convertUsdt,
        ),
      ));
    }

    drafts.sort((a, b) => b.usdtValue.compareTo(a.usdtValue));
    return [for (final draft in drafts) draft.model];
  }

  static MSXWalletUserBalanceModel _buildModel({
    required String currency,
    required int? currencyId,
    required String available,
    required String? total,
    required String? frozen,
    required Decimal? usdtValue,
    required MSXCurrencyConfig? config,
    required String fiatUnit,
    required String? Function(String usdtAmount) convertUsdt,
  }) {
    final base = MSXWalletUserBalanceModel(
      coinName: currency,
      coinLogo: null,
      coinFullName: null,
      coinId: currencyId?.toString(),
      coinPrecision: null,
      coinAvailableAmount: available,
      coinTotal: total ?? available,
      coinConvertAmount: '0',
      coinConvert: fiatUnit,
      frozenAmount: frozen ?? '0',
      freeze: frozen ?? '0',
    );
    // 配置缺失时保留余额返回的符号，页面用默认图标和大写符号展示，且不当作下线。
    final model = config == null ? base : base.withCurrencyConfig(config);
    model.coinAvailableConvertAmount =
        usdtValue == null ? null : convertUsdt(usdtValue.toString());
    return model;
  }

  /// RWA 余额只给总量折 U，可用额折 U 按可用占总量的比例折算。
  /// 总量或折 U 无法解析、总量为 0 时返回 null，页面显示 --。
  static Decimal? _availableUsdtValue({
    required Decimal available,
    required String? total,
    required String? totalUsdt,
  }) {
    final totalAmount = Decimal.tryParse(total ?? '');
    final totalUsdtAmount = Decimal.tryParse(totalUsdt ?? '');
    if (totalAmount == null ||
        totalUsdtAmount == null ||
        totalAmount <= Decimal.zero) {
      return null;
    }
    if (available == totalAmount) {
      return totalUsdtAmount;
    }
    return (totalUsdtAmount * available / totalAmount)
        .toDecimal(scaleOnInfinitePrecision: 8);
  }

  static MSXAsset? _rwaAssetOf(MSXWalletSpotViewModel model, String currency) {
    final key = _key(currency);
    for (final asset in model.assets ?? const <MSXAsset?>[]) {
      if (_key(asset?.currency) == key) {
        return asset;
      }
    }
    return null;
  }

  static Decimal? _positive(String? amount) {
    final value = Decimal.tryParse(amount ?? '');
    if (value == null || value <= Decimal.zero) {
      return null;
    }
    return value;
  }

  static String _key(String? currency) => currency?.trim().toLowerCase() ?? '';
}

enum MSXWithdrawMainBody { loading, suspended, form }

class _WithdrawBalanceDraft {
  const _WithdrawBalanceDraft({required this.usdtValue, required this.model});

  final Decimal usdtValue;
  final MSXWalletUserBalanceModel model;
}
