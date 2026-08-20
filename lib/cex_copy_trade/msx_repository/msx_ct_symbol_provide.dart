import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';

import 'package:msx/cex_copy_trade/msx_repository/msx_copy_futures_repository.dart';

class MSXCoinSymbolModel {
  String coin = '';
  int actualPrecision = 0;
  int displayPrecision = 0;
  String spotCoin = '';

  MSXCoinSymbolModel.fromMap(Map<String, dynamic> data) {
    coin = data['coin'];
    actualPrecision = tryParseToInt(data['actualPrecision']) ?? 2;
    displayPrecision = tryParseToInt(data['displayPrecision']) ?? 2;
    spotCoin = data['spotCoin'];
  }
}

// final usdtPrecisionProvider = StateProvider<int>((ref) => 2);
// final actualPrecisionProvider = StateProvider<int>((ref) => 2);

/// 计价币列表
final coinSymbolsUTypeProvider = StateProvider<List<MSXCoinSymbolModel>>((ref) => []);

/// 请求
fetchCoinSymbolList() {
  MSXCopyFuturesRepository.allUTypeCoinSymbolCoins().then((value) {
    if (value != null) {
      final ref = kGlobalRef;
      ref.read(coinSymbolsUTypeProvider.notifier).update((state) => value);
      getUsdtCoinPrecision();
    }
  });
}

int getUsdtCoinPrecision() {
  final ref = kGlobalRef;
  final list = ref.read(coinSymbolsUTypeProvider);
  if (list.length == 0) {
    return 2;
  }
  final coinModel = list.firstWhere((element) => element.coin == 'usdt');
  int displayPrecision = coinModel.displayPrecision;
  // ref.read(usdtPrecisionProvider.notifier).update((state) => displayPrecision);
  return displayPrecision;
}

int getUsdtCoinActualPrecision() {
  final ref = kGlobalRef;
  final list = ref.read(coinSymbolsUTypeProvider);
  if (list.length == 0) {
    return 2;
  }
  final coinModel = list.firstWhere((element) => element.coin == 'usdt');
  int actualPrecision = coinModel.actualPrecision;
  // ref.read(actualPrecisionProvider.notifier).update((state) => actualPrecision);
  return actualPrecision;
}

int getCoinPrecision(String coin) {
  final ref = kGlobalRef;
  final list = ref.read(coinSymbolsUTypeProvider);
  final coinModel = list.firstWhere((element) => element.coin == coin);
  return coinModel.displayPrecision;
}
