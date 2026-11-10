import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_outter.dart';
import 'package:msx/msx_wallets/msx_widget/msx_withdraw_address_scan_button.dart';

class _Repository implements MSXWithdrawRepository {
  final match = <String, Completer<List<MSXWalletsMatchAddressModel>>>{};
  final chains = <String, Completer<List<MSXWalletsChainInfoModel>>>{};

  @override
  Future<List<MSXWalletsMatchAddressModel>> matchAddress({
    required String address,
    String? currencyId,
    String? chainId,
  }) =>
      (match[address] = Completer()).future;

  @override
  Future<List<MSXWalletsChainInfoModel>> getWalletsWithdrawAddressChain({
    String? currencyId,
    String? address,
  }) =>
      (chains[address!] = Completer()).future;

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
  Widget build(BuildContext context) => Scaffold(body: buildAddressInput());
}

void main() {
  setUp(() async => Lokalise.initMock());

  for (final oldReachedChainLookup in [false, true]) {
    testWidgets('旧地址结果不覆盖新地址 (chain lookup=$oldReachedChainLookup)',
        (tester) async {
      final repo = _Repository();
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => _Page(repo)),
        GoRoute(
          path: MSXRouterManifest.scanQrPage,
          builder: (_, __) => const Scaffold(body: Text('scanner')),
        ),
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
      final chain = MSXWalletsChainInfoModel(chainId: 1)..canMatch = false;
      state.chainList = [chain];
      state.selectChainID = 1;
      state.inputAddressC.text = 'old-address';
      final old = state.matchAddress('old-address');
      if (oldReachedChainLookup) {
        repo.match['old-address']!.complete([]);
        await tester.pump();
      }

      await tester.tap(find.byType(MSXWithdrawAddressScanButton));
      await tester.pumpAndSettle();
      router.pop('new-address');
      await tester.pumpAndSettle();
      expect(state.inputAddressC.text, 'new-address');
      expect(state.selectChainID, isNull);
      expect(chain.canMatch, isTrue);

      repo.match['new-address']!.complete([]);
      await tester.pump();
      repo.chains['new-address']!.complete([
        MSXWalletsChainInfoModel(chainId: 1)..match = true,
      ]);
      await tester.pumpAndSettle();
      if (oldReachedChainLookup) {
        repo.chains['old-address']!.complete([
          MSXWalletsChainInfoModel(chainId: 1)..match = false,
        ]);
      } else {
        repo.match['old-address']!.complete([]);
      }
      await old;
      await tester.pumpAndSettle();

      expect(repo.chains.containsKey('old-address'), oldReachedChainLookup);
      expect(state.addressErrorText, isNull);
      expect(chain.canMatch, isTrue);
    });
  }
}
