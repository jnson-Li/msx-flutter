import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_amount_model.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rwa_contract_balance_refresh_event.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

class _Adapter implements HttpClientAdapter {
  final response = Completer<ResponseBody>();
  RequestOptions? request;
  final started = Completer<void>();

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    request = options;
    started.complete();
    return response.future;
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late MSXUserInfoModel? previousUser;
  late _Adapter adapter;
  late Dio dio;
  late MSXTransferRepository repository;
  late StreamSubscription<MSXRwaContractBalanceRefreshEvent> subscription;
  var events = 0;

  setUp(() {
    previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'test-session';
    adapter = _Adapter();
    dio = Dio()..httpClientAdapter = adapter;
    repository = MSXTransferRepository(
        request: MSXRequest.forTesting(dio, host: 'fixture.invalid'));
    events = 0;
    subscription = eventBus
        .on<MSXRwaContractBalanceRefreshEvent>()
        .listen((_) => events++);
  });

  tearDown(() async {
    await subscription.cancel();
    dio.close(force: true);
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  MSXTransferReq request() => MSXTransferReq(
      bizId: 'fixture',
      from: 'FUND',
      to: 'FUTURES_U',
      currency: 'usdt',
      symbol: null,
      amount: '1.00000001');

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  test('普通 U 本位划转完成后刷新当前账户', () async {
    final future = repository.doTransfer(request());
    await adapter.started.future;
    expect(adapter.request?.uri.path, '/ex/spot/fund/balance/transfer');
    expect(adapter.request?.data['to'], 'FUTURES_U');
    adapter.response
        .complete(ResponseBody.fromString('{"code":0,"data":1}', 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    }));
    await future;
    await flush();
    expect(events, 1);
  });

  test('请求期间切换登录账号不刷新新账号', () async {
    final future = repository.doTransfer(request());
    await adapter.started.future;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 2
      ..token = 'other-session';
    adapter.response
        .complete(ResponseBody.fromString('{"code":0,"data":1}', 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    }));
    await future;
    await flush();
    expect(events, 0);
  });
}
