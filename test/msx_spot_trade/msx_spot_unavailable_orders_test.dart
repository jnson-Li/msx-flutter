import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_unavailable_panel.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets(
      'cold start, failure, retry and loaded orders remain valid slivers',
      (tester) async {
    var status = 0;
    var retries = 0;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          update = setState;
          return CustomScrollView(slivers: [
            const SliverToBoxAdapter(child: Text('BTC/USDT')),
            if (status < 2)
              MSXSpotUnavailableOrders(
                isLoading: status == 0,
                onRetry: () {
                  retries++;
                  setState(() => status = 0);
                },
              )
            else
              SliverList(
                  delegate: SliverChildListDelegate([
                const Text('Order'),
              ])),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ]);
        }),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(TextButton), findsNothing);
    update(() => status = 1);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(retries, 1);
    expect(tester.takeException(), isNull);
    update(() => status = 2);
    await tester.pumpAndSettle();
    expect(find.text('Order'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
