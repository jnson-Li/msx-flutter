import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_new_funding_history_page.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_main.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_modal.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_repository.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_amount_model.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart'
    show ApiErrorHandler;
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_transfer/msx_transfer_main.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

void main() {
  final field = find.byType(TextField);
  final button = find.byType(MSXCommonButton);
  bool canTransfer(WidgetTester tester) =>
      tester.widget<MSXCommonButton>(button).enable;

  setUp(() async => Lokalise.initMock());

  testWidgets('资金账户锁定 USDT，校验金额并提交精确的可转余额', (tester) async {
    final balances = _Wallet()..fund = () async => '12.00000001';
    final transfers = _Transfers();
    final strings = await _mount(tester, balances, transfers);
    expect(find.text(strings.wallet_new_funding_account), findsOneWidget);
    expect(find.text(strings.wallet_rwa_spot_tab), findsOneWidget);
    expect(find.text('12.00000001 USDT'), findsOneWidget);
    expect(find.text('BTC'), findsNothing);
    await tester.tap(find.text('USDT').first);
    await tester.pumpAndSettle();
    expect(field, findsOneWidget);

    for (final invalid in ['', '0', '12.00000002']) {
      await tester.enterText(field, invalid);
      await tester.pump();
      expect(canTransfer(tester), isFalse, reason: 'amount: $invalid');
    }
    await tester.tap(find.text(strings.all));
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '12.00000001');
    expect(canTransfer(tester), isTrue);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final submitted = transfers.submissions.single;
    expect(submitted.from, 'FUND');
    expect(submitted.to, 'RWA_SPOT');
    expect(submitted.currency, 'usdt');
    expect(submitted.amount, '12.00000001');
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(canTransfer(tester), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('轮询保留输入，余额下降后禁用提交，空响应保留上次余额', (tester) async {
    final balances = _Wallet()..fund = () async => '10';
    await _mount(tester, balances, _Transfers());
    await tester.enterText(field, '7');
    await tester.pump();
    expect(canTransfer(tester), isTrue);

    balances.fund = () async => '6';
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('6.00000000 USDT'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, '7');
    expect(canTransfer(tester), isFalse);

    balances.fund = () async => null;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('6.00000000 USDT'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, '7');
    expect(canTransfer(tester), isFalse);
    expect(balances.fundCalls, 3);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    expect(balances.fundCalls, 3);
  });

  testWidgets('切换转出账户后忽略旧余额，未开通提示随划转方向更新', (tester) async {
    final oldBalance = Completer<String?>();
    final balances = _Wallet();
    balances.fund = () => oldBalance.future;
    balances.rwaSpot = () async => '3';
    final strings =
        await _mount(tester, balances, _Transfers(), to: 'FUTURES_RWA_U');
    expect(balances.fundCalls, 1);
    expect(find.text(strings.transfer_rwa_futures_error), findsOneWidget);

    await tester.tap(find.text(strings.wallet_new_funding_account));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.wallet_rwa_spot_tab));
    await tester.pumpAndSettle();
    expect(find.text('3.00000000 USDT'), findsOneWidget);
    oldBalance.complete('99');
    await tester.pump();
    expect(find.text('3.00000000 USDT'), findsOneWidget);
    expect(find.text('99.00000000 USDT'), findsNothing);

    await tester.tap(find.text(strings.wallet_rwa_contract_tab));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.wallet_new_funding_account));
    await tester.pumpAndSettle();
    expect(find.text(strings.transfer_rwa_futures_error), findsNothing);
    expect(find.text(strings.wallet_new_funding_account), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('互换划转方向后清空输入并展示新转出账户的余额', (tester) async {
    final balances = _Wallet();
    balances.fund = () async => '10';
    balances.rwaContract = () async => '4';
    balances.rwaOpened = true;
    final strings =
        await _mount(tester, balances, _Transfers(), to: 'FUTURES_RWA_U');
    expect(find.text(strings.transfer_rwa_futures_error), findsNothing);
    // 头部为上下两卡：标签在账户名上方
    expect(
      tester.getTopLeft(find.text(strings.wallet_transfer_from)).dy,
      lessThan(
          tester.getTopLeft(find.text(strings.wallet_new_funding_account)).dy),
    );
    expect(
      tester.getTopLeft(find.text(strings.wallet_transfer_to)).dy,
      lessThan(
          tester.getTopLeft(find.text(strings.wallet_rwa_contract_tab)).dy),
    );
    await tester.enterText(field, '7');
    await tester.pump();
    expect(canTransfer(tester), isTrue);

    final swap = find.byWidgetPredicate((widget) {
      if (widget is! SvgPicture) return false;
      final loader = widget.bytesLoader;
      return loader is SvgAssetLoader &&
          loader.assetName == MsximageAsset.assetSvgMsxIconsTransferIcon;
    });
    await tester.tap(swap);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text(strings.wallet_rwa_contract_tab)).dy,
      lessThan(
          tester.getTopLeft(find.text(strings.wallet_new_funding_account)).dy),
    );
    expect(find.text('4.00000000 USDT'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(canTransfer(tester), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('切后台暂停余额轮询，恢复前台立即补一次刷新', (tester) async {
    final balances = _Wallet()..fund = () async => '10';
    await _mount(tester, balances, _Transfers());
    expect(balances.fundCalls, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 6));
    expect(balances.fundCalls, 1);

    balances.fund = () async => '9';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(balances.fundCalls, 2);
    expect(find.text('9.00000000 USDT'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('股票划转按精确最小金额比较，低一位时拒绝提交', (tester) async {
    final config = Global.channelConfigModel;
    Global.channelConfigModel =
        MSXChannelConfigModel(appConfig: MSXAppConfig(hideStock: false));
    addTearDown(() => Global.channelConfigModel = config);
    final strings = await _mount(
      tester,
      _Wallet(),
      _Transfers(),
      from: 'SPOT',
      to: 'EQUITY',
      stockTransferLimitLoader: () async => MSXStockTransferLimit.fromJson({
        'whiteEnabled': false,
        'transferEnabled': true,
        'maxPrecision': 18,
        'minAmount': '0.250000000000000001',
      }),
    );
    expect(find.text(strings.wallet_b_stock_account_f), findsOneWidget);
    await tester.enterText(field, '0.250000000000000000');
    await tester.pump();
    expect(canTransfer(tester), isFalse);
    expect(find.textContaining('0.250000000000000001 BTC'), findsOneWidget);
    await tester.enterText(field, '0.250000000000000001');
    await tester.pump();
    expect(canTransfer(tester), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('右上角记录入口打开新版资金记录页并定位到划转 Tab', (tester) async {
    await _mount(tester, _Wallet(), _Transfers());
    // 右上角记录图标：旧版现货资金历史页不应再被打开。
    final historyIcon = find.byWidgetPredicate((widget) {
      if (widget is! SvgPicture) return false;
      final loader = widget.bytesLoader;
      return loader is SvgAssetLoader &&
          loader.assetName.contains(
              MsximageAsset.assetSvgMsxWalletsOrderHistory.split('/').last);
    });
    expect(historyIcon, findsOneWidget);

    await tester.tap(historyIcon);
    await tester.pumpAndSettle();

    expect(find.byType(MSXWalletNewFundingHistoryPage), findsOneWidget);
    expect(find.byType(MSXSpotFundsHistoryMainPage), findsNothing);
    final controller = Get.find<MSXWalletNewFundingHistoryController>();
    expect(controller.activeTab.value, MSXFundingHistoryTab.transfer);
    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabBar.controller?.index, MSXFundingHistoryTab.transfer.index);

    // 返回后释放资金记录页 Controller，避免残留到后续用例。
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('首次余额为空时，全选保持为零且不可提交', (tester) async {
    final strings = await _mount(tester, _Wallet(), _Transfers());
    await tester.tap(find.text(strings.all));
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '0');
    expect(canTransfer(tester), isFalse);
    await tester.pumpWidget(const SizedBox());
  });
  group('币币合约开通状态只认 open 字段', () {
    // 与抓包一致：账户对象有值，RWA 合约已开通，币币合约未开通。
    MSXContractAccountInfo accountOf(Map<String, dynamic> extra) =>
        MSXContractAccountInfo.fromJson({
          'accountId': 337679026381,
          'rwaOpen': true,
          'rwaOpenState': 'OPENED',
          'allowTrade': true,
          'allowOpenPosition': true,
          ...extra,
        });

    testWidgets('open=false 且 rwaOpen=true：显示币币合约未开通提示', (tester) async {
      final futures = _Futures()..info = accountOf({'open': false});
      final strings = await _mount(tester, _Wallet(), _Transfers(),
          from: 'FUND', to: 'FUTURES_U', futures: futures);
      expect(find.text(strings.transfer_futures_error), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('open=true：不显示未开通提示', (tester) async {
      final futures = _Futures()..info = accountOf({'open': true});
      final strings = await _mount(tester, _Wallet(), _Transfers(),
          from: 'FUND', to: 'FUTURES_U', futures: futures);
      expect(find.text(strings.transfer_futures_error), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('open 缺失按未知，不放行合约账户', (tester) async {
      final futures = _Futures()..info = accountOf({});
      final strings = await _mount(tester, _Wallet(), _Transfers(),
          from: 'FUND', to: 'FUTURES_U', futures: futures);
      expect(find.text(strings.transfer_futures_error), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('查询抛错按未知，不放行合约账户', (tester) async {
      final futures = _Futures()..error = StateError('network');
      final strings = await _mount(tester, _Wallet(), _Transfers(),
          from: 'FUND', to: 'FUTURES_U', futures: futures);
      expect(find.text(strings.transfer_futures_error), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('转出币币合约未开通：不请求余额，轮询也不请求，黄条仍展示', (tester) async {
      final futures = _Futures()..info = accountOf({'open': false});
      final transfers = _Transfers();
      final strings = await _mount(
        tester,
        _Wallet(),
        transfers,
        from: 'FUTURES_U',
        to: 'FUND',
        futures: futures,
      );
      expect(find.text(strings.transfer_futures_error), findsOneWidget);
      expect(transfers.usdtFuturesBalanceCalls, 0);
      expect(transfers.coinFuturesBalanceCalls, 0);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(transfers.usdtFuturesBalanceCalls, 0);
      expect(transfers.coinFuturesBalanceCalls, 0);
      expect(find.text(strings.transfer_futures_error), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('RWA 合约未开通不请求余额', () {
    testWidgets('转出 RWA 合约未开通：不请求余额，轮询也不请求，黄条仍展示', (tester) async {
      final balances = _Wallet()..rwaOpened = false;
      final strings = await _mount(
        tester,
        balances,
        _Transfers(),
        from: 'FUTURES_RWA_U',
        to: 'FUND',
      );
      expect(find.text(strings.transfer_rwa_futures_error), findsOneWidget);
      expect(balances.rwaContractCalls, 0);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(balances.rwaContractCalls, 0);
      expect(find.text(strings.transfer_rwa_futures_error), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('转出 RWA 合约有体验金：展示不包含体验金提示并在划转前二次确认', (tester) async {
      final balances = _Wallet()
        ..rwaOpened = true
        ..rwaContractBonus = '12.50000001'
        ..rwaContract = () async => '8';
      final transfers = _Transfers();
      final strings = await _mount(
        tester,
        balances,
        transfers,
        from: 'FUTURES_RWA_U',
        to: 'FUND',
      );
      expect(
          find.text(strings.transferred_trial_fund_tips
              .replaceFirst('%1\$s', '12.50000001 USDT')),
          findsOneWidget);
      expect(find.text('*Excludes 12.50000001 USDT trial funds'),
          findsOneWidget);

      await tester.enterText(field, '1');
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();
      // 有体验金时先弹回收确认，确认前不发起划转。
      expect(
          find.text(strings.transfer_bonus_remind
              .replaceFirst('%1\$s', '12.50000001')
              .replaceFirst('%2\$s', 'USDT')),
          findsOneWidget);
      expect(transfers.submissions, isEmpty);
      await tester.tap(find.text(strings.cancel));
      await tester.pumpAndSettle();
      expect(transfers.submissions, isEmpty);

      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.confirm));
      await tester.pumpAndSettle();
      final submitted = transfers.submissions.single;
      expect(submitted.from, 'FUTURES_RWA_U');
      expect(submitted.to, 'FUND');
      expect(submitted.amount, '1');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('转出 RWA 合约无体验金：不展示体验金提示', (tester) async {
      final balances = _Wallet()
        ..rwaOpened = true
        ..rwaContract = () async => '8';
      final transfers = _Transfers();
      final strings = await _mount(
        tester,
        balances,
        transfers,
        from: 'FUTURES_RWA_U',
        to: 'FUND',
      );
      expect(find.textContaining('体验金'), findsNothing);
      // 无体验金时直接发起划转，不弹回收确认。
      await tester.enterText(field, '1');
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text(strings.jc_reminder), findsNothing);
      expect(transfers.submissions.single.from, 'FUTURES_RWA_U');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('转出 RWA 合约已开通：请求可转余额', (tester) async {
      final balances = _Wallet()
        ..rwaOpened = true
        ..rwaContract = () async => '8';
      final strings = await _mount(
        tester,
        balances,
        _Transfers(),
        from: 'FUTURES_RWA_U',
        to: 'FUND',
      );
      expect(find.text(strings.transfer_rwa_futures_error), findsNothing);
      expect(balances.rwaContractCalls, greaterThan(0));
      expect(find.text('8.00000000 USDT'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('转出 RWA 合约有体验金（中文）：按接口金额展示不包含体验金提示', (tester) async {
      final balances = _Wallet()
        ..rwaOpened = true
        ..rwaContractBonus = '0.1'
        ..rwaContract = () async => '8';
      await _mount(
        tester,
        balances,
        _Transfers(),
        from: 'FUTURES_RWA_U',
        to: 'FUND',
        locale: const Locale('zh', 'CN'),
      );
      expect(find.text('*不包含0.1 USDT体验金'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}

Future<Lt> _mount(
  WidgetTester tester,
  _Wallet wallet,
  _Transfers transfers, {
  String from = 'FUND',
  String to = 'RWA_SPOT',
  Future<MSXStockTransferLimit?> Function()? stockTransferLimitLoader,
  _Futures? futures,
  Locale locale = const Locale('en'),
}) async {
  final currencies = MSXCurrencyConfigRepository.forTest(
    loader: ({String? version, bool includeHidden = false}) async => {
      'version': '1',
      'currencies': [
        {'currency': 'usdt', 'maxPrecision': 8}
      ],
    },
  );
  await currencies.updateCurrencyConfig();
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    builder: EasyLoading.init(),
    home: MSXTransferMainPage(
      currencyName: 'btc',
      symbolName: '',
      fromAccount: from,
      toAccount: to,
      transferRepository: transfers,
      walletRepository: wallet,
      futuresRepository: futures ?? _Futures(),
      currencyRepository: currencies,
      stockTransferLimitLoader: stockTransferLimitLoader,
    ),
  ));
  await tester.pumpAndSettle();
  return Lt.of(tester.element(find.byType(TextField)));
}

class _Wallet extends MSXWalletRepository {
  Future<String?> Function() fund = () async => null;
  Future<String?> Function() rwaSpot = () async => null;
  Future<String?> Function() rwaContract = () async => null;
  String rwaContractBonus = '0';
  bool rwaOpened = false;
  int fundCalls = 0;
  int rwaContractCalls = 0;

  @override
  Future<String?> getFundAccountAvailableAmount() {
    fundCalls++;
    return fund();
  }

  @override
  Future<String?> getRwaSpotAvailableAmount() => rwaSpot();

  @override
  Future<MSXRwaContractTransferAmounts?> getRwaContractTransferAmounts() async {
    rwaContractCalls++;
    final available = await rwaContract();
    if (available == null) return null;
    return MSXRwaContractTransferAmounts(
        available: available, bonus: rwaContractBonus);
  }

  @override
  Future<MSXRwaContractAccountInfo?> getRwaContractAccountInfo() async =>
      MSXRwaContractAccountInfo(open: rwaOpened);
}

class _Futures extends MSXFuturesPublicRepository {
  /// 默认返回 null（未开通），与原行为一致；测试可替换成其他账户响应。
  MSXContractAccountInfo? info;
  Object? error;

  @override
  Future<MSXContractAccountInfo?> getContractState({
    required String futuresTypeApi,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    if (error != null) {
      throw error!;
    }
    return info;
  }
}

class _Transfers extends MSXTransferRepository {
  final submissions = <MSXTransferReq>[];
  List<MSXWalletContractModel?>? usdtFuturesBalances;
  List<MSXWalletContractModel?>? coinFuturesBalances;
  int usdtFuturesBalanceCalls = 0;
  int coinFuturesBalanceCalls = 0;

  @override
  Future<MSXWalletSpotViewModel?> getSpotSingleAmount(String? currency) async =>
      MSXWalletSpotViewModel(
          assets: [MSXAsset(currency: currency, availableAmount: '1')]);

  @override
  Future<List<MSXWalletContractModel?>?> getUSDTFuturesAssetDataList() async {
    usdtFuturesBalanceCalls++;
    return usdtFuturesBalances;
  }

  @override
  Future<List<MSXWalletContractModel?>?> getCoinFuturesAssetDataList() async {
    coinFuturesBalanceCalls++;
    return coinFuturesBalances;
  }

  @override
  Future<int?> doTransfer(MSXTransferReq bean) async {
    submissions.add(bean);
    return 1;
  }
}
