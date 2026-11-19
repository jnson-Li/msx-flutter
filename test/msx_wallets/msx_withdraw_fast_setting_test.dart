import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_fast_setting.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_outter.dart';

class _Repository implements MSXWithdrawRepository {
  final lists = <String, Completer<MSXWalletsAddressList>>{};

  @override
  Future<MSXWalletsAddressList> getWithdrawAddressList(
    String? chain,
    String? currency,
    String? address,
    int page,
    int size,
    MSXWalletsWithdrawType withdrawType,
  ) =>
      (lists[address!] = Completer()).future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Page extends MSXWalletsWithdrawOutter {
  const _Page(_Repository repository)
      : super(coin: 'USDT', type: 0, repository: repository);

  @override
  MSX_WalletsWithdrawOutter createState() => _State();
}

class _State extends MSX_WalletsWithdrawOutter {
  @override
  void loadInitialWithdrawData() {}

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.shrink());
}

void main() {
  group('msxIsFastWithdrawOpen', () {
    test('仅 status==1 开启，其它一律关闭', () {
      expect(msxIsFastWithdrawOpen(1), isTrue);
      expect(msxIsFastWithdrawOpen(0), isFalse);
      expect(msxIsFastWithdrawOpen(2), isFalse);
      expect(msxIsFastWithdrawOpen(null), isFalse);
      expect(msxIsFastWithdrawOpen('1'), isFalse);
    });
  });

  group('外部提现白名单竞态', () {
    setUp(() async => Lokalise.initMock());

    testWidgets('旧地址白名单结果不覆盖新地址', (tester) async {
      final repo = _Repository();
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => _Page(repo)),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(
        child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final state = tester.state<_State>(find.byType(_Page));
      state.selectCoin = MSXCurrencyConfig(currency: 'usdt', id: 3);
      state.openFastSetting = true;

      state.isWhiteListAddress('old-white');
      state.isWhiteListAddress('new-normal');
      expect(state.isWhiteList, isFalse);

      repo.lists['new-normal']!.complete(MSXWalletsAddressList(items: [
        MSXWalletsAddressListItem(
            address: 'new-normal', memo: '', isWhiteList: 0),
      ]));
      await tester.pump();
      expect(state.isWhiteList, isFalse);
      expect(state.containAddress, isTrue);

      // 旧白名单结果晚到，不得把新地址重新标成白名单。
      repo.lists['old-white']!.complete(MSXWalletsAddressList(items: [
        MSXWalletsAddressListItem(
            address: 'old-white', memo: '', isWhiteList: 1),
      ]));
      await tester.pump();
      expect(state.isWhiteList, isFalse);
      expect(state.containAddress, isTrue);
    });
  });
}
