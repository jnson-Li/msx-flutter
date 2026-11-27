import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';

/// 现货 newest
extension MSXSpotQuotaNewestExtension on MSXSpotQuotaListController{
  ///过滤最新上线
  List<MSXSpotQuotaListModel> _filterNewestData(
      List<MSXSpotQuotaListModel> originData, int serverTime) {
    // 计算30天前的时间戳
    final thirtyDaysAgo = serverTime - (30 * 24 * 60 * 60 * 1000);

    final filterData = originData.filter((element) {
      // 只保留在线状态的交易对
      if (element.state != MSXSpotMarketState.online.value) {
        return false;
      }
      return true;
    }).sortedByDescending((element) {
      return element.stateTime ?? 0;
    }).filter((element) {
      if (element.stateTime != null && element.stateTime! < thirtyDaysAgo) {
        return false;
      }
      return true;
    });

    spotApiLog(
        '[SpotQuotaList] filterNewestData - filterData ${filterData.length}');

    return filterData.toList();
  }

  /// 过滤即将上线数据
  List<MSXSpotQuotaListModel> _filterUpcomingData(
      List<MSXSpotQuotaListModel> originData, int currentTime) {
    final filterData = originData.filter((element) {
      if (element.state != MSXSpotMarketState.online.value &&
          element.nextState == MSXSpotMarketState.online.value &&
          element.nextStateTime != null) {
        final nextStateTime = element.nextStateTime;
        if (nextStateTime != null && nextStateTime <= currentTime) {
          return false;
        }
        return true;
      }
      return false;
    }).sortedBy((element) {
      return element.nextStateTime ?? 0;
    });
    return filterData.toList();
  }

  /// 处理集合竞价数据
  List<MSXSpotQuotaListModel> _filterListingData(
      List<MSXSpotQuotaListModel> originData, int currentTime) {
    
    final filterData = originData.filter((element) {
      if (element.state != MSXSpotMarketState.online.value &&
          element.isListing == true) {
        return true;
      }
      return false;
    }).sortedByDescending((element) {
      return element.listingEndTime ?? 0;
    });
    return filterData.toList();
  }

  /// 处理最新上线数据的特殊逻辑
  Future<MSXProcessNewestDataResult> processNewestData(
      List<MSXSpotQuotaListModel> originData) async {
    
    // 测试可注入服务器时间。生产环境仍请求现货时间接口，失败时用本机时间。
    var serverTime = newestServerTime != null
        ? await newestServerTime!.call()
        : await MSXSpotRepository().time();
    serverTime = serverTime ?? DateTime.now().millisecondsSinceEpoch;

    final symbolList = _filterNewestData(originData, serverTime);
    final upcomingList = _filterUpcomingData(originData, serverTime);
    final listingList = _filterListingData(originData, serverTime);

    spotApiLog(
        '[SpotQuotaList] filterUpcomingData - upcomingList ${upcomingList.length}');

    return MSXProcessNewestDataResult(
      symbolList: symbolList,
      upcomingList: upcomingList,
      listingList: listingList,
    );
  }
}

/// processNewestData的返回结果
class MSXProcessNewestDataResult {
  final List<MSXSpotQuotaListModel> symbolList;
  final List<MSXSpotQuotaListModel> upcomingList;
  final List<MSXSpotQuotaListModel> listingList;

  MSXProcessNewestDataResult({
    required this.symbolList,
    required this.upcomingList,
    required this.listingList,
  });
}
