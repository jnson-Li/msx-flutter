import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';

import 'msx_sentry_home_performance_test.dart' show RecordingSpan;

void main() {
  tearDown(() {
    MSXSentryHomePerformance.foreground = null;
    Get.reset();
  });

  testWidgets('真实 XCard 列表更新完成才结束数据计时，未登录与退出不请求私有列表', (tester) async {
    Get.testMode = true;
    var loggedIn = false;
    var calls = 0;
    Completer<dynamic>? response;
    final controller = MSXXcardController(
      isLoggedIn: () => loggedIn,
      repository: MSXXCardRepository(postHandler: (
          {required String path, Map<String, dynamic>? data}) async {
        calls++;
        return response!.future;
      }),
    );
    final roots = <RecordingSpan>[];
    final performance = MSXSentryHomePerformance(
      enabled: () => true,
      pagePath: '/main/wallet',
      userIdProvider: () => loggedIn ? 'test-user' : null,
      startTransaction: () {
        final span = RecordingSpan();
        roots.add(span);
        return span;
      },
    )..activate();

    var load = performance.begin()!;
    await controller.fetchCardList();
    expect(calls, 0);
    load.finish('cancelled');

    loggedIn = true;
    for (var refresh = 0; refresh < 2; refresh++) {
      response = Completer<dynamic>();
      load = performance.begin()!;
      load.firstFrame();
      final pending = controller.fetchCardList();
      await tester.pump(const Duration(seconds: 3));
      expect(roots.last.finishes, 0);
      response.complete({'list': <dynamic>[]});
      await pending;
      expect(controller.isCardListLoading.value, isFalse);
      expect(controller.hasLoadedCardList.value, isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(roots.last.tags['outcome'], 'settled');
      expect(roots.last.tags['uid'], 'test-user');
      expect(roots.last.data['data_task_count'], 1);
    }
    expect(calls, 2);
    loggedIn = false;
    load = performance.begin()!;
    await controller.fetchCardList();
    expect(calls, 2);
    expect(controller.cardList, isEmpty);
    expect(roots.last.tags['login_state'], 'anonymous');
    load.finish('cancelled');
    controller.onClose();
  });
}
