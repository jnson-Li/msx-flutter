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
