import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_small_assets_exchange_controller.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  testWidgets('关闭 Controller 后兑换状态轮询停止且不再发起请求', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: const SizedBox(),
    ));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(SizedBox));

    var statusCalls = 0;
    final firstStatus = Completer<bool?>();
    final controller = MSXWalletSmallAssetsToJuController(
      fetchExchangeStatus: (_) {
        statusCalls++;
        if (statusCalls == 1) {
          return firstStatus.future;
        }
        return Future.value(false);
      },
    );

    // 直接测状态轮询，绕过 Loading / Toast / 提交兑换依赖。
    controller.smallAssetsExchangeStatus(context, 'order-1');
    await tester.pump();
    expect(statusCalls, 1);
    expect(controller.isStatusPolling, isFalse);

    firstStatus.complete(false);
    await tester.pump();
    expect(controller.isStatusPolling, isTrue);

    final generation = controller.statusPollGeneration;
    controller.onClose();
    expect(controller.isStatusPolling, isFalse);
    expect(controller.statusPollGeneration, greaterThan(generation));

    await tester.pump(const Duration(seconds: 2));
    expect(statusCalls, 1);
  });

  test('stopStatusPolling 会使进行中的代次失效', () {
    final controller = MSXWalletSmallAssetsToJuController(
      fetchExchangeStatus: (_) async => false,
    );
    final before = controller.statusPollGeneration;
    controller.stopStatusPolling();
    expect(controller.statusPollGeneration, before + 1);
    expect(controller.isStatusPolling, isFalse);
    controller.onClose();
  });
}
