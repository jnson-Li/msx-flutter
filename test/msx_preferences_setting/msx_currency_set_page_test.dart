import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_currency_set_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Future<GoRouter> open(
    WidgetTester tester,
    MSXConvertRepository repository,
  ) async {
    final router = GoRouter(routes: [
      GoRoute(
          path: '/', builder: (_, __) => const Scaffold(body: Text('Home'))),
      GoRoute(
        path: '/wallet-currency',
        builder: (_, __) => Scaffold(
          body: MSXWalletSelectFiatCurrency(repository: repository),
        ),
      ),
      GoRoute(
        path: '/currency',
        builder: (_, __) => MSXCurrencySetPage(repository: repository),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fiatConvertProvider.overrideWith((_) => 'USD')],
        child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('钱包保存失败停留在原页，重试成功才更新计价币', (tester) async {
    var allowWrite = false;
    final repository = MSXConvertRepository.forTesting(
      read: (_) => 'USD',
      write: (_, __) => allowWrite,
    );
    final router = await open(tester, repository);
    router.push('/wallet-currency');
    await tester.pumpAndSettle();
    final page = find.byType(MSXWalletSelectFiatCurrency);
    final context = tester.element(page);
    final provider = ProviderScope.containerOf(context);
    await tester.tap(find.text(Lt.of(context).change_fiat_name));
    await tester.pumpAndSettle();

    await tester.tap(find.text('KRW'));
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
    expect(provider.read(fiatConvertProvider), 'USD');
    expect(repository.currency, 'USD');

    allowWrite = true;
    await tester.tap(find.text('KRW'));
    await tester.pumpAndSettle();
    expect(page, findsNothing);
    expect(provider.read(fiatConvertProvider), 'KRW');
  });

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
  }

  testWidgets('钱包和设置不再提供 INR 计价，历史偏好回到 USD', (tester) async {
    final repository = MSXConvertRepository.forTesting(
      read: (_) => 'INR',
      write: (_, __) => true,
    );
    expect(await repository.getCurrency(), 'USD');
    expect(repository.setCurrency('INR'), isFalse);
    final router = await open(tester, repository);
    router.push('/wallet-currency');
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(MSXWalletSelectFiatCurrency));
    await tester.tap(find.text(Lt.of(context).change_fiat_name));
    await tester.pumpAndSettle();

    expect(find.text('INR'), findsNothing);
    expect(find.text('USD'), findsOneWidget);

    router.go('/currency');
    await tester.pumpAndSettle();
    await search(tester, 'INR');
    expect(find.text('INR'), findsOneWidget); // 仅搜索框中的输入值
    expect(find.byType(MSXEmptyDataWidget), findsOneWidget);
  });

  bool selected(WidgetTester tester, String currency) {
    final row = find
        .ancestor(of: find.text(currency), matching: find.byType(InkWell))
        .first;
    return tester
        .widget<Visibility>(
          find.descendant(of: row, matching: find.byType(Visibility)),
        )
        .visible;
  }

  testWidgets('空搜索结果可清除，选择后持久化且重开时显示选中', (tester) async {
    final disk = <String, String>{};
    final repository = MSXConvertRepository.forTesting(
      read: (key) => disk[key],
      write: (key, value) {
        disk[key] = value;
        return true;
      },
    );
    final router = await open(tester, repository);
    final result = router.push<MSXCurrencyModel>('/currency');
    await tester.pumpAndSettle();
    expect(selected(tester, 'USD'), isTrue);

    await search(tester, 'no currency');
    expect(find.byType(MSXEmptyDataWidget), findsOneWidget);
    await tester.tap(
      find.descendant(
          of: find.byType(TextField), matching: find.byType(InkWell)),
    );
    await tester.pumpAndSettle();
    expect(find.text('USD'), findsOneWidget);

    await search(tester, ' eUr ');
    expect(find.text('USD'), findsNothing);
    await tester.tap(find.text('EUR'));
    await tester.pumpAndSettle();
    expect((await result)?.content, 'EUR');
    expect(await repository.getCurrency(), 'EUR');
    final container =
        ProviderScope.containerOf(tester.element(find.text('Home')));
    expect(container.read(fiatConvertProvider), 'EUR');

    router.push('/currency');
    await tester.pumpAndSettle();
    await search(tester, 'eur');
    expect(selected(tester, 'EUR'), isTrue);
  });

  testWidgets('保存失败保留旧计价币，取消返回不修改设置', (tester) async {
    var writes = 0;
    final repository = MSXConvertRepository.forTesting(
      read: (_) => 'USD',
      write: (_, __) {
        writes++;
        return false;
      },
    );
    final router = await open(tester, repository);
    final result = router.push<MSXCurrencyModel>('/currency');
    await tester.pumpAndSettle();
    await tester.tap(find.text('KRW'));
    await tester.pumpAndSettle();

    expect(writes, 1);
    expect(find.byType(MSXCurrencySetPage), findsOneWidget);
    expect(selected(tester, 'USD'), isTrue);
    expect(repository.currency, 'USD');
    router.pop();
    await tester.pumpAndSettle();
    expect(await result, isNull);
    expect(writes, 1);
  });
}
