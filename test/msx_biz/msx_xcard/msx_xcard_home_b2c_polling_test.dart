import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';

void main() {
  setUp(() {
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('MSXXcardController 主页 B2C 实名与 bind-start 状态轮询测试', () {
    test('fetchCardList 与切卡联动查询 b2c-auth-status 与 bind-start 并支持更换绑定邮箱',
        () async {
      final calls = <Map<String, dynamic>>[];
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          calls.add({'path': path, 'data': data});
          if (path == '/api/xcard/card/v2/list') {
            return {
              'list': [
                {
                  'id': 101,
                  'card_no': 'c_101',
                  'cardNumber': '409636******0101',
                  'status': 'active',
                },
                {
                  'id': 102,
                  'card_no': 'c_102',
                  'cardNumber': '409636******0102',
                  'status': 'active',
                },
              ],
            };
          }
          if (path == '/api/xcard/card/v2/b2c-auth-status') {
            if (data?['id'] == 101) {
              return {
                'status': 'rejected',
                'needAuth': false,
                'reason': '证件照片反光',
              };
            }
            return {'status': 'approved', 'needAuth': false, 'reason': ''};
          }
          if (path == '/api/xcard/card/v2/bind-start') {
            if (data?['cardNo'] == 'c_101') {
              return {'statusInformation': 4, 'reason': '邮箱不可用'};
            }
            return {'statusInformation': 1, 'reason': ''};
          }
          if (path == '/api/xcard/card/v2/change-email') {
            return {'code': 0, 'msg': 'success'};
          }
          return null;
        },
      );

      final ctrl = MSXXcardController(
        repository: repo,
        isLoggedIn: () => true,
      );
      await ctrl.fetchCardList();
      await Future<void>.delayed(Duration.zero);

      expect(ctrl.activeCardB2cStatus.value, 'rejected');
      expect(ctrl.activeCardB2cReason.value, '证件照片反光');
      expect(ctrl.activeCardBindStatus.value, 4);

      final emailRes = await ctrl.changeBindEmail('fresh@msx.com');
      expect(emailRes.isSuccess, isTrue);
      expect(
        calls.any(
          (e) =>
              e['path'] == '/api/xcard/card/v2/change-email' &&
              e['data']?['newEmail'] == 'fresh@msx.com',
        ),
        isTrue,
      );

      ctrl.setActiveCardIndex(1);
      await Future<void>.delayed(Duration.zero);

      expect(ctrl.activeCardB2cStatus.value, 'approved');
      expect(ctrl.activeCardBindStatus.value, 1);

      final b2cCalls = calls
          .where((e) => e['path'] == '/api/xcard/card/v2/b2c-auth-status')
          .map((e) => e['data'])
          .toList();
      expect(b2cCalls, [
        {'id': 101},
        {'id': 101},
        {'id': 102},
      ]);

      ctrl.onClose();
    });

    test(
        'b2c-auth-status 入参严格互斥：有 id 仅传 id，无 id 且 16 位纯数字卡号才传 cardNumber，脱敏掩码无 id 不发请求',
        () async {
      final b2cPayloads = <Map<String, dynamic>?>[];
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/b2c-auth-status') {
            b2cPayloads.add(data);
            return {'status': 'passed', 'needAuth': false, 'reason': ''};
          }
          if (path == '/api/xcard/card/v2/bind-start') {
            return {'statusInformation': 1};
          }
          return null;
        },
      );

      final ctrl = MSXXcardController(
        repository: repo,
        isLoggedIn: () => true,
      );
      ctrl.cardList.assignAll([
        {
          'id': 501,
          'card_no': '409636******7549',
          'cardNumber': '409636******7549',
          'status': 'normal',
        },
        {
          'id': null,
          'card_no': 'c_plain_502',
          'cardNumber': '8172 1212 2562 9502',
          'status': 'normal',
        },
        {
          'id': '',
          'card_no': '409636******0000',
          'cardNumber': '409636******0000',
          'status': 'wait_process',
        },
      ]);

      // 1. 有 id + 脱敏掩码卡号：仅传 {'id': 501}，绝不附带掩码 cardNumber
      await ctrl.checkActiveCardBindAndB2cStatus();
      expect(b2cPayloads.length, 1);
      expect(b2cPayloads[0], {'id': 501});
      expect(b2cPayloads[0]!.containsKey('cardNumber'), isFalse);

      // 2. 无 id + 16 位明文数字卡号（允许含空格）：仅传 {'cardNumber': '8172121225629502'}
      ctrl.setActiveCardIndex(1);
      await Future<void>.delayed(Duration.zero);
      expect(b2cPayloads.length, 2);
      expect(b2cPayloads[1], {'cardNumber': '8172121225629502'});
      expect(b2cPayloads[1]!.containsKey('id'), isFalse);

      // 3. 无 id + 脱敏掩码卡号：跳过请求，不触发后端 12215 卡类型异常
      ctrl.setActiveCardIndex(2);
      await Future<void>.delayed(Duration.zero);
      expect(b2cPayloads.length, 2);

      ctrl.onClose();
    });

    test('单飞 5 秒轮询仅触发幂等只读查询（不调用 /v2/created）、慢网不重叠并在终态自动停止', () {
      fakeAsync((async) {
        final paths = <String>[];
        int bindQueryCount = 0;
        Completer<Map<String, dynamic>>? slowSecondPoll;

        final repo = MSXXCardRepository(
          postHandler: (
              {required String path, Map<String, dynamic>? data}) async {
            paths.add(path);
            if (path == '/api/xcard/card/v2/b2c-auth-status') {
              return {'status': 'approved', 'reason': ''};
            }
            if (path == '/api/xcard/card/v2/bind-start') {
              bindQueryCount++;
              if (bindQueryCount == 1) {
                return {'statusInformation': 2};
              }
              if (bindQueryCount == 2) {
                slowSecondPoll = Completer<Map<String, dynamic>>();
                return slowSecondPoll!.future;
              }
              return {'statusInformation': 1};
            }
            return null;
          },
        );

        final ctrl = MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        );
        ctrl.cardList.assignAll([
          {
            'id': 201,
            'card_no': 'c_201',
            'cardNumber': '8172121225629300',
            'status': 'normal',
          },
        ]);

        // 首轮查询返回 statusInformation=2（处理中）
        ctrl.checkActiveCardBindAndB2cStatus();
        async.flushMicrotasks();
        expect(bindQueryCount, 1);
        expect(ctrl.activeCardBindStatus.value, 2);

        // 推进 5 秒触发第 2 轮查询；模拟慢网耗时 12 秒，期间绝不并发重叠第 3 轮请求
        async.elapse(const Duration(seconds: 5));
        expect(bindQueryCount, 2);
        async.elapse(const Duration(seconds: 12));
        expect(bindQueryCount, 2);

        // 第 2 轮完成仍返回 2 后，再过 5 秒触发第 3 轮并返回终态 1，此后停止轮询
        slowSecondPoll!.complete({'statusInformation': 2});
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 5));
        expect(bindQueryCount, 3);
        expect(ctrl.activeCardBindStatus.value, 1);

        // 终态后继续推进 20 秒不再发起任何查询，且全程从未调用发起绑卡写接口 /v2/created
        async.elapse(const Duration(seconds: 20));
        expect(bindQueryCount, 3);
        expect(paths.contains('/api/xcard/card/v2/created'), isFalse);

        ctrl.onClose();
      });
    });

    test('掩码占位 card_no 跳过 bind-start 请求，且切卡/登出拦截过期在途响应不脏写不重启 Timer', () {
      fakeAsync((async) {
        final bindCalls = <Map<String, dynamic>?>[];
        final slowCard0B2c = Completer<Map<String, dynamic>>();

        final repo = MSXXCardRepository(
          postHandler: (
              {required String path, Map<String, dynamic>? data}) async {
            if (path == '/api/xcard/card/v2/bind-start') {
              bindCalls.add(data);
              return {'statusInformation': 1};
            }
            if (path == '/api/xcard/card/v2/b2c-auth-status') {
              if (data?['id'] == 301) {
                return slowCard0B2c.future;
              }
              return {'status': 'approved', 'reason': ''};
            }
            return null;
          },
        );

        final ctrl = MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        );
        ctrl.cardList.assignAll([
          {
            'id': 301,
            'card_no': '493724 **** 0056',
            'cardNumber': '493724 **** 0056',
            'status': 'wait_process',
          },
          {
            'id': 302,
            'card_no': 'c_real_302',
            'cardNumber': '8172121225629302',
            'status': 'normal',
          },
        ]);

        // 第 0 张掩码占位卡不请求 bind-start；在其 b2c-auth-status 尚未返回时切到第 1 张真实卡
        ctrl.checkActiveCardBindAndB2cStatus();
        async.flushMicrotasks();
        expect(bindCalls, isEmpty);

        ctrl.setActiveCardIndex(1);
        async.flushMicrotasks();
        expect(bindCalls.length, 1);
        expect(bindCalls.single?['cardNo'], 'c_real_302');
        expect(ctrl.activeCardB2cStatus.value, 'approved');
        expect(ctrl.activeCardBindStatus.value, 1);

        // 第 0 张卡迟到返回 reviewing，不得覆盖第 1 张卡的 approved 状态，也不得启动轮询定时器
        slowCard0B2c.complete({'status': 'reviewing', 'reason': ''});
        async.flushMicrotasks();
        expect(ctrl.activeCardB2cStatus.value, 'approved');
        async.elapse(const Duration(seconds: 15));
        expect(bindCalls.length, 1);

        ctrl.onClose();
      });
    });

    test('轮询期间单次网络抖动报错保留已知 reviewing 状态并继续下一轮重试直至恢复', () {
      fakeAsync((async) {
        int b2cAttempt = 0;
        final repo = MSXXCardRepository(
          postHandler: (
              {required String path, Map<String, dynamic>? data}) async {
            if (path == '/api/xcard/card/v2/b2c-auth-status') {
              b2cAttempt++;
              if (b2cAttempt == 1) {
                return {'status': 'reviewing', 'reason': ''};
              }
              if (b2cAttempt == 2) {
                throw StateError('transient network jitter');
              }
              return {'status': 'approved', 'reason': ''};
            }
            if (path == '/api/xcard/card/v2/bind-start') {
              return {'statusInformation': 1};
            }
            return null;
          },
        );

        final ctrl = MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        );
        ctrl.cardList.assignAll([
          {
            'id': 401,
            'card_no': 'c_401',
            'cardNumber': '8172121225629401',
            'status': 'normal',
          },
        ]);

        ctrl.checkActiveCardBindAndB2cStatus();
        async.flushMicrotasks();
        expect(ctrl.activeCardB2cStatus.value, 'reviewing');

        // 第 2 次轮询抛异常时保留 reviewing 状态且不中断 5 秒轮询
        async.elapse(const Duration(seconds: 5));
        expect(b2cAttempt, 2);
        expect(ctrl.activeCardB2cStatus.value, 'reviewing');

        // 第 3 次轮询恢复返回 approved 后更新状态并停止定时器
        async.elapse(const Duration(seconds: 5));
        expect(b2cAttempt, 3);
        expect(ctrl.activeCardB2cStatus.value, 'approved');

        async.elapse(const Duration(seconds: 15));
        expect(b2cAttempt, 3);

        ctrl.onClose();
      });
    });
  });
}
