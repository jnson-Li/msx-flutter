import 'dart:ffi';

import 'package:dio/dio.dart';
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

class _EmptyMmkv extends MMKVPluginPlatform {
  final _handle = calloc<Uint8>().cast<Void>();

  @override
  Future<String> initialize(
    String rootDir, {
    String? groupDir,
    int logLevel = 1,
  }) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => _handle;

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() => (_, __) => 0;

  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() => (_, __, length) {
            length.value = 0;
            return nullptr;
          };

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeBoolFunc() =>
      (_, __, defaultValue) => defaultValue;

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) encodeBoolFunc() =>
      (_, __, ___) => 1;

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) removeValueForKeyFunc() =>
      (_, __) => 1;
}

class CapturedAntiPhishingRequest {
  CapturedAntiPhishingRequest(this.method, this.path, this.query, this.data);

  final String method;
  final String path;
  final Map<String, dynamic> query;
  final dynamic data;
}

class FakeAntiPhishingHttp {
  FakeAntiPhishingHttp({
    this.antiFishingCode,
    this.failSave = false,
  }) {
    final dio = MSXRequest().dioForTesting;
    _interceptor = InterceptorsWrapper(
      onRequest: (options, handler) {
        requests.add(
          CapturedAntiPhishingRequest(
            options.method,
            options.uri.path,
            Map<String, dynamic>.from(options.queryParameters),
            options.data,
          ),
        );
        final response = _buildResponse(options);
        if (response != null) {
          handler.resolve(response);
          return;
        }
        if (failSave &&
            (options.uri.path == '/ex/user/user/fa/item/setAntiFishingCode' ||
                options.uri.path ==
                    '/ex/user/user/fa/item/updateAntiFishingCode')) {
          handler.reject(DioException(
            requestOptions: options,
            type: DioExceptionType.badResponse,
            response: Response<Object>(
              requestOptions: options,
              statusCode: 500,
              data: {'code': 500, 'msg': 'save failed'},
            ),
          ));
          return;
        }
        handler.reject(DioException(
          requestOptions: options,
          error: StateError('Unexpected path: ${options.uri.path}'),
        ));
      },
    );
    dio.interceptors.insert(0, _interceptor);
  }

  String? antiFishingCode;
  bool failSave;
  final requests = <CapturedAntiPhishingRequest>[];
  late final InterceptorsWrapper _interceptor;

  Response<Object>? _buildResponse(RequestOptions options) {
    final path = options.uri.path;
    if (path == '/ex/user/user/getUserInfo') {
      return _ok(options, {
        'userId': 101,
        'emailAuth': 1,
        'googleAuth': 1,
        'loginPwd': '1',
        'authLevel': 2,
        'userAccountLevel': 1,
        'antiFishingCode': antiFishingCode,
      });
    }
    if (path == '/ex/user/user/fa') {
      return _ok(options, [
        {'type': 'GA', 'bind': 1},
        {'type': 'EMAIL', 'bind': 1},
      ]);
    }
    if (path == '/ex/spot/wallet/withdraw/fast-withdraw-status') {
      return _ok(options, 0);
    }
    if (path == '/ex/uaa/authorize/check/set-pwd') {
      return _ok(options, 1);
    }
    if (path == '/ex/user/user/fa/getFaCheckItem') {
      return _ok(options, {
        'faCheckId': 'check-999',
        'faType': 2,
        'faItems': [
          {
            'validateItemType': 0,
            'msgType': 'USER_2011',
            'priority': 1,
          },
        ],
      });
    }
    if (path == '/ex/user/msg/doSendCode') {
      return _ok(options, {});
    }
    if (path == '/ex/user/user/fa/checkSendCode') {
      return _ok(options, true);
    }
    if (path == '/ex/user/user/fa/getFaResultV2') {
      return _ok(options, {'faResultId': 'fa-2fa-result'});
    }
    if (!failSave &&
        (path == '/ex/user/user/fa/item/setAntiFishingCode' ||
            path == '/ex/user/user/fa/item/updateAntiFishingCode')) {
      return _ok(options, {});
    }
    return null;
  }

  Response<Object> _ok(RequestOptions options, Object data) {
    return Response<Object>(
      requestOptions: options,
      statusCode: 200,
      data: {'code': 200, 'data': data},
    );
  }

  void dispose() {
    MSXRequest().dioForTesting.interceptors.remove(_interceptor);
  }
}

void initAntiPhishingTestEnv() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Lokalise.initMock();
    MMKVPluginPlatform.instance ??= _EmptyMmkv();
    await MSXMMKVUtil.initialize(rootDir: 'anti-phishing-test');
  });

  setUp(() async {
    await Lokalise.initMock();
    const connectivity =
        MethodChannel('dev.fluttercommunity.plus/connectivity_status');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(connectivity, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(connectivity, null));
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });
}

Widget wrapAntiPhishingApp(
  Widget child, {
  bool dark = false,
  Locale locale = const Locale('zh', 'CN'),
  List<NavigatorObserver> observers = const [],
}) {
  return MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      navigatorObservers: observers,
      builder: EasyLoading.init(),
      home: child,
    ),
  );
}

Widget wrapAntiPhishingRouter(
  GoRouter router, {
  bool dark = false,
  Locale locale = const Locale('zh', 'CN'),
}) {
  return MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp.router(
      locale: locale,
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      routerConfig: router,
      builder: EasyLoading.init(),
    ),
  );
}
