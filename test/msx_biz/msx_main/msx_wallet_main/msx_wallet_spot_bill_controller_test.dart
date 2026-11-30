import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_bill_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_mxc_wallet_bill_type.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_bill_list_total.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 账单请求的一次调用记录：参数和可由测试控制返回时机的 Completer。
class _BillCall {
  _BillCall(this.currency, this.types, this.fromId);

  final String currency;
  final String types;
  final String? fromId;
  final completer = Completer<MSXWalletBillListTotal?>();
}

/// 替身仓库：每次 getSpotBills 都挂起，由测试决定谁先返回。
class _FakeBillRepository extends MSXWalletRepository {
  final calls = <_BillCall>[];
  List<MSXCurrencyConfig> rwaCurrencies = const [];
  final marketCalls = <MSXSpotProduct>[];

  @override
  Future<MSXWalletBillListTotal?> getSpotBills(
      String currency, String types, String? fromId) {
    final call = _BillCall(currency, types, fromId);
    calls.add(call);
    return call.completer.future;
  }

  @override
  Future<List<MSXCurrencyConfig>> getRwaCurrencies() async => rwaCurrencies;

  @override
  Future<List<MSXSpotTicker24h>> getSpotCoinMarketConfig(String coin,
      {MSXSpotProduct product = MSXSpotProduct.spot}) async {
    marketCalls.add(product);
    return const [];
  }
}

MSXWalletBillListTotal _page(List<String> ids, {bool hasNext = true}) =>
    MSXWalletBillListTotal(
      hasNext: hasNext,
      items: ids.map((e) => MSXWalletBillListItem(id: e)).toList(),
    );

List<String?> _ids(MSXWalletSpotBillController c) =>
    c.billList.map((e) => e.id).toList();

