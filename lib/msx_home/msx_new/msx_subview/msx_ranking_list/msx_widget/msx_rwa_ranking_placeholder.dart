import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_quota/msx_quota_product_tab_order.dart';

/// RWA榜单暂未接入首页排行接口时保持产品隔离，并提示现货的真实可用状态。
class MSXRwaRankingPlaceholder extends StatelessWidget {
  const MSXRwaRankingPlaceholder({
    super.key,
    required this.productTab,
  });

  final MSXQuotaProductTab productTab;

  @override
  Widget build(BuildContext context) {
    final message = productTab == MSXQuotaProductTab.rwaSpot
        ? context.l10n().home_rwa_spot_pending
        : context.l10n().no_data;
    return Expanded(
      child: Center(
        child: Text(
          message,
        ),
      ),
    );
  }
}
