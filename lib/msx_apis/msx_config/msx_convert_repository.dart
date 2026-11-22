import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';

import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';

///折合币种相关
class MSXConvertRepository {
  MSXConvertRepository._internal({
    String? Function(String)? read,
    bool Function(String, String)? write,
  })  : _read = read ?? MSXMMKVUtil.getString,
        _write = write ?? MSXMMKVUtil.setString;

  factory MSXConvertRepository.forTesting({
    required String? Function(String) read,
    required bool Function(String, String) write,
  }) => MSXConvertRepository._internal(read: read, write: write);

  final String? Function(String) _read;
  final bool Function(String, String) _write;

  static final MSXConvertRepository _singleton = MSXConvertRepository._internal();

  factory MSXConvertRepository() => _singleton;

  String _currency = 'USD';

  String get currency => _currency;

  final String currencyKey = 'convertCurrency';
  final List<String> _currencyMap = [
    'USD',
    'CNY',
    'HKD',
    'KRW',
    'IDR',
    'PHP',
    'KHR',
    'MYR',
    'EUR',
    'JPY',
    'VND',
    'THB',
    'TRY'
  ];

  /// 获取显示的法币单位：¥，₩，Rp，$
  String getLegalTenderUnit({String? currency}) {
    var coin = currency ?? _currency;
    return MSXAssistPriceRepository().getFiatSymbol(coin) ?? '\$';
  }

  /// 持久化成功后才发布计价币变化。
  bool setCurrency(String currency) {
    if (!_currencyMap.contains(currency) || !_write(currencyKey, currency)) {
      return false;
    }
    _currency = currency;
    eventBus.fire(MSXCurrencyEvent());
    return true;
  }

  /// 获取折合法币 (UI 页面通常读取 currency)。
  Future<String> getCurrency() async {
    final currency = _read(currencyKey);
    // 旧版本选中过 INR 的用户恢复默认计价币。
    return currency?.trim().toUpperCase() == 'INR' ? 'USD' : currency ?? 'USD';
  }
}