void main() {
  test('其他冻结保留服务端单列的冻结金额和原始精度', () {
    final asset = MSXAsset.fromJson({
      'freeze': '0.000000001',
      'copyTrade': '0.123456789',
    });
    expect(asset.otherFrozenAmount.toString(), '0.12345679');
    expect(MSXAsset(freeze: '0.07').otherFrozenAmount.toString(), '0.07');
    expect(MSXAsset().otherFrozenAmount.toString(), '0');
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeBillRepository repository;
  late MSXWalletSpotBillController controller;
  var closed = false;

  /// 走真实释放路径：onClose 会销毁 tabController 与 refreshController，只能执行一次。
  void closeController() {
    if (closed) return;
    closed = true;
    controller.onClose();
  }

  setUp(() {
    closed = false;
    repository = _FakeBillRepository();
    controller = MSXWalletSpotBillController(repository: repository)
      ..currencyStr.value = 'usdt';
  });

  tearDown(() {
    closeController();
    Get.reset();
  });

  group('账单分页', () {
    test('首页请求不带 fromId，返回后替换列表并记录下一页游标', () async {
      final future = controller.getSpotBill();
      expect(repository.calls.single.fromId, '');
      repository.calls.single.completer.complete(_page(['3', '2', '1']));
      await future;

      expect(_ids(controller), ['3', '2', '1']);
      expect(controller.nextID.value, '1');
      expect(controller.firstLoad.value, isFalse);
    });

    test('有游标时追加到列表末尾，并按该游标请求', () async {
      final first = controller.getSpotBill();
      repository.calls[0].completer.complete(_page(['3', '2', '1']));
      await first;

      final second = controller.getSpotBill();
      expect(repository.calls[1].fromId, '1');
      repository.calls[1].completer.complete(_page(['0']));
      await second;

      expect(_ids(controller), ['3', '2', '1', '0']);
      expect(controller.nextID.value, '0');
    });

    test('请求按当前账单类型下发 types 参数', () async {
      controller.selectType.value = MSXWalletsBillType.deposit;
      final future = controller.getSpotBill();
      expect(repository.calls.single.types, MSXWalletsBillType.deposit.types);
      expect(repository.calls.single.currency, 'usdt');
      repository.calls.single.completer.complete(_page([]));
      await future;
    });
  });

  group('并发覆盖', () {
    test('切换 Tab 后旧请求晚返回，不覆盖新 Tab 的列表和游标', () async {
      // 旧 Tab：先发出，但最后返回。
      controller.selectType.value = MSXWalletsBillType.deposit;
      final oldFuture = controller.getSpotBill();
      // 用户切到新 Tab：游标清空后重新请求。
      controller.selectType.value = MSXWalletsBillType.withdraw;
      controller.nextID.value = '';
      final newFuture = controller.getSpotBill();

      repository.calls[1].completer.complete(_page(['w2', 'w1']));
      await newFuture;
      repository.calls[0].completer.complete(_page(['d2', 'd1']));
      await oldFuture;

      expect(_ids(controller), ['w2', 'w1']);
      expect(controller.nextID.value, 'w1');
    });

    test('旧请求先返回、新请求后返回时，以新请求结果为准', () async {
      final oldFuture = controller.getSpotBill();
      final newFuture = controller.getSpotBill();

      repository.calls[0].completer.complete(_page(['old']));
      await oldFuture;
      expect(_ids(controller), isEmpty, reason: '旧请求已被新请求取代，不应写入');

      repository.calls[1].completer.complete(_page(['new']));
      await newFuture;
      expect(_ids(controller), ['new']);
    });

    test('追加请求在途时游标被重置，仍按发起时的首页/追加语义处理', () async {
      final first = controller.getSpotBill();
      repository.calls[0].completer.complete(_page(['2', '1']));
      await first;

      // 上拉加载发出后，用户立即下拉刷新（游标清空）。
      final loadMore = controller.getSpotBill();
      controller.nextID.value = '';
      final refresh = controller.getSpotBill();

      repository.calls[2].completer.complete(_page(['9', '8']));
      await refresh;
      repository.calls[1].completer.complete(_page(['0']));
      await loadMore;

      expect(_ids(controller), ['9', '8'], reason: '刷新结果不能被旧的追加请求再追加一条');
    });

    test('页面关闭后返回的请求被丢弃，不再触碰已释放的刷新控制器', () async {
      final future = controller.getSpotBill();
      closeController();
      repository.calls.single.completer.complete(_page(['1']));
      await future;

      expect(_ids(controller), isEmpty);
      expect(controller.firstLoad.value, isTrue);
    });
  });

  group('加载失败复位', () {
    // loadComplete/loadFailed 在下一帧回调里才改底部状态，需要 testWidgets 驱动帧。
    testWidgets('上拉加载失败时底部状态复位为失败，不停留在加载中', (tester) async {
      controller.refreshController.footerMode?.value = LoadStatus.loading;
      expect(controller.refreshController.isLoading, isTrue);

      final future = controller.getSpotBill();
      repository.calls.single.completer.completeError(Exception('network'));
      await future;
      // 没有挂载任何 Widget，需先请求一帧，才会执行 loadComplete/loadFailed 注册的下一帧回调。
      TestWidgetsFlutterBinding.instance.scheduleFrame();
      await tester.pump();

      expect(controller.refreshController.footerStatus, LoadStatus.failed);
      expect(controller.firstLoad.value, isFalse);
    });

    test('下拉刷新失败时头部状态复位为失败', () async {
      controller.refreshController.headerMode?.value = RefreshStatus.refreshing;

      final future = controller.getSpotBill();
      repository.calls.single.completer.completeError(Exception('network'));
      await future;

      expect(controller.refreshController.headerStatus, RefreshStatus.failed);
    });

    test('失败不清空已有列表', () async {
      final first = controller.getSpotBill();
      repository.calls[0].completer.complete(_page(['2', '1']));
      await first;

      final failed = controller.getSpotBill();
      repository.calls[1].completer.completeError(Exception('network'));
      await failed;

      expect(_ids(controller), ['2', '1']);
      expect(controller.nextID.value, '1');
    });

    testWidgets('成功返回时加载中的底部状态被复位为完成', (tester) async {
      controller.refreshController.footerMode?.value = LoadStatus.loading;

      final future = controller.getSpotBill();
      repository.calls.single.completer.complete(_page(['1']));
      await future;
      // 没有挂载任何 Widget，需先请求一帧，才会执行 loadComplete/loadFailed 注册的下一帧回调。
      TestWidgetsFlutterBinding.instance.scheduleFrame();
      await tester.pump();

      expect(controller.refreshController.footerStatus, LoadStatus.idle);
    });
  });

  group('RWA 币种配置回退', () {
    test('按符号忽略大小写匹配 RWA 配置', () {
      final match = MSXWalletSpotBillController.matchCurrencyConfig('tsm.m', [
        MSXCurrencyConfig(
            currency: 'TSM.M',
            displayName: 'TSM.M',
            logo: 'https://example.com/tsm.png'),
      ]);
      expect(match?.displayName, 'TSM.M');
      expect(match?.logo, 'https://example.com/tsm.png');
      expect(
          MSXWalletSpotBillController.matchCurrencyConfig('btc', const []),
          isNull);
    });

    test('现货缓存缺失时回退 RWA 配置并按 RWA 拉取行情', () async {
      repository.rwaCurrencies = [
        MSXCurrencyConfig(
            currency: 'TSM.M',
            displayName: 'TSM.M',
            logo: 'https://example.com/tsm.png'),
      ];
      controller.currencyStr.value = 'TSM.M';

      await controller.resolveCurrencyConfig();

      expect(controller.currency.value?.logo, 'https://example.com/tsm.png');
      expect(controller.currency.value?.displayName, 'TSM.M');
      expect(controller.product.value, MSXSpotProduct.rwa);
      expect(repository.marketCalls, [MSXSpotProduct.rwa]);
    });
  });
}
