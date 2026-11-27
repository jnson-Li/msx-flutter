import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 处理NewListing逻辑
extension MSXNewest on MSXFutureQuotaListController {
  ///过滤最新上线
  List<MSXFuturesQuotaListBean> _filterNewestData(
    List<MSXFuturesQuotaListBean> originData,
    int serverTime,
  ) {
    futureApiLog('[FutureQuotaList] filterNewestData - serverTime $serverTime');
    futureApiLog(
        '[FutureQuotaList] filterNewestData - originData ${originData.length}');

    // 计算30天前的时间戳
    final thirtyDaysAgo = serverTime - (30 * 24 * 60 * 60 * 1000);

    final filterData = originData.sortedByDescending((element) {
      return element.onboardDate ?? 0;
    }).filter((element) {
      if (element.onboardDate != null &&
          element.onboardDate! < thirtyDaysAgo) {
        return false;
      }
      if (element.onboardDate != null &&
          element.onboardDate! > serverTime) {
        return false;
      }
      return true;
    },
    );

    futureApiLog(
        '[FutureQuotaList] filterNewestData - filterData ${filterData.length}');

    return filterData.toList();
  }

  /// 过滤即将上线数据
  List<MSXFuturesQuotaListBean?> _filterUpcomingData(
    List<MSXFuturesQuotaListBean?> originData,
    int currentTime,
  ) {
    // 暂时没有Upcoming逻辑
    return [];
  }

  /// 处理最新上线数据的特殊逻辑
  Future<MSXProcessNewestDataResult> processNewestData(
    List<MSXFuturesQuotaListBean> originData,
  ) async {
    // 测试可注入服务器时间。生产环境仍请求现货时间接口，失败时用本机时间。
    var serverTime = newestServerTime != null
        ? await newestServerTime!.call()
        : await MSXSpotRepository().time();
    serverTime = serverTime ?? DateTime.now().millisecondsSinceEpoch;

    final symbolList = _filterNewestData(originData, serverTime);
    final upcomingList = _filterUpcomingData(originData, serverTime);

    futureApiLog(
        '[FutureQuotaList] filterUpcomingData - upcomingList ${upcomingList.length}');

    return MSXProcessNewestDataResult(
      symbolList: symbolList,
      upcomingList: upcomingList,
    );
  }
}

/// processNewestData的返回结果
class MSXProcessNewestDataResult {
  final List<MSXFuturesQuotaListBean> symbolList;
  final List<MSXFuturesQuotaListBean?> upcomingList;

  MSXProcessNewestDataResult({
    required this.symbolList,
    required this.upcomingList,
  });
}
