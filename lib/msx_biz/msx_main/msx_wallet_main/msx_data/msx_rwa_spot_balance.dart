import 'package:decimal/decimal.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

/// RWA 现货资产行。余额和 `assetType=rwa` 的币种配置按符号合并后的展示数据。
class MSXRwaSpotAssetRow {
  const MSXRwaSpotAssetRow({
    required this.currency,
    required this.title,
    required this.fullName,
    required this.logo,
    required this.asset,
  });

  /// 币种符号，保留接口原值。
  final String currency;

  /// 主标题。有展示名用展示名，否则用大写符号。
  final String title;

  /// 币种全称。没有配置时为空。
  final String fullName;

  /// 币种 logo。没有配置或地址为空时为 null，页面用默认图标。
  final String? logo;

  final MSXAsset asset;
}

/// RWA 现货 `/ex/spot/balance/rwa/balances` 的解析，以及和 RWA 币种配置的合并。
/// 响应结构和现货 balances 相同。配置失败时列表只使用余额返回的资产。
class MSXRwaSpotBalanceDisplay {
  static const failedText = MSXNewFundingBalanceDisplay.failedText;

  static const _amountKeys = [
    'frozenAmount',
    'availableAmount',
    'totalAmount',
    'convertBtcAmount',
    'convertUsdtAmount',
    'freeze',
    'copyTrade',
    'lock',
    'trade',
    'withdraw',
  ];

  /// [json] 是接口 data。折 U 缺失或不是数字时返回 null，页面显示 --。
  static MSXWalletSpotViewModel? tryParse(Object? json) {
    if (json is! Map) {
      return null;
    }
    // 金额字段统一成字符串，再交给现货模型。折 U 无法解析则整份失败。
    final raw = Map<String, dynamic>.from(json);
    raw['totalUsdtAmount'] = raw['totalUsdtAmount']?.toString();
    if (raw['totalBtcAmount'] != null) {
      raw['totalBtcAmount'] = raw['totalBtcAmount'].toString();
    }
    final assets = raw['assets'];
    if (assets is List) {
      raw['assets'] = [
        for (final item in assets)
          if (item is Map) _stringAmountAsset(Map<String, dynamic>.from(item)),
      ];
    }
    final model = MSXWalletSpotViewModel.fromJson(raw);
    if (Decimal.tryParse(model.totalUsdtAmount ?? '') == null) {
      return null;
    }
    return model;
  }

  /// 余额成功后才合并。上架配置补 0 余额占位；余额里的币始终保留。
  /// 有余额的在前，按折 U 从高到低；0 余额在后，按权重从高到低。
  /// 配置为空时只展示余额币，不补 logo 和占位。
  static List<MSXRwaSpotAssetRow> visibleAssets({
    required List<MSXAsset?>? assets,
    required List<MSXCurrencyConfig>? currencies,
    required bool hideZeroBalance,
    required String searchKeyword,
  }) {
    final keyword = searchKeyword.trim().toLowerCase();
    final configByCurrency = _configByCurrency(currencies);
    final used = <String>{};
    final funded = <_RwaAssetDraft>[];
    final zeros = <_RwaAssetDraft>[];

    for (final asset in assets ?? const <MSXAsset?>[]) {
      final draft = _draftFromBalance(asset, configByCurrency, used);
      if (draft == null) {
        continue;
      }
      if (draft.isZero) {
        zeros.add(draft);
      } else {
        funded.add(draft);
      }
    }
    // 占位只来自上架配置，且不能盖掉余额里已经出现的币。
    for (final config in currencies ?? const <MSXCurrencyConfig>[]) {
      final draft = _draftFromConfig(config, used);
      if (draft != null) {
        zeros.add(draft);
      }
    }

    funded.sort(_compareFunded);
    zeros.sort(_compareZero);

    final visible = <MSXRwaSpotAssetRow>[];
    for (final draft in [...funded, ...zeros]) {
      if (hideZeroBalance && draft.isZero) {
        continue;
      }
      if (keyword.isNotEmpty && !_matches(keyword, draft)) {
        continue;
      }
      visible.add(draft.row);
    }
    return visible;
  }

  /// RWA 现货 USDT 可用额。没有该币或金额无法解析时按 0，供划转可转数量使用。
  static String usdtAvailableAmount(MSXWalletSpotViewModel model) {
    for (final asset in model.assets ?? const <MSXAsset?>[]) {
      if (asset?.currency?.trim().toLowerCase() != 'usdt') {
        continue;
      }
      final amount = asset?.availableAmount;
      if (Decimal.tryParse(amount ?? '') == null) {
        return '0';
      }
      return amount!;
    }
    return '0';
  }

  /// 资产行是否展示法币折合。和币币现货一致，折合为 0 时不展示；
  /// 换算失败（null 或空）仍展示，由页面显示 --，不把失败当成 0 隐藏。
  static bool showRowFiat(String? converted) {
    if (converted == null || converted.isEmpty) {
      return true;
    }
    return !MSXNewFundingBalanceDisplay.isZero(converted);
  }

