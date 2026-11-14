import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_modal.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 开通状态查询的替身：按预设结果返回，并记录请求次数和传入的错误处理器。
class _FakeFuturesRepository extends MSXFuturesPublicRepository {
  int calls = 0;
  ApiErrorHandler? lastHandler;
  Object? error;
  MSXContractAccountInfo? info;

  @override
  Future<MSXContractAccountInfo?> getContractState({
    required String futuresTypeApi,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    calls++;
    lastHandler = apiErrorHandler;
    if (error != null) {
      throw error!;
    }
    return info;
  }
}

/// 已开通后会继续拉币种配置，替身直接返回空列表，不读缓存也不发请求。
class _FakeWalletRepository extends MSXWalletRepository {
  @override
  Future<List<MSXCurrencyConfig?>?> getSpotCoinList(List<int>? ids) async =>
      const [];
}

MSXJCBizError _notOpenError() {
  return MSXJCBizError(
    requestOptions: RequestOptions(path: '/ex/future-u/user/account/info'),
    mc: 'contract_not_open',
    code: 'contract_not_open',
    type: MSXJCErrorType.jc3,
    message: 'contract_not_open',
    ma: const [],
  );
}

/// 抓包的币币合约 account/info：币币合约未开通，RWA 合约已开通。
Map<String, dynamic> _realAccountJson() => {
      'accountId': 337679026381,
      'type': 0,
      'rwaAccountId': '2121409034482782209',
      'rwaOpen': true,
      'rwaOpenState': 'OPENED',
      'userId': 337679026381,
      'userGroupId': 1,
      'allowTransfer': true,
      'allowTrade': true,
      'allowOpenPosition': true,
      'openTime': null,
      'state': 0,
      'open': false,
    };

MSXWalletContractCoinModel _row(String name) {
  return MSXWalletContractCoinModel()
    ..futuresName = name
    ..balanceAmount = '0';
}

void main() {
  late MSXUserInfoModel? previousUser;
  late _FakeFuturesRepository futures;
  late MSXWalletContractController controller;
  var alertCount = 0;

  setUp(() {
    Get.testMode = true;
    previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    futures = _FakeFuturesRepository();
  });

  tearDown(() {
    controller.onClose();
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  /// 控制器构造时会读取全局 kGlobalRef，先挂载 ProviderScope 注入。
  Future<void> setUpController(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Consumer(builder: (ctx, ref, child) {
          kGlobalRef = ref;
          return const SizedBox();
        }),
      ),
    ));
    alertCount = 0;
    controller = MSXWalletContractController()
      ..futuresRepository = futures
      ..repository = _FakeWalletRepository()
      // 未开通会弹开通弹窗并依赖页面 context，单测用计数回调代替。
      ..onShowOpenAlert = () => alertCount++;
    controller.oldList.assignAll([_row('USDT')]);
  }

  group('普通合约开通状态与轮询', () {
    testWidgets('未开通（接口返回 contract_not_open）时不轮询，也不当成失败', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        futures.error = _notOpenError();
        // 页面已处于可见状态并登记了轮询意图。
        controller.startPolling();
        expect(controller.isPolling, isFalse, reason: '开通状态未确认前不轮询');

        await controller.debugLoadContractState();

        expect(futures.calls, 1);
        expect(controller.isContractOpen, isFalse);
        expect(controller.isPolling, isFalse);
        expect(controller.isWaitingLoad.value, isFalse);
        // 页面用空态和开通弹窗承接未开通，弹窗仍然弹出。
        expect(alertCount, 1);
      });
    });

    testWidgets('查询时传入错误处理器，吞掉 contract_not_open 避免全局 toast', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        futures.error = _notOpenError();
        await controller.debugLoadContractState();

        final handler = futures.lastHandler;
        expect(handler, isNotNull);
        expect(handler!(_notOpenError()), isTrue);
        // 其他业务错误不被吞掉，仍走全局提示。
        final other = MSXJCBizError(
          requestOptions: RequestOptions(path: '/x'),
          mc: 'other',
          code: 'other',
          type: MSXJCErrorType.jc3,
          message: 'other',
          ma: const [],
        );
        expect(handler(other), isFalse);
      });
    });

    testWidgets('已开通后自动启动轮询，无需页面重新调用', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        futures.info = MSXContractAccountInfo()..open = true;
        controller.startPolling();
        expect(controller.isPolling, isFalse);

        await controller.debugLoadContractState();

        expect(controller.isContractOpen, isTrue);
        expect(controller.isPolling, isTrue);
      });
    });

    testWidgets('页面未登记轮询意图时，已开通也不启动', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        futures.info = MSXContractAccountInfo()..open = true;
        await controller.debugLoadContractState();
        expect(controller.isContractOpen, isTrue);
        expect(controller.isPolling, isFalse);
      });
    });

    testWidgets('币币合约 open=false 且 rwaOpen=true：只认 open，按未开通处理',
        (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        // 与抓包一致：账户对象有值，RWA 合约已开通，币币合约未开通。
        futures.info = MSXContractAccountInfo.fromJson(_realAccountJson());
        controller.startPolling();

        await controller.debugLoadContractState();

        expect(controller.isContractOpen, isFalse);
        expect(controller.isPolling, isFalse);
        expect(alertCount, 1);
      });
    });

    testWidgets('open 缺失按未知：不放行、不弹开通弹窗、不启动轮询', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        futures.info =
            MSXContractAccountInfo.fromJson({'accountId': 1, 'rwaOpen': true});
        controller.startPolling();

        await controller.debugLoadContractState();

        expect(controller.isContractOpen, isFalse);
        expect(controller.isPolling, isFalse);
        expect(alertCount, 0, reason: '未知不能当成未开通去弹开通弹窗');
        expect(controller.isWaitingLoad.value, isFalse);
      });
    });

    testWidgets('接口返回 open=false 按未开通处理并停止已运行的轮询', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        futures.info = MSXContractAccountInfo()..open = true;
        controller.startPolling();
        await controller.debugLoadContractState();
        expect(controller.isPolling, isTrue);

        futures.info = MSXContractAccountInfo()..open = false;
        await controller.debugLoadContractState();
        expect(controller.isContractOpen, isFalse);
        expect(controller.isPolling, isFalse);
      });
    });

    testWidgets('查询失败（网络错误）不当成未开通：不轮询、不清空旧数据', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        futures.info = MSXContractAccountInfo()..open = true;
        controller.startPolling();
        await controller.debugLoadContractState();
        expect(controller.isContractOpen, isTrue);

        // 已开通分支会重建列表，这里重新放入一份旧数据来验证失败时不被清空。
        controller.oldList.assignAll([_row('USDT')]);
        futures.error = StateError('network');
        await controller.debugLoadContractState();

        // 失败时保持上一次的开通结论，列表不被清空。
        expect(controller.isContractOpen, isTrue);
        expect(controller.oldList, isNotEmpty);
        expect(controller.isWaitingLoad.value, isFalse);
        expect(alertCount, 0, reason: '网络失败不能弹开通弹窗');
      });
    });

    testWidgets('停止轮询后再确认已开通，不会重新启动', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester);
        futures.info = MSXContractAccountInfo()..open = true;
        controller.startPolling();
        await controller.debugLoadContractState();
        expect(controller.isPolling, isTrue);

        controller.stopPolling();
        await controller.debugLoadContractState();
        expect(controller.isPolling, isFalse);
      });
    });
  });
}
