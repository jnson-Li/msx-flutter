import 'dart:async';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

const rwa = MSXKlineMarketType.rwaFutures;
const ordinary = MSXKlineMarketType.uType;
MSXJCLeverageMode mode(String position) =>
    MSXJCLeverageMode.fromJson({'leverageMode': 1, 'positionType': position});
void main() {
  String? account;
  late ProviderContainer container;
  setUp(() {
    account = 'test-account';
  });
  tearDown(() {
    container.dispose();
  });
  void setup(MSXLeverageLoader loader) {
    container = ProviderContainer(overrides: [
      leverageAccountProvider.overrideWithValue(() => account),
      leverageLoaderProvider.overrideWithValue(loader),
    ]);
  }

  test('RWA, U, C and demo leverage requests and WS states remain separate',
      () async {
    final calls = <MSXKlineMarketType>[];
    setup((market) async {
      calls.add(market);
      return mode(market.name);
    });
    for (final market in [
      ordinary,
      rwa,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.simUType
    ]) {
      await container
          .read(leverModelProvider(market).notifier)
          .getLeverageMode();
      expect(
          container.read(leverModelProvider(market)).positionType, market.name);
    }
    container
        .read(leverModelProvider(rwa).notifier)
        .updateWsData(mode('ISOLATED'));
    expect(container.read(leverModelProvider(ordinary)).positionType,
        ordinary.name);
    expect(container.read(leverModelProvider(rwa)).positionType, 'ISOLATED');
    expect(calls.length, 4);
  });
  test('anonymous avoids private request; login and logout refresh safely',
      () async {
    var calls = 0;
    setup((_) async {
      calls++;
      return mode('CROSSED');
    });
    account = null;
    final notifier = container.read(leverModelProvider(rwa).notifier);
    await notifier.getLeverageMode();
    expect(calls, 0);
    account = 'test-account';
    await notifier.getLeverageMode();
    expect(container.read(leverModelProvider(rwa)).positionType, 'CROSSED');
    account = null;
    await notifier.getLeverageMode();
    expect(container.read(leverModelProvider(rwa)).positionType, isNull);
    expect(calls, 1);
  });
  test('old HTTP cannot overwrite newer request or WS mode', () async {
    final requests = <Completer<MSXJCLeverageMode?>>[];
    setup((_) {
      final request = Completer<MSXJCLeverageMode?>();
      requests.add(request);
      return request.future;
    });
    final notifier = container.read(leverModelProvider(rwa).notifier);
    final old = notifier.getLeverageMode();
    final fresh = notifier.getLeverageMode();
    requests[1].complete(mode('ISOLATED'));
    await fresh;
    requests[0].complete(mode('CROSSED'));
    await old;
    expect(container.read(leverModelProvider(rwa)).positionType, 'ISOLATED');
    final pending = notifier.getLeverageMode();
    notifier.updateWsData(mode('WS'));
    requests[2].complete(mode('HTTP'));
    await pending;
    expect(container.read(leverModelProvider(rwa)).positionType, 'WS');
  });
  test('account switch and clearing invalidate pending request', () async {
    final pending = Completer<MSXJCLeverageMode?>();
    setup((_) => pending.future);
    final notifier = container.read(leverModelProvider(rwa).notifier);
    final request = notifier.getLeverageMode();
    account = 'another-account';
    notifier.clearData();
    pending.complete(mode('old-account'));
    await request;
    expect(container.read(leverModelProvider(rwa)).positionType, isNull);
  });
  test('refresh failure preserves current market mode and allows retry',
      () async {
    var failed = false;
    setup((_) async {
      if (failed) throw StateError('offline');
      return mode('CROSSED');
    });
    final notifier = container.read(leverModelProvider(rwa).notifier);
    await notifier.getLeverageMode();
    failed = true;
    await notifier.getLeverageMode();
    expect(container.read(leverModelProvider(rwa)).positionType, 'CROSSED');
    failed = false;
    await notifier.getLeverageMode();
    expect(container.read(leverModelProvider(rwa)).positionType, 'CROSSED');
  });
  test('contract not open resets only its own market', () async {
    setup((market) async {
      if (market == rwa) {
        throw MSXJCBizError(
            requestOptions: RequestOptions(path: '/test'),
            mc: '',
            code: 'contract_not_open',
            type: MSXJCErrorType.other,
            message: '',
            ma: []);
      }
      return mode('CROSSED');
    });
    await container
        .read(leverModelProvider(ordinary).notifier)
        .getLeverageMode();
    final notifier = container.read(leverModelProvider(rwa).notifier);
    notifier.updateWsData(mode('ISOLATED'));
    await notifier.getLeverageMode();
    expect(container.read(leverModelProvider(rwa)).positionType, isNull);
    expect(
        container.read(leverModelProvider(ordinary)).positionType, 'CROSSED');
  });
  test('disposed provider ignores old asynchronous completion', () async {
    final pending = Completer<MSXJCLeverageMode?>();
    setup((_) => pending.future);
    final request =
        container.read(leverModelProvider(rwa).notifier).getLeverageMode();
    container.invalidate(leverModelProvider(rwa));
    pending.complete(mode('old'));
    await request;
    expect(container.read(leverModelProvider(rwa)).positionType, isNull);
  });
}
