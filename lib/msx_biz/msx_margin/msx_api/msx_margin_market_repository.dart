import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_margin/msx_model/msx_margin_market_model.dart';

class MSXMarginMarketRepository {
  ///杠杆市场资金
  String marginAsset = "/ex/spot/balance/lever/balance";

  /// 获取杠杆资产列表，需要延迟1000毫秒，接口杠杆资金更新不及时
  Future<MSXMarginMarketAmountBean?> getMarginAmount(String symbol,
      {bool? ifDelayed = false}) async {
    final convert = MSXConvertRepository().currency;
    // 延迟执行1000毫秒
    if (ifDelayed != null && ifDelayed) {
      await Future.delayed(const Duration(milliseconds: 1000));
    }
    final resultJson = await MSXRequest().get(
        path: marginAsset,
        queryParameters: {"symbol": symbol, "convert": convert.toLowerCase()},
    );
    if (resultJson == null) {
      return null;
    } else {
      return MSXMarginMarketAmountBean.fromJson(resultJson);
    }
  }

  //币种金额转化折合价 同步计算
  String? getCoinConvertAmountRightNow(
      String coinName, String coinAmount) {
    return MSXAssistPriceRepository().calculateConvertPriceSting(coin: coinName, amount: coinAmount,fiat: MSXConvertRepository().currency);
  }
}
