import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_history_deal_item.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

void main() {
  late bool previousNetworkBlocked;
  setUp(() {
    Lokalise.initMock();
    previousNetworkBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
  });
  tearDown(() => MSXEnvironmentSwitchGate.blocked = previousNetworkBlocked);

  // 使用接口原始字段挂载两个真实展示入口，覆盖空角色及正常 Maker/Taker。
  for (final isDetailPage in [false, true]) {
    for (final rawRole in [null, 'TAKER', 'MAKER']) {
      testWidgets('RWA role $rawRole, order detail=$isDetailPage',
          (tester) async {
        final model = MSXSpotDealHistoryItemModel.fromJson({
          'symbol': 'aapl.m/usdt',
          'baseCurrency': 'aapl.m',
          'quoteCurrency': 'usdt',
          'feeCurrency': 'usdt',
          'fee': '0',
          'takerMaker': rawRole,
        });
        await tester.pumpWidget(MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXHistoryDealItem(
              product: MSXSpotProduct.rwa,
              bizType: MSXBizType.spot,
              itemModel: model,
              isDetailPage: isDetailPage,
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final expected = rawRole == null
            ? '--'
            : rawRole == 'TAKER'
                ? 'Taker'
                : 'Maker';
        expect(find.text(expected), findsOneWidget);
        for (final other in ['--', 'Taker', 'Maker']) {
          if (other != expected) expect(find.text(other), findsNothing);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
