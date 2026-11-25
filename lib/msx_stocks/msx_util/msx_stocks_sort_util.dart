
import 'package:dartx/dartx.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

/// 股票排序工具类
class MSXStocksSortUtil {


  ///对传入的数据列表进行对应的排序,sortDefault:对默认列表是否进行权重排序
  static List<MSXStocksMarketModel> sortLists({required MSXQuotaSortTypeEnum type, required List<MSXStocksMarketModel> sortList}) {
    List<MSXStocksMarketModel> sourceList = List.from(sortList);
    switch (type) {
      case MSXQuotaSortTypeEnum.none:
        break;
      case MSXQuotaSortTypeEnum.nameUp:
        sourceList.sort((i, j) {
          MSXSpotMarketConfig a = i.symbol;
          MSXSpotMarketConfig b = j.symbol;

          if (a.symbol == null && b.symbol == null) {
            return 0;
          } else if (a.symbol == null) {
            return 1;
          } else if (b.symbol == null) {
            return -1;
          } else {
            return a.symbol!.compareTo(b.symbol!);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.volUp:
        sourceList.sort((i, j) {
          double? aTradingVolume =
          i.ticker.value?.volume?.toDoubleOrNull();
          double? bTradingVolume =
          j.ticker.value?.volume?.toDoubleOrNull();

          if (aTradingVolume == null && bTradingVolume == null) {
            return 0;
          } else if (aTradingVolume == null) {
            return 1;
          } else if (bTradingVolume == null) {
            return -1;
          } else {
            return aTradingVolume.compareTo(bTradingVolume);
          }
        },
        );
        break;
      case MSXQuotaSortTypeEnum.lastUp:
        sourceList.sort((i, j) {
          double? aPrice =
          i.ticker.value?.close?.toDoubleOrNull();
          double? bPrice =
          j.ticker.value?.close?.toDoubleOrNull();

          if (aPrice == null && bPrice == null) {
            return 0;
          } else if (aPrice == null) {
            return 1;
          } else if (bPrice == null) {
            return -1;
          } else {
            return aPrice.compareTo(bPrice);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.crUp:
        sourceList.sort((i, j) {
          double? aPriceChange =
          i.ticker.value?.changeRate?.toDoubleOrNull();
          double? bPriceChange =
          j.ticker.value?.changeRate?.toDoubleOrNull();

          if (aPriceChange == null && bPriceChange == null) {
            return 0;
          } else if (aPriceChange == null) {
            return 1;
          } else if (bPriceChange == null) {
            return -1;
          } else {
            return aPriceChange.compareTo(bPriceChange);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.nameDown:
        sourceList.sort((i, j) {
          MSXSpotMarketConfig a = i.symbol;
          MSXSpotMarketConfig b = j.symbol;
          if (a.symbol == null && b.symbol == null) {
            return 0;
          } else if (a.symbol == null) {
            return 1;
          } else if (b.symbol == null) {
            return -1;
          } else {
            return b.symbol!.compareTo(a.symbol!);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.volDown:
        sourceList.sort((i, j) {
          double? aTradingVolume =
          i.ticker.value?.volume?.toDoubleOrNull();
          double? bTradingVolume =
          j.ticker.value?.volume?.toDoubleOrNull();

          if (aTradingVolume == null && bTradingVolume == null) {
            return 0;
          } else if (aTradingVolume == null) {
            return 1;
          } else if (bTradingVolume == null) {
            return -1;
          } else {
            return bTradingVolume.compareTo(aTradingVolume);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.lastDown:
        sourceList.sort((i, j) {
          double? aPrice =
          i.ticker.value?.close?.toDoubleOrNull();
          double? bPrice =
          j.ticker.value?.close?.toDoubleOrNull();

          if (aPrice == null && bPrice == null) {
            return 0;
          } else if (aPrice == null) {
            return 1;
          } else if (bPrice == null) {
            return -1;
          } else {
            return bPrice.compareTo(aPrice);
          }
        });
        break;
      case MSXQuotaSortTypeEnum.crDown:
        sourceList.sort((i, j) {
          double? aPriceChange =
          i.ticker.value?.changeRate?.toDoubleOrNull();
          double? bPriceChange =
          j.ticker.value?.changeRate?.toDoubleOrNull();

          if (aPriceChange == null && bPriceChange == null) {
            return 0;
          } else if (aPriceChange == null) {
            return 1;
          } else if (bPriceChange == null) {
            return -1;
          } else {
            return bPriceChange.compareTo(aPriceChange);
          }
        });
        break;
    }
    return sourceList;
  }

}