  /// 失败显示 --。USDT 计价用折 U，BTC 计价用折 BTC；折 BTC 缺失只让头部显示 --。
  static String headerAmount({
    required MSXNewFundingBalanceKind kind,
    required String? totalUsdtAmount,
    required String? totalBtcAmount,
    required bool pricingInBtc,
    required String usdtZeroText,
    required String btcZeroText,
    required String Function(String amount) format,
  }) {
    final usdtText = MSXNewFundingBalanceDisplay.usdtText(
      kind: kind,
      availableAmount: totalUsdtAmount,
      zeroText: usdtZeroText,
      format: format,
    );
    String? btcConverted;
    if (kind == MSXNewFundingBalanceKind.success &&
        Decimal.tryParse(totalBtcAmount ?? '') != null) {
      btcConverted = format(totalBtcAmount!);
    }
    return MSXNewFundingBalanceDisplay.headerAmount(
      kind: kind,
      usdtText: usdtText,
      pricingInBtc: pricingInBtc,
      btcConverted: btcConverted,
      btcZeroText: btcZeroText,
    );
  }

  static Map<String, dynamic> _stringAmountAsset(Map<String, dynamic> asset) {
    for (final key in _amountKeys) {
      if (asset[key] != null) {
        asset[key] = asset[key].toString();
      }
    }
    if (asset['currency'] != null) {
      asset['currency'] = asset['currency'].toString();
    }
    return asset;
  }

  /// 同一符号保留第一条，供余额行补 logo 和全称。
  static Map<String, MSXCurrencyConfig> _configByCurrency(
    List<MSXCurrencyConfig>? currencies,
  ) {
    final configs = <String, MSXCurrencyConfig>{};
    for (final config in currencies ?? const <MSXCurrencyConfig>[]) {
      final key = _currencyKey(config.currency);
      if (key.isEmpty || configs.containsKey(key)) {
        continue;
      }
      configs[key] = config;
    }
    return configs;
  }

  static _RwaAssetDraft? _draftFromBalance(
    MSXAsset? asset,
    Map<String, MSXCurrencyConfig> configByCurrency,
    Set<String> used,
  ) {
    if (asset == null) {
      return null;
    }
    final currency = asset.currency?.trim() ?? '';
    final key = _currencyKey(currency);
    if (key.isEmpty || !used.add(key)) {
      return null;
    }
    return _RwaAssetDraft.from(
      currency: currency,
      asset: asset,
      config: configByCurrency[key],
    );
  }

  /// 下架或未标记上架的配置不生成占位。余额里已有的币也不再补一行。
  static _RwaAssetDraft? _draftFromConfig(
    MSXCurrencyConfig config,
    Set<String> used,
  ) {
    if (config.isListing != 1) {
      return null;
    }
    final currency = config.currency?.trim() ?? '';
    final key = _currencyKey(currency);
    if (key.isEmpty || !used.add(key)) {
      return null;
    }
    return _RwaAssetDraft.from(
      currency: currency,
      asset: MSXAsset(
        currency: currency,
        currencyId: config.id,
        totalAmount: '0',
        availableAmount: '0',
        frozenAmount: '0',
        convertUsdtAmount: '0',
        convertBtcAmount: '0',
      ),
      config: config,
    );
  }

  static int _compareFunded(_RwaAssetDraft a, _RwaAssetDraft b) {
    final byAmount = b.convertUsdt.compareTo(a.convertUsdt);
    if (byAmount != 0) {
      return byAmount;
    }
    return _currencyKey(a.currency).compareTo(_currencyKey(b.currency));
  }

  static int _compareZero(_RwaAssetDraft a, _RwaAssetDraft b) {
    final byWeight = b.weight.compareTo(a.weight);
    if (byWeight != 0) {
      return byWeight;
    }
    return _currencyKey(a.currency).compareTo(_currencyKey(b.currency));
  }

  static bool _matches(String keyword, _RwaAssetDraft draft) {
    return draft.currency.toLowerCase().contains(keyword) ||
        draft.displayName.toLowerCase().contains(keyword) ||
        draft.fullName.toLowerCase().contains(keyword);
  }

  static String _currencyKey(String? currency) {
    return currency?.trim().toLowerCase() ?? '';
  }
}

class _RwaAssetDraft {
  const _RwaAssetDraft({
    required this.currency,
    required this.displayName,
    required this.fullName,
    required this.weight,
    required this.convertUsdt,
    required this.isZero,
    required this.row,
  });

  final String currency;
  final String displayName;
  final String fullName;
  final int weight;
  final Decimal convertUsdt;
  final bool isZero;
  final MSXRwaSpotAssetRow row;

  factory _RwaAssetDraft.from({
    required String currency,
    required MSXAsset asset,
    required MSXCurrencyConfig? config,
  }) {
    final displayName = config?.displayName?.trim() ?? '';
    final fullName = config?.fullName?.trim() ?? '';
    final logo = config?.logo?.trim() ?? '';
    return _RwaAssetDraft(
      currency: currency,
      displayName: displayName,
      fullName: fullName,
      weight: config?.weight ?? 0,
      convertUsdt:
          Decimal.tryParse(asset.convertUsdtAmount ?? '') ?? Decimal.zero,
      isZero: MSXNewFundingBalanceDisplay.isZero(asset.totalAmount),
      row: MSXRwaSpotAssetRow(
        currency: currency,
        title: displayName.isNotEmpty ? displayName : currency.toUpperCase(),
        fullName: fullName,
        logo: logo.isEmpty ? null : logo,
        asset: asset,
      ),
    );
  }
}
