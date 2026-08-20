import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';

import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';

///折合币种相关
class MSXConvertRepository {
  MSXConvertRepository._internal();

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
    'INR',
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

  /// 获取显示的法币单位：¥，₩，₹，Rp，$
  String getLegalTenderUnit({String? currency}) {
    var coin = currency ?? _currency;
    return MSXAssistPriceRepository().getFiatSymbol(coin) ?? '\$';
  }

  ///set折合法币
  void setCurrency(String currency) async {
    if (_currencyMap.contains(currency)) {
      _currency = currency;


      MSXMMKVUtil.setString(currencyKey, currency);

      eventBus.fire(MSXCurrencyEvent());
    }
  }

  /// 获取折合法币 (ui页面上一般直接用currency字段，不用这个方法)
  Future<String> getCurrency() async {


    final currency = await MSXMMKVUtil.getString(currencyKey);
    return currency ?? 'USD';
  }
}
