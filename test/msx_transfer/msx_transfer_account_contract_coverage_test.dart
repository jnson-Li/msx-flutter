import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_amount_model.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_repository.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';

void main() {
  test('退役和未知账户作为转入或转出均拒绝提交', () async {
    final repository = MSXTransferRepository();
    for (final accounts in [
      ['JU_PAY', 'SPOT'],
      ['SPOT', 'JU_PAY'],
      ['UNKNOWN', 'FUND'],
      ['FUND', 'UNKNOWN'],
      ['RWA_SPOT', 'FUND'],
      ['FUND', 'RWA_SPOT'],
      ['FUTURES_RWA_U', 'FUND'],
      ['FUND', 'FUTURES_RWA_U'],
    ]) {
      await expectLater(
        repository.doTransfer(MSXTransferReq(
          bizId: 'retired-transfer',
          from: accounts.first,
          to: accounts.last,
          currency: 'usdt',
          symbol: null,
          amount: '1',
        )),
        throwsA(isA<StateError>().having(
          (error) => error.message,
          'message',
          'Unsupported transfer account',
        )),
      );
    }
  });

  const accounts = {
    'SPOT': MSXTransferAccountTag.Spot,
    'LEVER': MSXTransferAccountTag.Margin,
    'FUTURES_U': MSXTransferAccountTag.USDTFutures,
    'FUTURES_C': MSXTransferAccountTag.CoinFutures,
    'CE_DEFI': MSXTransferAccountTag.CeDefi,
    'EQUITY': MSXTransferAccountTag.Stock,
    'FUND': MSXTransferAccountTag.Fund,
    'RWA_SPOT': MSXTransferAccountTag.RwaSpot,
    'FUTURES_RWA_U': MSXTransferAccountTag.RwaContract,
  };
  for (final entry in accounts.entries) {
    test('划转账户协议 ${entry.key} 可识别且不和其他账户混淆', () {
      expect(MSXTransferAccountTag.fromString(entry.key), entry.value);
      expect(entry.value.value, entry.key);
    });
  }
  for (final invalid in <dynamic>[
    null,
    '',
    'UNKNOWN',
    'JU_PAY',
    'spot',
    ' RWA_SPOT ',
    1
  ]) {
    test('不合法划转账户 $invalid 不静默落到现货账户', () {
      expect(MSXTransferAccountTag.fromString(invalid), isNull);
    });
  }
  // 挂载真实本地化环境，确保协议枚举对应正确账户标签而不是非空即可。
  testWidgets('现行划转账户使用各自本地化名称', (tester) async {
    await Lokalise.initMock();
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (value) {
        context = value;
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();
    final l10n = Lt.of(context);
    final expected = [
      l10n.spot_account,
      l10n.wallet_lever_account_f,
      l10n.partner_console_futures_account,
      l10n.wallet_b_contract_account_f,
      l10n.wallet_b_chain_account_f,
      l10n.wallet_b_stock_account_f,
      l10n.wallet_new_funding_account,
      l10n.wallet_rwa_spot_tab,
      l10n.wallet_rwa_contract_tab,
    ];
    expect(accounts.values.map((tag) => tag.name(context)), expected);
  });
}
