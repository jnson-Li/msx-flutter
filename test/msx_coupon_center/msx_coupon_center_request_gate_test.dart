import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_center_request_gate.dart';

void main() {
  test('重复触底不会废弃正在加载的那一页', () {
    final gate = MSXCouponCenterRequestGate();
    final firstPage = gate.beginRequest(isRefresh: false)!;

    expect(gate.beginRequest(isRefresh: false), isNull);
    expect(gate.isCurrent(firstPage), isTrue);

    gate.completeRequest(firstPage);
    expect(gate.beginRequest(isRefresh: false), isNotNull);
  });

  test('刷新废弃旧分页，旧回调不能提前释放分页锁', () {
    final gate = MSXCouponCenterRequestGate();
    final pendingPage = gate.beginRequest(isRefresh: false)!;
    final refresh = gate.beginRequest(isRefresh: true)!;

    expect(gate.isCurrent(pendingPage), isFalse);
    expect(gate.isCurrent(refresh), isTrue);

    gate.completeRequest(pendingPage);
    expect(gate.beginRequest(isRefresh: false), isNull);

    gate.completeRequest(refresh);
    final nextPage = gate.beginRequest(isRefresh: false)!;
    expect(gate.isCurrent(nextPage), isTrue);
    expect(gate.isCurrent(refresh), isFalse);
  });

  test('连续刷新时只接收最新结果', () {
    final gate = MSXCouponCenterRequestGate();
    final firstRefresh = gate.beginRequest(isRefresh: true)!;
    final latestRefresh = gate.beginRequest(isRefresh: true)!;

    gate.completeRequest(firstRefresh);
    expect(gate.isCurrent(firstRefresh), isFalse);
    expect(gate.isCurrent(latestRefresh), isTrue);
  });
}
