import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';

import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';

class MSXFinanceSearchFilterTool {
  static bool isMatchMyAssets(List<MSXFinanceFilterItem> filterList) {
    bool res = false;
    for (var e in filterList) {
      if (e.type == MSXFinanceFilterItemType.matchMyFund) {
        res = true;
      }
    }
    return res;
  }

  static bool isMatchAvailable(List<MSXFinanceFilterItem> filterList) {
    bool res = false;
    for (var e in filterList) {
      if (e.type == MSXFinanceFilterItemType.onlyShowBuyable) {
        res = true;
      }
    }
    return res;
  }

  /// Group 数组是否为空
  static bool isEmptyGroup({required List<MSXFinanceProductGroup> groupList}) {
    bool flag = true;
    for (var e in groupList) {
      flag = flag && e.isNoProduct;
    }
    return flag;
  }

  /// 根据指定产品类型筛选
  static List<MSXFinanceProductGroup> getProductGroupList({
    required List<MSXFinanceProductGroup> groupList,
    required MSXFinanceFilterItemType filterType,
  }) {
    List<MSXFinanceProductGroup> resList = [];

    final filterList = [MSXFinanceFilterItem(title: "", type: filterType)];
    for (var e in groupList) {
      final group = filterProductGroup(group: e, filterList: filterList);
      if (group.isNoProduct == false) {
        resList.add(group);
      }
    }
    return resList;
  }

  /// 筛选 Group 数组
  static List<MSXFinanceProductGroup> filterProductGroupList({
    required List<MSXFinanceProductGroup> groupList,
    required List<MSXFinanceFilterItem> filterList,
  }) {
    List<MSXFinanceProductGroup> resList = [];

    for (var e in groupList) {
      final group = filterProductGroup(group: e, filterList: filterList);
      resList.add(group);
    }
    for (var filter in filterList) {
      if (filter.type == MSXFinanceFilterItemType.referYearSort) {
        resList.sort(((a, b) => b.maxYearRate.compareTo(a.maxYearRate)));
      }
    }
    return resList;
  }

  /// 筛选 Group
  static MSXFinanceProductGroup filterProductGroup({
    required MSXFinanceProductGroup group,
    required List<MSXFinanceFilterItem> filterList,
  }) {
    final res = MSXFinanceProductGroup.fromMap(group.toMap());
    List<MSXProductCollection> resList = [];

    for (var e in group.productCollections) {
      final collection = filterProductCollection(collection: e, filterList: filterList);
      resList.add(collection);
    }
    res.productCollections = resList;
    return res;
  }

  /// 筛选 Collection
  static MSXProductCollection filterProductCollection({
    required MSXProductCollection collection,
    required List<MSXFinanceFilterItem> filterList,
  }) {
    final res = MSXProductCollection.fromMap(collection.toMap());
    List<MSXFinancialProduct> resList = [];

    for (var product in collection.financialProducts) {
      if (validProduct(product, filterList)) {
        resList.add(product);
      }
    }
    for (var filter in filterList) {
      // 参考年化排序(从高到低)
      if (filter.type == MSXFinanceFilterItemType.referYearSort) {
        resList.sort(((a, b) => b.maxYearRate.compareTo(a.maxYearRate)));
      }
      // 仅显示可购
      if (filter.type == MSXFinanceFilterItemType.onlyShowBuyable) {
        resList = resList.where((e) => e.isCanBuy()).toList();
      }
    }
    res.financialProducts = resList;
    return res;
  }

  static bool validProduct(MSXFinancialProduct product, List<MSXFinanceFilterItem> filterList) {
    return _validProductType(product, filterList) && _validDurationType(product, filterList);
  }

  static bool _validProductType(MSXFinancialProduct product, List<MSXFinanceFilterItem> filterList) {
    final list = filterList.where((e) =>
        e.type == MSXFinanceFilterItemType.lcb ||
        e.type == MSXFinanceFilterItemType.zywk ||
        e.type == MSXFinanceFilterItemType.ysl ||
        e.type == MSXFinanceFilterItemType.shark);
    bool flag = list.isEmpty;
    for (var item in list) {
      final itemValid = validProductAndItem(product, item);
      flag = flag || itemValid;
    }
    return flag;
  }

  static bool _validDurationType(MSXFinancialProduct product, List<MSXFinanceFilterItem> filterList) {
    final list = filterList.where((e) =>
        e.type == MSXFinanceFilterItemType.demandSaving ||
        e.type == MSXFinanceFilterItemType.timeSaving ||
        e.type == MSXFinanceFilterItemType.rush);
    bool flag = list.isEmpty;
    for (var item in list) {
      final itemValid = validProductAndItem(product, item);
      flag = flag || itemValid;
    }
    return flag;
  }

  static bool validProductAndItem(MSXFinancialProduct product, MSXFinanceFilterItem item) {
    switch (item.type) {
      //理财宝
      case MSXFinanceFilterItemType.lcb:
        if (product.categoryType != MSXJCFinanceCategoryType.SAVING) {
          return false;
        }
        break;
      // 质押挖矿
      case MSXFinanceFilterItemType.zywk:
        if (product.categoryType != MSXJCFinanceCategoryType.STAKING) {
          return false;
        }
        break;
      // 云算力
      case MSXFinanceFilterItemType.ysl:
        if (product.categoryType != MSXJCFinanceCategoryType.HASH_RATE) {
          return false;
        }
        break;
      // 鲨鱼鳍
      case MSXFinanceFilterItemType.shark:
        if (product.type != MSXJCFinanceProductType.SHARK_FIN) {
          return false;
        }
        break;
      // 活期
      case MSXFinanceFilterItemType.demandSaving:
        if (product.type != MSXJCFinanceProductType.DEMAND_SAVING) {
          return false;
        }
        break;
      // 定期
      case MSXFinanceFilterItemType.timeSaving:
        if (product.type == MSXJCFinanceProductType.DEMAND_SAVING || product.duration <= 0) {
          return false;
        }
        break;
      // 抢购
      case MSXFinanceFilterItemType.rush:
        if (product.type != MSXJCFinanceProductType.RUSH) {
          return false;
        }
        break;
      default:
    }
    return true;
  }
}
