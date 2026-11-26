import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_history_deal_item.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

void main() {
  late bool previousNetworkBlocked;
  setUp(() {
    Lokalise.initMock();
    // 仅验证布局，隔离币种缓存缺失时触发的后台配置请求。
    previousNetworkBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
  });
  tearDown(() => MSXEnvironmentSwitchGate.blocked = previousNetworkBlocked);

  // 两类现货使用同一明细布局；直接测量字号、左右边界和行距，防止详情再次缩小缩进。
  for (final product in [MSXSpotProduct.spot, MSXSpotProduct.rwa]) {
    testWidgets('$product detail rows align with order information',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
            body: MSXHistoryDealItem(
          product: product,
          bizType: MSXBizType.spot,
          isDetailPage: true,
        )),
      ));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MSXHistoryDealItem));
      final strings = Lt.of(context);
      final labels = [
        strings.copytrade_date_time,
        strings.price,
        strings.wallet_fiat_deposit_amount,
        strings.spot_entrust_amount_title,
        strings.fee_softnote,
        strings.spot_role,
      ];
      for (var index = 0; index < labels.length; index++) {
        final finder = find.text(labels[index]);
        final text = tester.widget<Text>(finder);
        expect(text.style!.fontSize, 14);
        expect(text.style!.fontWeight, FontWeight.w500);
        expect(tester.getTopLeft(finder).dx, 20);
        if (index > 0) {
          expect(
              tester.getTopLeft(finder).dy -
                  tester.getBottomLeft(find.text(labels[index - 1])).dy,
              closeTo(18, 0.01));
        }
      }
      final role = find.text(product == MSXSpotProduct.rwa ? '--' : 'Maker');
      expect(tester.widget<Text>(role).style!.fontSize, 14);
      expect(tester.getBottomRight(role).dx,
          tester.view.physicalSize.width / tester.view.devicePixelRatio - 20);
      expect(tester.takeException(), isNull);
    });
  }
}
