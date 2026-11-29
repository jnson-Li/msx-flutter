import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_list_child_view.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_spot_funds_history_transfer_view.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Widget host({String? from, String? to}) {
    return MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => MSXSpotFundsHistoryTransferViewWidget(
              coinName: 'usdt',
              time: '2026-09-17 17:31:30',
              amount: '2,324',
              direction: from == null
                  ? 'Spot>Futures'
                  : '${getTransferAccount(context, from)}>${getTransferAccount(context, to)}',
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('现货划转历史显示统一账户名称并保留方向和查询参数', (tester) async {
    final requests = <List<Object?>>[];
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXSpotFundsHistoryListChildView(
            tag: MSXSpotFundsHistoryTag.MSXTransfer,
            currencyLoader: () async => [],
            transferHistoryLoader: (fromId, start, end) async {
              requests.add([fromId, start, end]);
              return MSXTransferHistoryModel(hasNext: false, items: [
                MSXTransferHistoryListItem(id: '1', currency: 'USDT', amount: '2',
                    bizType: 'FUTURES_U', toBizType: 'FUND', createdTime: 1795560000000),
                MSXTransferHistoryListItem(id: '2', currency: 'USDT', amount: '100',
                    bizType: 'SPOT', toBizType: 'FUTURES_U', createdTime: 1795559999000),
                MSXTransferHistoryListItem(id: '3', currency: 'USDT', amount: '3',
                    bizType: 'RWA_SPOT', toBizType: 'FUTURES_RWA_U', createdTime: 1795559998000),
                MSXTransferHistoryListItem(id: '4', currency: 'USDT', amount: '4',
                    bizType: 'UNKNOWN', toBizType: 'SPOT', createdTime: 1795559997000),
              ]);
            },
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(requests.single.first, '');
    expect(requests.single[1], isA<int>());
    expect(requests.single[2], isA<int>());
    expect(find.text('合约账户>资金账户'), findsOneWidget);
    expect(find.text('现货账户>合约账户'), findsNWidgets(2));
    expect(find.text('-->现货账户'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(find.textContaining('币币'), findsNothing);
    expect(find.textContaining('RWA'), findsNothing);
  });

  testWidgets('退役账户在历史记录中显示未知方向，原始金额保留', (tester) async {
    await tester.pumpWidget(host(from: 'JU_PAY', to: 'SPOT'));
    await tester.pumpAndSettle();

    expect(find.text('-->Crypto Spot'), findsOneWidget);
    expect(find.text('2,324'), findsOneWidget);
  });

  testWidgets('划转记录按三行展示币种时间、数量和方向短文案', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('USDT'), findsOneWidget);
    expect(find.text('2026-09-17 17:31:30'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.text('2,324'), findsOneWidget);
    expect(find.text('Direction'), findsOneWidget);
    expect(find.text('Spot>Futures'), findsOneWidget);
    expect(find.text('Spot Account > U-based contract account'), findsNothing);

    final coinY = tester.getCenter(find.text('USDT')).dy;
    final timeY = tester.getCenter(find.text('2026-09-17 17:31:30')).dy;
    final quantityY = tester.getCenter(find.text('Quantity')).dy;
    final amountY = tester.getCenter(find.text('2,324')).dy;
    final directionY = tester.getCenter(find.text('Direction')).dy;
    final pathY = tester.getCenter(find.text('Spot>Futures')).dy;

    // 金额在第二行，不在币种右侧；方向短文案在第三行。
    expect((timeY - coinY).abs(), lessThan(8));
    expect((amountY - quantityY).abs(), lessThan(8));
    expect((pathY - directionY).abs(), lessThan(8));
    expect(quantityY, greaterThan(coinY));
    expect(directionY, greaterThan(quantityY));
    expect(tester.takeException(), isNull);
  });
}
