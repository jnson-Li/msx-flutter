import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_small_assets_repository.dart';

/// 兑换记录分页请求，参数与仓库静态方法一致，便于测试注入。
typedef MSXSmallAssetsRecordsFetcher
    = Future<List<MSXSmallAssetToJuExchangeRecord>?> Function({
  required int pageIndex,
  required int pageSize,
});

class MSXWalletSmallAssetsToJuHistoryController extends GetxController {
  /// [fetchRecords] 仅用于测试注入，默认走真实仓库。
  MSXWalletSmallAssetsToJuHistoryController({
    MSXSmallAssetsRecordsFetcher? fetchRecords,
  }) : _fetchRecords =
            fetchRecords ?? MSXWalletSmallAssetsJuRepository.smallAssetsExchangeRecords;

  final MSXSmallAssetsRecordsFetcher _fetchRecords;

  /// 请求序号：刷新与加载更多可能并发，只有最新发起的请求才允许写入列表和页码，
  /// 旧请求晚返回时直接丢弃，避免覆盖新结果或造成重复追加。
  int _requestId = 0;

  List<MSXSmallAssetToJuExchangeRecord> smallAssetExchangeList = [];
  int pageIndex = 1;
  int pageSize = 10;

  Future getSmallAssetExchangeList({
    bool isRefresh = false,
    bool showLoading = false,
  }) async {
    final requestId = ++_requestId;
    // 页码只在请求成功并取得数据后推进：刷新固定从第 1 页开始，
    // 失败、空响应都不改变 pageIndex，避免下一次加载更多跳页或重复请求。
    final requestPage = isRefresh ? 1 : pageIndex;
    if (showLoading) MSXLoading.show();
    try {
      final value =
          await _fetchRecords(pageIndex: requestPage, pageSize: pageSize);
      if (requestId != _requestId) return;
      if (isRefresh) {
        smallAssetExchangeList.clear();
        pageIndex = 1;
      }
      // 空响应或空页表示没有更多数据，不推进页码。
      if (value == null || value.isEmpty) {
        if (isRefresh) update();
        return;
      }
      smallAssetExchangeList.addAll(value);
      pageIndex = requestPage + 1;
      update();
    } catch (err) {
      // 过期请求的失败不再提示，避免旧请求错误打断用户当前操作。
      if (requestId == _requestId) {
        XCMToast.error(err.toString());
      }
    } finally {
      if (showLoading) MSXLoading.dismiss();
    }
  }

  @override
  void onClose() {
    // 页面销毁后让在途请求失效，避免回调再更新已释放的控制器。
    _requestId++;
    super.onClose();
  }
}
