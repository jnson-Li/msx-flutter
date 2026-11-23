import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_session_expiry_handler.dart';

/// 可观察的依赖替身：记录调用顺序，并允许单个步骤失败。
class _Harness {
  bool sessionActive = true;
  bool authFlowActive = false;
  bool loginPageShown = false;

  final calls = <String>[];
  final silentResetRoutes = <bool>[];
  final cleanupErrors = <String>[];

  Object? clearLocalAuthError;
  Object? clearUserInfoError;
  Object? publishError;

  /// clearUserInfo 的完成器：模拟 Intercom 等慢操作，用来验证事件不等待异步清理。
  Completer<void>? clearUserInfoGate;

  int count(String name) => calls.where((c) => c == name).length;

  late final MSXSessionExpiryHandler handler = MSXSessionExpiryHandler(
    hasActiveSession: () => sessionActive,
    isAuthFlowActive: () => authFlowActive,
    endRequestSession: () {
      calls.add('endRequestSession');
      // 与生产一致：结束请求会话后，请求层不再持有 Token。
      sessionActive = false;
    },
    clearLocalAuth: () {
      calls.add('clearLocalAuth');
      if (clearLocalAuthError != null) throw clearLocalAuthError!;
    },
    clearUserInfo: () async {
      calls.add('clearUserInfo');
      if (clearUserInfoError != null) throw clearUserInfoError!;
      await clearUserInfoGate?.future;
    },
    resetCountryPopTime: () => calls.add('resetCountryPopTime'),
    publishLoggedOut: () {
      calls.add('publishLoggedOut');
      if (publishError != null) throw publishError!;
    },
    publishSilentLoggedOut: (resetRoute) {
      calls.add('publishSilentLoggedOut');
      silentResetRoutes.add(resetRoute);
      if (publishError != null) throw publishError!;
    },
    pushToLogin: () => calls.add('pushToLogin'),
    hasLoginPage: () => loginPageShown,
    markLoginPage: () {
      calls.add('markLoginPage');
      loginPageShown = true;
    },
    onCleanupError: (step, error) => cleanupErrors.add(step),
  );
}

