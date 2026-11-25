import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_security_center/msx_state/msx_security_level_state.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 保留安全等级组件的真实挂载、刷新和释放，只隔离其两个 HTTP 请求。
/// 桌面单测的设备能力检测直接返回 false，不会调用移动端原生插件。
class PersonalCenterSecurityFixture {
  static const userPath = '/ex/user/user/getUserInfo';
  static const configsPath = '/ex/user/user/fa';
  final requestedPaths = <String>[];
  Future<void>? configsGate;
  final state = MSXSecurityLevelState(
    // 保留实际 HTTP 解析；用户资料写缓存及第三方同步由 manager 专项测试覆盖。
    fetchUser: MSXSecurityCenterRepository().getUserInfo,
  );

  PersonalCenterSecurityFixture() {
    const connectivity =
        MethodChannel('dev.fluttercommunity.plus/connectivity_status');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(connectivity, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(connectivity, null));
    final dio = MSXRequest().dioForTesting;
    final interceptor =
        InterceptorsWrapper(onRequest: (options, handler) async {
      final path = options.uri.path;
      requestedPaths.add(path);
      // 未预期的请求也不能访问外网；在清理时断言，避免被业务异常处理吞掉。
      if (options.method != 'GET' ||
          (path != userPath && path != configsPath)) {
        handler.reject(DioException(
          requestOptions: options,
          error: StateError('Unexpected personal center request'),
        ));
        return;
      }
      if (path == configsPath && configsGate != null) await configsGate;
      handler.resolve(Response<Object>(
        requestOptions: options,
        statusCode: 200,
        data: {
          'code': 200,
          'data': path == userPath
              ? {
                  'emailAuth': 1,
                  'loginPwd': '1',
                  'authLevel': 2,
                  'userAccountLevel': 2,
                }
              : [
                  {'type': 'GA', 'bind': 1},
                  {'type': 'EMAIL', 'bind': 1},
                  {'type': 'PASSKEY', 'bind': 0},
                ],
        },
      ));
    });
    dio.interceptors.insert(0, interceptor);
    addTearDown(() {
      state.dispose();
      dio.interceptors.remove(interceptor);
      expect(requestedPaths, everyElement(isIn([userPath, configsPath])));
    });
  }

  /// 请求与解析都应成功，不能靠吞掉请求异常让导航测试通过。
  void expectLoaded() {
    expect(requestedPaths, containsAll([userPath, configsPath]));
    expect(state.snapshot?.score, 4);
  }
}
