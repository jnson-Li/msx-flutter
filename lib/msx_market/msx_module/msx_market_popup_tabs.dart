import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';

/// 币对弹层的 Tab：自选在最前，后面只保留当前市场自己的板块。
List<MSXQuotaItemModel> msxMarketPopupTabs(List<MSXQuotaItemModel> plates) {
  final markets = plates
      .where((plate) => plate.id != MSXQuotaItemIdEnum.optional.value)
      .toList();
  return [
    MSXQuotaItemModel(id: MSXQuotaItemIdEnum.optional.value),
    ...markets,
  ];
}

/// 弹层默认停在当前市场的第一个板块，自选留在左侧可切过去。
int msxMarketPopupInitialTabIndex(List<MSXQuotaItemModel> tabs) {
  if (tabs.length <= 1) {
    return 0;
  }
  if (tabs.first.id == MSXQuotaItemIdEnum.optional.value) {
    return 1;
  }
  return 0;
}
