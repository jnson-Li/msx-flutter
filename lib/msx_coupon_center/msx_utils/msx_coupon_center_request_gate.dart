/// 【RN 卡券中心】列表请求并发控制，防止重复 load-more 使持锁请求失效。
/// 与原生「我的卡券」页（本目录 MSXCouponCenterMainPage 系列）为两套独立实现，请勿混淆。
///
/// Coordinates list requests so duplicate load-more callbacks cannot invalidate
/// the request that currently owns the loading lock.
class MSXCouponCenterRequestGate {
  int _requestSerial = 0;
  bool _isLoadingMore = false;

  int? beginRequest({required bool isRefresh}) {
    if (!isRefresh && _isLoadingMore) return null;

    final requestSerial = ++_requestSerial;
    if (!isRefresh) _isLoadingMore = true;
    return requestSerial;
  }

  bool isCurrent(int requestSerial) => requestSerial == _requestSerial;

  void completeRequest(int requestSerial) {
    if (isCurrent(requestSerial)) _isLoadingMore = false;
  }
}
