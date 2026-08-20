import 'package:msx/msx_biz/msx_launchpad/msx_order/msx_launchpad_order_list_page.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_pad/msx_launchpad_detail_page.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_pad/msx_launchpad_history_page.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';

class MSXLaunchpadRouters {
  // launchpad 详情
  static const launchpadDetail = '/launchpad_detail';

  /// launchpad 历史项目
  static const launchpadHistory = '/launchpad_history';

  /// launchpad 订单
  static const launchpadRecord = '/launchpad_record';

  static Future goLaunchpadDetail(BuildContext context, {required int id, String? name,}) {
    return context.push('$launchpadDetail?id=$id&name=$name');
  }

  static final routersList = [
    GoRoute(
      path: launchpadDetail,
      builder: (context, state) {
        final id = state.queryParams['id'] ?? '';
        final name = state.queryParams['name'] ?? '';
        return MSXLaunchpadDetailPage(id: id, name: name);
      },
    ),
    GoRoute(
      path: launchpadHistory,
      builder: (context, state) {
        return const MSXLaunchpadHistoryPage();
      },
    ),
    GoRoute(
      path: launchpadRecord,
      builder: (context, state) {
        final typeString = state.queryParams['type'] ?? '';
        MSXLaunchpadProductType? type;
        if(typeString == 'DISCOUNT') {
          type = MSXLaunchpadProductType.discount;
        } else if (typeString == 'AIR_DROP'){
          type = MSXLaunchpadProductType.airDrop;
        } else if (typeString == 'EXCEED') {
          type = MSXLaunchpadProductType.overFund;
        }
        return MSXLaunchpadOrderListPage(type: type);
      },
    ),
  ];
}
