import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MSXWalletRepository repository;
  late List<RequestOptions> requests;
  late Map<String, Object?> response;

  setUp(() {
    final previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'test-session');
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previousUser);

    const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(connectivity, (_) async => ['wifi']);
    addTearDown(() => messenger.setMockMethodCallHandler(connectivity, null));

    requests = [];
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options);
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: response,
        ));
      }));
    addTearDown(dio.close);
    repository = MSXWalletRepository(
      balanceRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
    );
  });

  test('钱包沿统一路径读取 open，不传品种或账户类型', () async {
    for (final open in [true, false]) {
      response = {
        'code': 200,
        'data': {'accountId': 'fixture-account', 'open': open, 'rwaOpen': !open},
      };
      expect((await repository.getRwaContractAccountInfo())?.open, open);
    }

    response = {'code': 200, 'data': <String, Object?>{}};
    expect((await repository.getRwaContractAccountInfo())?.open, isFalse);
    for (final request in requests) {
      expect(request.method, 'GET');
      expect(request.uri.path, '/ex/future-u/user/account/info');
      expect(request.queryParameters, isEmpty);
    }
  });

  test('未知开户状态向调用方报告查询失败', () async {
    for (final body in <Map<String, Object?>>[
      {'code': 200, 'data': null},
      {'code': 200, 'data': {'open': 'yes'}},
      {'code': 200, 'data': 'invalid'},
      {'code': 200, 'data': {'rwaOpen': true}},
      {'data': {'open': true}},
    ]) {
      response = body;
      await expectLater(
          repository.getRwaContractAccountInfo(), throwsFormatException);
    }
  });

  test('统一开户请求不传账户类型，只有布尔 true 确认成功', () async {
    response = {'code': 200, 'data': true};
    expect(await repository.openRwaContractAccount(), isTrue);
    for (final value in <Object?>[false, 'true', 1, null, {}]) {
      response = {'code': 200, 'data': value};
      await expectLater(repository.openRwaContractAccount(), throwsFormatException);
    }
    for (final request in requests) {
      expect(request.method, 'POST');
      expect(request.uri.path, '/ex/future-u/user/account/open');
      expect(request.queryParameters, isEmpty);
    }
  });

  test('未登录时不读取私有开户状态，也不提交开户', () async {
    MSXUserInfoCase().setUserInfoCase = null;
    await expectLater(repository.getRwaContractAccountInfo(), throwsStateError);
    await expectLater(repository.openRwaContractAccount(), throwsStateError);
    expect(requests, isEmpty);
  });
}
