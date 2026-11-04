import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_currency_list.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_currency_list.dart';

const _screenWidth = 375.0;
const _longFullName =
    'GraniteShares ETF Trust GraniteShares 2x Short COIN Daily ETF Extra Long';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  /// 以 375 宽的窄屏挂载单个列表项；布局溢出会作为 FlutterError 让用例失败。
  Future<void> mount(WidgetTester tester, Widget item) async {
    tester.view.physicalSize = const Size(_screenWidth * 3, 812 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: Column(children: [item])),
      ),
    ));
    await tester.pump();
  }

  String pauseText(WidgetTester tester) =>
      Lt.of(tester.element(find.byType(Scaffold))).wallet_pause;

  group('MSXRechargeCurrencyListItem', () {
    testWidgets('超长全称不溢出，暂停标签完整显示且不压住索引栏留白', (tester) async {
      await mount(
        tester,
        const MSXRechargeCurrencyListItem(
          logo: '',
          displayName: 'CONI.M',
          fullName: _longFullName,
          isPause: true,
        ),
      );

      expect(tester.takeException(), isNull);
      final pause = find.text(pauseText(tester));
      expect(pause, findsOneWidget);
      final pauseRect = tester.getRect(pause);
      expect(
        pauseRect.right,
        lessThanOrEqualTo(
            _screenWidth - MSXRechargeCurrencyListItem.indexBarReservedWidth),
      );

      final nameRect = tester.getRect(find.byType(RichText).first);
      expect(nameRect.right, lessThanOrEqualTo(pauseRect.left));
      final nameText = tester.widget<RichText>(find.byType(RichText).first);
      expect(nameText.maxLines, 1);
      expect(nameText.overflow, TextOverflow.ellipsis);
    });

    testWidgets('未暂停时不显示暂停标签，名称不进入索引栏留白', (tester) async {
      await mount(
        tester,
        const MSXRechargeCurrencyListItem(
          logo: '',
          displayName: 'CONL.M',
          fullName: _longFullName,
          isPause: false,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text(pauseText(tester)), findsNothing);
      final nameRect = tester.getRect(find.byType(RichText).first);
      expect(
        nameRect.right,
        lessThanOrEqualTo(
            _screenWidth - MSXRechargeCurrencyListItem.indexBarReservedWidth),
      );
    });

    testWidgets('点击整行触发回调', (tester) async {
      var tapped = 0;
      await mount(
        tester,
        MSXRechargeCurrencyListItem(
          logo: '',
          displayName: 'USDT',
          fullName: 'Tether',
          isPause: false,
          onTap: () => tapped++,
        ),
      );

      await tester.tap(find.byType(MSXRechargeCurrencyListItem));
      expect(tapped, 1);
    });
  });

  group('MSXCoinListItemWidget', () {
    testWidgets('超长名称和全称截断显示，余额与折合金额完整可见', (tester) async {
      await mount(
        tester,
        const MSXCoinListItemWidget(
          logo: '',
          name: 'CONI.M',
          amount: '12345.678',
          detailName: _longFullName,
          convertAmount: '≈\$12,345.67',
          suspend: true,
          offline: false,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text(pauseText(tester)), findsOneWidget);

      final amountRect =
          tester.getRect(find.text('12345.678'.toDecimalString()!));
      final convertRect = tester.getRect(find.text('≈\$12,345.67'));
      expect(amountRect.right, lessThanOrEqualTo(_screenWidth - 16));
      expect(convertRect.right, lessThanOrEqualTo(_screenWidth - 16));

      final detail = find.text(_longFullName);
      expect(tester.getRect(detail).right, lessThanOrEqualTo(convertRect.left));
      final detailText = tester.widget<Text>(detail);
      expect(detailText.maxLines, 1);
      expect(detailText.overflow, TextOverflow.ellipsis);
    });

    testWidgets('热门（offline）样式下超长全称不挤出余额', (tester) async {
      await mount(
        tester,
        const MSXCoinListItemWidget(
          logo: '',
          name: 'CONL.M',
          amount: '1000',
          detailName: _longFullName,
          convertAmount: '0',
          suspend: false,
          offline: true,
        ),
      );

      expect(tester.takeException(), isNull);
      final amountRect = tester.getRect(find.text('1000'.toDecimalString()!));
      expect(amountRect.right, lessThanOrEqualTo(_screenWidth - 16));
      expect(tester.getRect(find.text(_longFullName)).right,
          lessThanOrEqualTo(amountRect.left));
    });
  });
}
