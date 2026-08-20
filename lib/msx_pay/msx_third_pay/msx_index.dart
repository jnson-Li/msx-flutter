import 'package:msx/msx_pay/msx_third_pay/msx_third_pay_order.dart';
import 'package:go_router/go_router.dart';

class MSXThirdPayRouters {
 
  static const thirdPayOrderPath = '/third-pay-order';
 
  static String getThirdPayOrderPath(
      String channel,
      String channelId,
      String chainId,
      String tradeType,
      String methodId,
      String method,
      String fiatId,
      String fiat,
      String cryptoId,
      String crypto,
      String chainIds,
      String amount) {
    return "$thirdPayOrderPath?channel=$channel&channelId=$channelId&chainId=$chainId&tradeType=$tradeType&methodId=$methodId&method=$method&fiatId=$fiatId&fiat=$fiat&cryptoId=$cryptoId&crypto=$crypto&chainIds=$chainIds&amount=$amount";
  }

  static final routersList = [
    
    GoRoute(
      path: thirdPayOrderPath,
      builder: (context, state) {
        String channel = state.queryParams['channel'] ?? '';
        String channelId = state.queryParams['channelId'] ?? '';
        String chainId = state.queryParams['chainId'] ?? '';
        String tradeType = state.queryParams['tradeType'] ?? '';

        String methodId = state.queryParams['methodId'] ?? '';
        String method = state.queryParams['method'] ?? '';
        String fiatId = state.queryParams['fiatId'] ?? '';
        String fiat = state.queryParams['fiat'] ?? '';
        String cryptoId = state.queryParams['cryptoId'] ?? '';
        String crypto = state.queryParams['crypto'] ?? '';
        String chainIds = state.queryParams['chainIds'] ?? '';
        String amount = state.queryParams['amount'] ?? '';

        return MSXThirdPayOrder(
            channel: channel,
            channelId: channelId,
            chainId: chainId,
            tradeType: tradeType,
            methodId: methodId,
            method: method,
            fiatId: fiatId,
            fiat: fiat,
            cryptoId: cryptoId,
            crypto: crypto,
            chainIds: chainIds,
            amount: amount);
      },
    ),
  ];
}