void main() {
  group('已登录会话收到 401', () {
    test('广播登出事件，并先于事件完成本地清理，请求会话立即结束', () {
      final h = _Harness();

      h.handler.handle();

      expect(h.calls, [
        'endRequestSession',
        'resetCountryPopTime',
        'clearLocalAuth',
        'clearUserInfo',
        'publishLoggedOut',
      ]);
    });

    test('由登出事件统一负责跳转，处理器自身不直接推登录页', () {
      final h = _Harness();

      h.handler.handle();

      expect(h.count('pushToLogin'), 0);
      expect(h.count('markLoginPage'), 0);
    });

    test('clearUserInfo 异步清理未完成时仍立即广播事件，不被 Intercom 等慢操作阻塞', () {
      final h = _Harness()..clearUserInfoGate = Completer<void>();

      h.handler.handle();

      expect(h.count('publishLoggedOut'), 1);
      expect(h.clearUserInfoGate!.isCompleted, isFalse);
    });

    test('并发多个 401 只广播一次，也不重复清理或跳转', () {
      final h = _Harness();

      h.handler.handle();
      h.handler.handle();
      h.handler.handle();

      expect(h.count('publishLoggedOut'), 1);
      expect(h.count('clearLocalAuth'), 1);
      expect(h.count('clearUserInfo'), 1);
      expect(h.count('pushToLogin'), 0);
    });

    test('重新登录建立新会话后再次 401，会再次广播', () {
      final h = _Harness();
      h.handler.handle();

      h.sessionActive = true; // 新账号登录，请求层重新持有 Token
      h.handler.handle();

      expect(h.count('publishLoggedOut'), 2);
    });

    test('会话失效后用户仍未登录，同一失效的迟到 401 不再弹登录页', () {
      final h = _Harness();
      h.handler.handle();
      h.loginPageShown = false; // 用户关闭了登录页

      h.handler.handle();

      expect(h.count('pushToLogin'), 0);
      expect(h.count('publishLoggedOut'), 1);
    });
  });

  group('清理步骤失败时的健壮性', () {
    test('同步清理失败（例如存储未初始化）不阻止事件广播和后续步骤', () {
      final h = _Harness()..clearLocalAuthError = Exception('MMKV 未初始化');

      h.handler.handle();

      expect(h.count('clearUserInfo'), 1);
      expect(h.count('publishLoggedOut'), 1);
      expect(h.cleanupErrors, ['clearLocalAuth']);
    });

    test('异步清理失败被上报且不产生未处理异常', () async {
      final h = _Harness()..clearUserInfoError = StateError('intercom failed');
      final uncaught = <Object>[];

      await runZonedGuarded(() async {
        h.handler.handle();
        await Future<void>.delayed(Duration.zero);
      }, (error, _) => uncaught.add(error));

      expect(uncaught, isEmpty);
      expect(h.cleanupErrors, ['clearUserInfo']);
      expect(h.count('publishLoggedOut'), 1);
    });

    test('事件广播本身失败只上报，不向 401 调用方抛出', () {
      final h = _Harness()..publishError = StateError('bus closed');

      expect(h.handler.handle, returnsNormally);
      expect(h.cleanupErrors, ['publishLoggedOut']);
    });
  });

  group('认证流程内的 401（登录、2FA、找回密码）', () {
    test('持有临时 Token 时不广播事件，避免 go(/) 打断登录流程', () {
      final h = _Harness()
        ..sessionActive = true
        ..authFlowActive = true;

      h.handler.handle();

      expect(h.count('publishLoggedOut'), 0);
      expect(h.count('pushToLogin'), 0);
    });

    test('认证流程内仍保持原行为：清理本地登录信息并结束请求会话', () {
      final h = _Harness()
        ..sessionActive = true
        ..authFlowActive = true;

      h.handler.handle();

      expect(h.count('endRequestSession'), 1);
      expect(h.count('clearLocalAuth'), 1);
      expect(h.count('clearUserInfo'), 1);
    });
  });

  group('未登录（无有效会话）收到 401', () {
    test('没有登录页时保持原行为：清理并只跳转一次登录页', () {
      final h = _Harness()..sessionActive = false;

      h.handler.handle();

      expect(h.count('publishLoggedOut'), 0);
      expect(h.count('clearLocalAuth'), 1);
      expect(h.count('clearUserInfo'), 1);
      expect(h.count('pushToLogin'), 1);
      expect(h.count('markLoginPage'), 1);
    });

    test('已有登录页时不重复跳转', () {
      final h = _Harness()
        ..sessionActive = false
        ..loginPageShown = true;

      h.handler.handle();

      expect(h.count('pushToLogin'), 0);
    });

    test('连续多个未登录 401 只跳转一次登录页', () {
      final h = _Harness()..sessionActive = false;

      h.handler.handle();
      h.handler.handle();

      expect(h.count('pushToLogin'), 1);
    });

    test('先结束请求会话再清理，最后才跳转登录页', () {
      final h = _Harness()..sessionActive = false;

      h.handler.handle();

      expect(h.calls, [
        'endRequestSession',
        'resetCountryPopTime',
        'clearLocalAuth',
        'clearUserInfo',
        'pushToLogin',
        'markLoginPage',
      ]);
    });
  });

  group('与真实事件总线的集成', () {
    test('订阅者收到 isLogin=false 且请求跳转登录页', () async {
      final received = <MSXUserLoginStatusEvent>[];
      final sub = eventBus.on<MSXUserLoginStatusEvent>().listen(received.add);
      addTearDown(sub.cancel);
      final handler = MSXSessionExpiryHandler(
        hasActiveSession: () => true,
        isAuthFlowActive: () => false,
        endRequestSession: () {},
        clearLocalAuth: () {},
        clearUserInfo: () {},
        resetCountryPopTime: () {},
        publishLoggedOut: () => eventBus
            .fire(MSXUserLoginStatusEvent(isLogin: false, toLoginPage: true)),
        pushToLogin: () {},
        hasLoginPage: () => false,
        markLoginPage: () {},
      );

      handler.handle();
      await Future<void>.delayed(Duration.zero);

      expect(received, hasLength(1));
      expect(received.single.isLogin, isFalse);
      expect(received.single.toLoginPage, isTrue);
    });
  });

  group('登录入口探测确认的 401（handleConfirmedExpiryWithoutLoginPush）', () {
    test('处于认证流内确认失效时，完成清理并广播 resetRoute=false，不重弹登录页', () {
      final h = _Harness()
        ..sessionActive = true
        ..authFlowActive = true;

      h.handler.handleConfirmedExpiryWithoutLoginPush();

      expect(h.calls, [
        'endRequestSession',
        'resetCountryPopTime',
        'clearLocalAuth',
        'clearUserInfo',
        'publishSilentLoggedOut',
      ]);
      expect(h.silentResetRoutes, [false]);
      expect(h.count('pushToLogin'), 0);

      // 会话已标记失效且无活动 Token，迟到 401 不再弹登录页
      h.authFlowActive = false;
      h.handler.handle();
      expect(h.count('pushToLogin'), 0);
      expect(h.count('publishLoggedOut'), 0);
    });

    test('离开认证流后确认失效时，广播 resetRoute=true 回首页清理但仍不重弹登录页', () {
      final h = _Harness()
        ..sessionActive = true
        ..authFlowActive = false;

      h.handler.handleConfirmedExpiryWithoutLoginPush();

      expect(h.silentResetRoutes, [true]);
      expect(h.count('pushToLogin'), 0);
    });

    test('重新登录建立新会话后，后续真实 401 仍恢复正常广播跳转', () {
      final h = _Harness()
        ..sessionActive = true
        ..authFlowActive = true;

      h.handler.handleConfirmedExpiryWithoutLoginPush();

      h.sessionActive = true;
      h.authFlowActive = false;
      h.handler.handle();

      expect(h.count('publishLoggedOut'), 1);
    });

    test('清理步骤失败时上报且不阻塞后续步骤与事件广播', () {
      final h = _Harness()
        ..sessionActive = true
        ..authFlowActive = true
        ..clearLocalAuthError = StateError('mmkv unavailable');

      expect(
        h.handler.handleConfirmedExpiryWithoutLoginPush,
        returnsNormally,
      );
      expect(h.cleanupErrors, ['clearLocalAuth']);
      expect(h.count('clearUserInfo'), 1);
      expect(h.silentResetRoutes, [false]);
    });
  });
}
