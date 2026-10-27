import 'package:msx/msx_common/msx_common_export.dart';

/// 首页榜单的产品分类。顺序由 [buildMSXQuotaProductTabOrder] 决定。
enum MSXQuotaProductTab { spot, futures, rwaSpot, rwaFutures }

enum MSXQuotaFavoriteSubtab { spot, futures, rwaSpot, rwaFutures }

List<MSXQuotaFavoriteSubtab> buildMSXQuotaFavoriteSubtabOrder({
  required bool showFutures,
}) =>
    [
      MSXQuotaFavoriteSubtab.spot,
      if (showFutures) MSXQuotaFavoriteSubtab.futures,
      MSXQuotaFavoriteSubtab.rwaSpot,
      MSXQuotaFavoriteSubtab.rwaFutures,
    ];

String msxQuotaFavoriteSubtabId(MSXQuotaFavoriteSubtab tab) {
  switch (tab) {
    case MSXQuotaFavoriteSubtab.spot:
      return 'spot';
    case MSXQuotaFavoriteSubtab.futures:
      return 'futures';
    case MSXQuotaFavoriteSubtab.rwaSpot:
      return 'rwaSpot';
    case MSXQuotaFavoriteSubtab.rwaFutures:
      return 'rwaFutures';
  }
}

/// 首页榜单二级 Tab：RWA 现货、RWA 合约、币币现货、币币合约。
/// hideFutures 只去掉币币合约，RWA 合约仍保留。
List<MSXQuotaProductTab> buildMSXQuotaProductTabOrder({
  required bool showFutures,
}) =>
    [
      MSXQuotaProductTab.rwaSpot,
      MSXQuotaProductTab.rwaFutures,
      MSXQuotaProductTab.spot,
      if (showFutures) MSXQuotaProductTab.futures,
    ];

MSXQuotaProductTab? msxQuotaProductTabAt(
  int index, {
  required bool showFutures,
}) {
  final tabs = buildMSXQuotaProductTabOrder(showFutures: showFutures);
  if (index < 0 || index >= tabs.length) return null;
  return tabs[index];
}

String msxQuotaProductTabLabel(
  BuildContext context,
  MSXQuotaProductTab tab,
) {
  switch (tab) {
    case MSXQuotaProductTab.spot:
      return context.l10n().quota_crypto_spot;
    case MSXQuotaProductTab.futures:
      return context.l10n().futures_crypto_contract;
    case MSXQuotaProductTab.rwaSpot:
      return context.l10n().home_rwa_spot;
    case MSXQuotaProductTab.rwaFutures:
      return context.l10n().home_rwa_futures;
  }
}
