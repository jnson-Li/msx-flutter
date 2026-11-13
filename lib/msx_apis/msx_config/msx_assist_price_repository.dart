import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXAssistPriceRepository {
  MSXAssistPriceRepository._internal();

  static final MSXAssistPriceRepository _singleton =
      MSXAssistPriceRepository._internal();

  factory MSXAssistPriceRepository() => _singleton;

  final fiatConfigs = [
    {'key': 'btc', 'name': 'BTC', 'note': '฿', 'decimal': '8'},
    {'key': 'eth', 'name': 'ETH', 'note': 'E', 'decimal': '4'},
    {'key': 'usd', 'name': 'USD', 'note': '\$', 'decimal': '2'},
    {'key': 'cny', 'name': 'CNY', 'note': '￥', 'decimal': '2'},
    {'key': 'krw', 'name': 'KRW', 'note': '₩', 'decimal': '0'},
    {'key': 'inr', 'name': 'INR', 'note': '₹', 'decimal': '2'},
    {'key': 'idr', 'name': 'IDR', 'note': 'Rp', 'decimal': '2'},
    {'key': 'pbp', 'name': 'PHP', 'note': '₱', 'decimal': '2'},
    {'key': 'khr', 'name': 'KHR', 'note': '៛', 'decimal': '2'},
    {'key': 'myr', 'name': 'MYR', 'note': 'RM', 'decimal': '2'},
    {'key': 'jpy', 'name': 'JPY', 'note': '¥', 'decimal': '2'},
    {'key': 'eur', 'name': 'EUR', 'note': '€', 'decimal': '2'},
    {'key': 'thb', 'name': 'THB', 'note': '฿', 'decimal': '2'},
    {'key': 'vnd', 'name': 'VND', 'note': '₫', 'decimal': '2'},
    {'key': 'try', 'name': 'TRY', 'note': '₺', 'decimal': '2'},
    {'key': 'hkd', 'name': 'HKD', 'note': 'HK\$', 'decimal': '2'}
  ];

  bool _isLoading = false;
  DateTime _lastUpdateTime = DateTime.now();

  Map _cacheAssistPrice = {};

  ///从本地缓存中拿一下市场配置
  void getSPSAssistPrice() {


    final value = MSXConfigPrefs.getCurrencyConvert();
    if (value != null) {
      _cacheAssistPrice = value;
    }
  }

  /// 更新折算价格
  void updateAssistPrice() {
    _isLoading = true;
    const converts =
        'btc,usdt,usd,inr,idr,cny,krw,jpy,hkd,eur,thb,vnd,try,myr';
    MSXFinanceRepository().getCurrencyConvert(converts: converts).then((value) {
      _isLoading = false;

      _cacheAssistPrice = value ?? {};
      MSXConfigPrefs.setCurrencyConvert(currencyConvert: value ?? {});

      _lastUpdateTime = DateTime.now();
    }).onError((error, stackTrace) {
      _isLoading = false;
      logger.e(error.toString());
    });
  }

  bool _detectCacheDataIsAvailable() {
    if (_cacheAssistPrice.isEmpty) {
      if (_isLoading == false) {
        updateAssistPrice();
      }
      return false;
    } else {
      if (DateTime.now().difference(_lastUpdateTime).inSeconds > 10) {
        if (_isLoading == false) {
          updateAssistPrice();
        }
      }
      return true;
    }
  }

  /// 获取法币符号
  /// - Parameter coin: 法币
  String? getFiatSymbol(String coin) {
    final config = fiatConfigs
        .firstWhereOrNull((element) => element['name'] == coin.toUpperCase());
    return config?['note'];
  }

  // 获取法币小数位
  int getFiatDecimal({required String coin}) {
    final config = fiatConfigs
        .firstWhereOrNull((element) => element['name'] == coin.toUpperCase());
    return config?['decimal']?.toInt() ?? 8;
  }

  /// 计算折合价
  /// - Parameters:
  ///   - coin: 币种
  ///   - amount: 数量
  ///   - fiat: 法币
  /// - Returns: 返回 double 类型数字
  double? calculateConvertPrice(
      {required String coin, required String amount, String? fiat}) {
    if (_detectCacheDataIsAvailable()) {
      final convert = _cacheAssistPrice[coin.toLowerCase()];
      if (convert is Map) {
        final cacheFiat = kGlobalRef.read(fiatConvertProvider);
        final fiatSymbol = fiat ?? cacheFiat;

        final fiatPrice = convert[fiatSymbol.toLowerCase()];
        final result = fiatPrice.toString().decimal * amount.decimal;
        return result.toDouble();
      }
    }
    return null;
  }

  /// 划转列表使用原始十进制折算值，在展示边界按现有有效位数规则处理。
  String? calculateTransferConvertAmount({
    required String coin,
    required String amount,
    required String fiat,
  }) {
    if (!_detectCacheDataIsAvailable()) return null;
    final rates = _cacheAssistPrice[coin.toLowerCase()];
    if (rates is! Map) return null;
    final rate = rates[fiat.toLowerCase()];
    return formatTransferConvertAmount(rate, amount);
  }

  @visibleForTesting
  static String? formatTransferConvertAmount(Object? rate, String amount) {
    // 汇率缓存兼容接口已解码的数字；字符串和整数全程保留原精度。
    final price = msxMoneyDecimal(rate is double && rate.isFinite ? rate.toString() : rate);
    final quantity = msxMoneyDecimal(amount);
    if (price == null || quantity == null) return null;
    final converted = price * quantity;
    if (converted == Decimal.zero) {
      return converted.toString().toDecimalString(minDigits: 2, scale: 2);
    }
    var scale = 2;
    for (var threshold = Decimal.one;
        scale < 18 && converted.abs() < threshold;
        threshold = threshold.shift(-1)) {
      scale++;
    }
    return converted.toString().toDecimalString(
        scale: scale, mode: MSXRoundingMode.floor);
  }

  /// 计算折合价字符串
  String? calculateConvertPriceSting(
      {required String coin, required String amount, String? fiat, bool isNeedGroupSeparator = true,}) {
    final price = calculateConvertPrice(coin: coin, amount: amount, fiat: fiat);
    return price?.toLengthDecimalString(mode: MSXRoundingMode.floor, isNeedGroupSeparator: isNeedGroupSeparator);
  }
}
