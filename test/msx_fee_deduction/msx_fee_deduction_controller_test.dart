import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_repository.dart';
import 'msx_fee_deduction_model_test.dart' show feeOverviewJson;

class FakeFeeSource implements MSXFeeDeductionSource {
  Future<MSXFeeDeductionOverview> Function(MSXFeeDeductionTarget)? read;
  Future<MSXFeePreferenceResult> Function(Map<String, dynamic>)? write;
  final bodies = <Map<String, dynamic>>[];
  final keys = <String>[];
  int loads = 0;
  @override
  Future<MSXFeeDeductionOverview> overview(MSXFeeDeductionTarget target) {
    loads++;
    return read?.call(target) ??
        Future.value(MSXFeeDeductionOverview.fromJson(feeOverviewJson(
            productLine: target.productLine, id: target.symbolId)));
  }

  @override
  Future<MSXFeePreferenceResult> save(MSXFeeDeductionTarget target,
      Map<String, dynamic> body, String key) async {
    bodies.add(body);
    keys.add(key);
    if (write != null) return await write!(body);
    return MSXFeePreferenceResult.fromJson({
      ...body,
      'version': '${int.parse(body['expectedVersion']) + 1}',
      'status': 'ACCEPTED',
    });
  }
}

const feeTarget = MSXFeeDeductionTarget(
    productLine: 'CRYPTO_SPOT',
    symbolId: '640',
    symbol: 'sol_usdt',
    scope: 'spot');

const rwaFuturesFeeTarget = MSXFeeDeductionTarget(
    productLine: 'RWA_FUTURES',
    symbolId: '640',
    symbol: 'aapl_usdt',
    scope: 'rwaFutures');

