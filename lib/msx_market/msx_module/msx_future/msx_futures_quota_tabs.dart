import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';

/// 合约行情板块。
///
/// 行情页和交易、K 线弹层都把「全部」放在一级板块前面。
/// 弹层再在最前面加「自选」。二级板块只保留接口返回的子板块。
List<MSXQuotaItemModel> buildMSXFuturesQuotaTabs({
  required List<CexFuturesPlate> plates,
  required bool isPopup,
  required MSXQuotaItemModel allTab,
  MSXQuotaItemModel? optionalTab,
}) {
  final tabList = <MSXQuotaItemModel>[];
  for (final element in plates) {
    final subPlates = <MSXQuotaItemModel>[
      for (final child in element.subPlates ?? const <CexFuturesPlate>[])
        MSXQuotaItemModel(
          name: child.plate,
          id: child.id.toString(),
          plateCode: child.plateCode,
        ),
    ];
    tabList.add(
      MSXQuotaItemModel(
        name: element.plate,
        id: element.id.toString(),
        plateCode: element.plateCode,
        subplates: subPlates,
      ),
    );
  }

  // 板块为空时仍保留一级「全部」，弹层顺序是自选、全部。
  tabList.insert(0, allTab);
  if (isPopup && optionalTab != null) {
    tabList.insert(0, optionalTab);
  }
  return tabList;
}

/// 外部跳转要落到的合约板块下标。找不到时返回 -1，调用方保持当前 Tab。
///
/// 行情页和弹层的 `thirdTab=all` 都对应一级「全部」。
int msxFuturesQuotaTabIndex({
  required List<MSXQuotaItemModel> tabs,
  required String? secondTab,
  required String? thirdTab,
}) {
  if (tabs.isEmpty) {
    return -1;
  }
  if (thirdTab == 'all') {
    final allIndex = tabs.indexWhere(
      (tab) => tab.id == MSXQuotaItemIdEnum.all.value,
    );
    if (allIndex >= 0) {
      return allIndex;
    }
  }
  if (secondTab == 'U_BASED' || secondTab == 'usd-m') {
    return tabs.indexWhere((tab) => tab.plateCode == 'U_BASED');
  }
  return -1;
}
