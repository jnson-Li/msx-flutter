import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_coupon_center/msx_service/msx_rwa_coupon_account_status.dart';

void main() {
  late int? session;
  late DateTime now;
  late MSXRwaCouponAccountStatus status;

  setUp(() {
    session = 1;
    now = DateTime.utc(2026, 11, 25);
    status = MSXRwaCouponAccountStatus(
      currentSession: () => session,
      now: () => now,
    );
  });

  test('已开户结果在 15 秒内复用，到期后取最新状态', () async {
    expect(await status.load(() async => true), isTrue);
    now = now.add(const Duration(seconds: 14));
    expect(await status.load(() async => fail('有效期内不应重新查询')), isTrue);
    now = now.add(const Duration(seconds: 1));
    expect(await status.load(() async => false), isFalse);
  });

  test('未开户、未知状态和异常均可立即重试', () async {
    expect(await status.load(() async => false), isFalse);
    expect(await status.load(() async => null), isNull);
    await expectLater(
      status.load(() async => throw TimeoutException('开户状态查询超时')),
      throwsA(isA<TimeoutException>()),
    );
    expect(await status.load(() async => true), isTrue);
  });

  test('未登录和换账号时无法使用上一个会话的已开户结果', () async {
    expect(await status.load(() async => true), isTrue);
    session = null;
    expect(await status.load(() async => fail('未登录不应查询')), isNull);
    session = 2;
    expect(await status.load(() async => false), isFalse);
  });

  test('换账号后旧响应不会写入缓存或清除新会话的在途请求', () async {
    final oldResponse = Completer<bool?>();
    final newResponse = Completer<bool?>();
    final old = status.load(() => oldResponse.future);
    session = 2;
    final current = status.load(() => newResponse.future);

    oldResponse.complete(true);
    expect(await old, isNull);
    final shared = status.load(() async => fail('应复用新会话的在途请求'));
    newResponse.complete(false);
    expect(await current, isFalse);
    expect(await shared, isFalse);
  });
}
