import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';

/// 合约弹层打开时停在一级「全部」。自选在最前，但不作为默认项。
int resolveFutureDrawerInitialTabIndex({
  required List<MSXQuotaItemModel> tabs,
}) {
  final allIndex = tabs.indexWhere(
    (tab) => tab.id == MSXQuotaItemIdEnum.all.value,
  );
  if (allIndex >= 0) {
    return allIndex;
  }
  return 0;
}