void main() {
  late String? identity;
  late FakeFeeSource source;
  late MSXFeeDeductionController controller;
  setUp(() {
    identity = 'account-a';
    source = FakeFeeSource();
    var key = 0;
    controller = MSXFeeDeductionController(
        source: source,
        accountIdentity: () => identity,
        newKey: () => 'operation-${++key}');
  });
  tearDown(() => controller.dispose());

  test('RWA 推送只刷新同品种，运营关停时停用抵扣并保留已存偏好', () async {
    final refresh = Completer<MSXFeeDeductionOverview>();
    await controller.load(rwaFuturesFeeTarget);
    expect(controller.visible, true);
    await controller.invalidateLineStatus('CRYPTO_FUTURES');
    expect(source.loads, 1);
    source.read = (_) => refresh.future;
    final invalidation = controller.invalidateLineStatus('RWA_FUTURES');
    expect(controller.visible, false);
    expect(controller.canInteract, false);
    refresh.complete(MSXFeeDeductionOverview.fromJson(feeOverviewJson(
      productLine: 'RWA_FUTURES', lineEnabled: false, enabled: true,
    )));
    await invalidation;
    expect(source.loads, 2);
    expect(controller.overview!.enabled, true);
    expect(controller.visible, false);
    expect(source.bodies, isEmpty);

    source.read = null;
    await controller.invalidateLineStatus('RWA_FUTURES');
    expect(controller.visible, true);
    identity = null;
    await controller.invalidateLineStatus('RWA_FUTURES');
    expect(source.loads, 3);
    expect(controller.visible, false);
  });

  test('配置变化期间丢弃首次概览旧响应，完成后补读一次', () async {
    final initial = Completer<MSXFeeDeductionOverview>();
    final latest = Completer<MSXFeeDeductionOverview>();
    source.read = (_) => source.loads == 1 ? initial.future : latest.future;
    final loadingStates = <bool>[];
    controller.addListener(
        () => loadingStates.add(controller.waitingForInitialOverview));
    final first = controller.load(rwaFuturesFeeTarget);
    expect(controller.waitingForInitialOverview, true);
    await controller.invalidateLineStatus('RWA_FUTURES');
    await controller.invalidateLineStatus('RWA_FUTURES');
    expect(source.loads, 1);
    initial.complete(MSXFeeDeductionOverview.fromJson(
        feeOverviewJson(productLine: 'RWA_FUTURES')));
    await first;
    expect(controller.overview, isNull);
    expect(source.loads, 2);
    expect(controller.waitingForInitialOverview, true);
    expect(loadingStates, isNot(contains(false)));
    latest.complete(MSXFeeDeductionOverview.fromJson(feeOverviewJson(
        productLine: 'RWA_FUTURES', lineEnabled: false)));
    await Future<void>.delayed(Duration.zero);
    expect(controller.overview?.lineEnabled, false);
    expect(controller.waitingForInitialOverview, false);
  });

  test('运营配置变化使确认弹窗旧快照失效，关闭后重新读取', () async {
    await controller.load(rwaFuturesFeeTarget);
    final preview = controller.overview!;
    expect(controller.beginPreview(preview), true);
    await controller.invalidateLineStatus('RWA_FUTURES');
    expect(source.loads, 1);
    controller.endPreview(preview);
    expect(
      await controller.save(expected: preview, enabled: true),
      MSXFeeDeductionIssue.unavailable,
    );
    expect(source.loads, 2);
    expect(source.bodies, isEmpty);
  });

  test('保存结果不覆盖运营开关，刷新后仍保留原幂等操作', () async {
    await controller.load(rwaFuturesFeeTarget);
    final response = Completer<MSXFeePreferenceResult>();
    source.write = (_) => response.future;
    final save = controller.save(expected: controller.overview!, enabled: true);
    source.read = (_) async => MSXFeeDeductionOverview.fromJson(
        feeOverviewJson(productLine: 'RWA_FUTURES', lineEnabled: false));
    await controller.invalidateLineStatus('RWA_FUTURES');
    expect(controller.visible, false);
    expect(source.loads, 1);
    response.completeError(TimeoutException('fixture'));
    expect(await save, MSXFeeDeductionIssue.unknown);
    await Future<void>.delayed(Duration.zero);
    expect(controller.retryPending, true);
    expect(controller.overview?.lineEnabled, false);
    await controller.load(rwaFuturesFeeTarget);
    expect(controller.visible, false);

    source.read = null;
    await controller.invalidateLineStatus('RWA_FUTURES');
    source.write = null;
    expect(
      await controller.save(expected: controller.overview!, enabled: true),
      isNull,
    );
    expect(source.keys, ['operation-1', 'operation-1']);
    expect(source.bodies.first, source.bodies.last);
  });

  test('logged out does not request; login, refresh and logout isolate state',
      () async {
    identity = null;
    await controller.load(feeTarget);
    expect(source.loads, 0);
    expect(controller.visible, false);
    identity = 'account-a';
    await controller.load(feeTarget);
    expect(controller.visible, true);
    expect(controller.overview!.enabled, false);
    await controller.load(feeTarget);
    expect(source.loads, 2);
    identity = null;
    controller.clear();
    expect(controller.overview, null);
    expect(controller.visible, false);
  });

  // 运营配置控制显隐，与用户偏好和折扣比例独立；未开放时不能预览或保存。
  for (final product in [
    'CRYPTO_SPOT',
    'RWA_SPOT',
    'CRYPTO_FUTURES',
    'RWA_FUTURES'
  ]) {
    test('$product follows operator visibility without rewriting preference',
        () async {
      final target = MSXFeeDeductionTarget(
          productLine: product,
          symbolId: '640',
          symbol: 'sol_usdt',
          scope: product);
      for (final enabled in [false, true]) {
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(
                productLine: product, lineEnabled: false, enabled: enabled));
        await controller.load(target);
        expect(controller.visible, false);
        expect(controller.canInteract, false);
        expect(controller.beginPreview(controller.overview!), false);
        expect(controller.overview!.enabled, enabled);
        final saves = source.bodies.length;
        expect(
            await controller.save(
                expected: controller.overview!, enabled: !enabled),
            MSXFeeDeductionIssue.unavailable);
        expect(source.bodies.length, saves);
        expect(controller.overview!.enabled, enabled);
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(productLine: product, enabled: enabled)
              ..['discountRatio'] = '0');
        await controller.load(target);
        expect(controller.visible, true);
        expect(controller.canInteract, true);
        expect(controller.overview!.enabled, enabled);
        expect(
            await controller.save(
                expected: controller.overview!, enabled: !enabled),
            isNull);
        expect(controller.overview!.enabled, !enabled);
      }
      identity = null;
      expect(controller.visible, false);
      expect(controller.canInteract, false);
    });
  }

  test('accepted preference updates version and preserves both direction rates',
      () async {
    await controller.load(feeTarget);
    expect(await controller.save(expected: controller.overview!, enabled: true),
        null);
    expect(source.bodies.single, {
      'productLine': 'CRYPTO_SPOT',
      'enabled': true,
      'expectedVersion': '0'
    });
    expect(controller.overview!.version, '1');
    expect(controller.overview!.buy.taker(true), '0.225%');
    await controller.save(expected: controller.overview!, enabled: false);
    expect(source.bodies.last['expectedVersion'], '1');
    expect(source.keys, ['operation-1', 'operation-2']);
    expect(controller.overview!.enabled, false);
  });

  test('in-flight and uncertain saves retry with original body and key',
      () async {
    await controller.load(feeTarget);
    final response = Completer<MSXFeePreferenceResult>();
    source.write = (_) => response.future;
    final pending =
        controller.save(expected: controller.overview!, enabled: true);
    expect(controller.saving, true);
    await controller.save(expected: controller.overview!, enabled: false);
    expect(source.keys.length, 1);
    response.completeError(TimeoutException('timeout'));
    expect(await pending, MSXFeeDeductionIssue.unknown);
    expect(controller.overview!.enabled, false);
    expect(controller.retryPending, true);
    source.write = null;
    await controller.save(expected: controller.overview!, enabled: false);
    expect(source.keys, ['operation-1', 'operation-1']);
    expect(source.bodies.first, source.bodies.last);
    expect(controller.overview!.enabled, true);
  });

  test(
      'old symbol and previous account requests cannot replace current overview',
      () async {
    final delayed = Completer<MSXFeeDeductionOverview>();
    source.read = (_) => delayed.future;
    final first = controller.load(feeTarget);
    identity = 'account-b';
    source.read = null;
    const next = MSXFeeDeductionTarget(
        productLine: 'RWA_SPOT',
        symbolId: '641',
        symbol: 'aapl_usdt',
        scope: 'rwa');
    await controller.load(next);
    delayed.complete(MSXFeeDeductionOverview.fromJson(feeOverviewJson()));
    await first;
    expect(controller.overview!.symbolId, '641');
    expect(controller.overview!.productLine, 'RWA_SPOT');
  });

  test('version conflict reloads overview without replaying the user action',
      () async {
    await controller.load(feeTarget);
    source.write = (_) async => throw MSXJCBizError.jc3(
        requestOptions: RequestOptions(path: '/preference'),
        code: '500',
        ma: [],
        reason: 'FEE_DEDUCTION_VERSION_CONFLICT');
    source.read = (_) async => MSXFeeDeductionOverview.fromJson(
        feeOverviewJson(enabled: true, version: '7'));
    expect(await controller.save(expected: controller.overview!, enabled: true),
        MSXFeeDeductionIssue.conflict);
    expect(controller.overview!.version, '7');
    expect(source.loads, 2);
    expect(source.keys.length, 1);
  });

  // 概览余额只是快照；零余额或负余额不在前端阻断，以保存接口的校验结果为准。
  for (final product in [
    'CRYPTO_SPOT',
    'RWA_SPOT',
    'CRYPTO_FUTURES',
    'RWA_FUTURES'
  ]) {
    for (final balance in ['0', '-1']) {
      test('$product submits preferences despite overview balance $balance',
          () async {
        final json = feeOverviewJson(productLine: product);
        (json['msx'] as Map)['available'] = balance;
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(json);
        await controller.load(MSXFeeDeductionTarget(
            productLine: product,
            symbolId: '640',
            symbol: 'sol_usdt',
            scope: product));
        expect(
            await controller.save(
                expected: controller.overview!, enabled: true),
            isNull);
        expect(source.keys, hasLength(1));
        expect(controller.overview!.enabled, true);
        expect(
            await controller.save(
                expected: controller.overview!, enabled: false),
            isNull);
        expect(source.keys, hasLength(2));
        expect(controller.overview!.enabled, false);
      });
    }
  }

  // MSX 余额、用途和可选字段不参与前端开启校验，保存结果统一以服务端为准。
  for (final product in [
    'CRYPTO_SPOT',
    'RWA_SPOT',
    'CRYPTO_FUTURES',
    'RWA_FUTURES'
  ]) {
    test('$product submits without local MSX asset restrictions', () async {
      for (final msx in [
        null,
        <String, dynamic>{},
        {'available': '100'},
        {'available': '100', 'assetUsage': 'MARGIN'}
      ]) {
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(productLine: product)..['msx'] = msx);
        await controller.load(MSXFeeDeductionTarget(
            productLine: product,
            symbolId: '640',
            symbol: 'sol_usdt',
            scope: product));
        final count = source.keys.length;
        expect(
            await controller.save(
                expected: controller.overview!, enabled: true),
            isNull);
        expect(source.keys, hasLength(count + 1));
        expect(controller.overview!.enabled, true);
        expect(
            await controller.save(
                expected: controller.overview!, enabled: false),
            isNull);
        expect(source.keys, hasLength(count + 2));
        expect(controller.overview!.enabled, false);
      }
    });
  }

  // 接口仍可拒绝资产或余额，失败不改变偏好；下次确认应发起新操作。
  for (final product in [
    'CRYPTO_SPOT',
    'RWA_SPOT',
    'CRYPTO_FUTURES',
    'RWA_FUTURES'
  ]) {
    test(
        '$product preserves preference after server asset validation rejection',
        () async {
      for (final reason in [
        'fee_deduction_not_fee_only',
        'fee_deduction_balance_unavailable'
      ]) {
        source.read = (_) async => MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(productLine: product)..['msx'] = null);
        await controller.load(MSXFeeDeductionTarget(
            productLine: product,
            symbolId: '640',
            symbol: 'sol_usdt',
            scope: product));
        source.write = (_) async => throw MSXJCBizError.jc3(
            requestOptions: RequestOptions(path: '/preference'),
            code: '500',
            ma: [],
            reason: reason);
        final count = source.keys.length;
        expect(
            await controller.save(
                expected: controller.overview!, enabled: true),
            reason.contains('not_fee_only')
                ? MSXFeeDeductionIssue.invalidAsset
                : MSXFeeDeductionIssue.balanceUnavailable);
        expect(source.keys, hasLength(count + 1));
        expect(controller.overview!.enabled, false);
        expect(controller.retryPending, false);
        final rejectedKey = source.keys.last;
        source.write = null;
        expect(
            await controller.save(
                expected: controller.overview!, enabled: true),
            isNull);
        expect(source.keys, hasLength(count + 2));
        expect(source.keys.last, isNot(rejectedKey));
        expect(controller.overview!.enabled, true);
      }
    });
  }

  test('same user relogin rejects a previous session save result', () async {
    await controller.load(feeTarget);
    final response = Completer<MSXFeePreferenceResult>();
    source.write = (_) => response.future;
    final oldSave =
        controller.save(expected: controller.overview!, enabled: true);
    identity = null;
    controller.clear();
    identity = 'account-a';
    source.write = null;
    await controller.load(feeTarget);
    response.complete(MSXFeePreferenceResult.fromJson({
      'productLine': 'CRYPTO_SPOT',
      'symbolId': '640',
      'enabled': true,
      'version': '8',
      'status': 'ACCEPTED',
    }));
    expect(await oldSave, MSXFeeDeductionIssue.unavailable);
    expect(controller.overview!.enabled, false);
    expect(controller.overview!.version, '0');
  });

  test('changing symbols preserves the original uncertain operation for retry',
      () async {
    await controller.load(feeTarget);
    source.write = (_) async => throw TimeoutException('timeout');
    await controller.save(expected: controller.overview!, enabled: true);
    controller.detach();
    expect(controller.visible, false);
    const other = MSXFeeDeductionTarget(
        productLine: 'CRYPTO_SPOT',
        symbolId: '641',
        symbol: 'btc_usdt',
        scope: 'spot');
    await controller.load(other);
    await controller.load(feeTarget);
    expect(controller.retryPending, true);
    source.write = null;
    await controller.save(expected: controller.overview!, enabled: true);
    expect(source.keys, ['operation-1', 'operation-1']);
    expect(source.bodies.first, source.bodies.last);
  });

  test('load failure and response identity mismatch hide the switch', () async {
    source.read = (_) async => throw TimeoutException('timeout');
    await controller.load(feeTarget);
    expect(controller.visible, false);
    expect(controller.loadIssue, MSXFeeDeductionIssue.unavailable);
    source.read = (_) async => MSXFeeDeductionOverview.fromJson(
        feeOverviewJson(productLine: 'RWA_SPOT'));
    await controller.load(feeTarget);
    expect(controller.overview, null);
    expect(controller.visible, false);
  });
  test(
      'preview defers same-target refresh but does not block switching targets',
      () async {
    await controller.load(feeTarget);
    final snapshot = controller.overview!;
    expect(controller.beginPreview(snapshot), true);
    expect(controller.canInteract, false);
    expect(controller.beginPreview(snapshot), false);
    await controller.load(feeTarget);
    expect(source.loads, 1);
    controller.endPreview(snapshot);
    expect(controller.canInteract, true);
    expect(await controller.save(expected: snapshot, enabled: true), null);
    final nextSnapshot = controller.overview!;
    expect(controller.beginPreview(nextSnapshot), true);
    const other = MSXFeeDeductionTarget(
        productLine: 'CRYPTO_SPOT',
        symbolId: '641',
        symbol: 'btc_usdt',
        scope: 'spot');
    await controller.load(other);
    controller.endPreview(nextSnapshot);
    expect(controller.overview!.symbolId, '641');
    expect(controller.canInteract, true);
    expect(await controller.save(expected: nextSnapshot, enabled: false),
        MSXFeeDeductionIssue.unavailable);
  });
  test('title falls back by market and follows the latest pair metadata',
      () async {
    await controller.load(const MSXFeeDeductionTarget(
        productLine: 'CRYPTO_SPOT',
        symbolId: '640',
        symbol: 'sol_usdt',
        scope: 'spot'));
    expect(controller.displaySymbol, 'SOL/USDT');
    await controller.load(const MSXFeeDeductionTarget(
        productLine: 'CRYPTO_FUTURES',
        symbolId: '641',
        symbol: 'btc_usd',
        scope: 'cType'));
    expect(controller.displaySymbol, 'BTCUSD');
    await controller.load(const MSXFeeDeductionTarget(
        productLine: 'RWA_SPOT',
        symbolId: '642',
        symbol: 'aapl_usdt',
        displayName: 'AAPL.M/USDT',
        scope: 'rwa'));
    expect(controller.displaySymbol, 'AAPL.M/USDT');
    controller.clear();
    expect(controller.displaySymbol, '--');
  });
}
