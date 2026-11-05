import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_transfer_entry.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';

void main() {
  void expectEntry(
    MSXWalletTransferEntry? entry, {
    required MSXTransferAccountTag from,
    required MSXTransferAccountTag to,
    String currency = 'usdt',
  }) {
    expect(entry, isNotNull);
    expect(entry!.from, from.value);
    expect(entry.to, to.value);
    expect(entry.currency, currency);
  }

  group('MSXWalletTransferEntry.forWalletType', () {
    test('总览和现货都从现货转到 U 本位合约', () {
      for (final type in [WALLET_OVERVIEW, WALLET_SPOT]) {
        expectEntry(MSXWalletTransferEntry.forWalletType(type),
            from: MSXTransferAccountTag.Spot,
            to: MSXTransferAccountTag.USDTFutures);
      }
    });

    test('合约从 U 本位合约转到现货', () {
      expectEntry(MSXWalletTransferEntry.forWalletType(WALLET_CONTRACT),
          from: MSXTransferAccountTag.USDTFutures,
          to: MSXTransferAccountTag.Spot);
    });

    test('资金账户、JuPay 和股票账户都从本账户转到现货', () {
      expectEntry(MSXWalletTransferEntry.forWalletType(WALLET_NEW_FUNDING),
          from: MSXTransferAccountTag.Fund, to: MSXTransferAccountTag.Spot);
      expectEntry(MSXWalletTransferEntry.forWalletType(WALLET_FOUNDS),
          from: MSXTransferAccountTag.MSXPay, to: MSXTransferAccountTag.Spot);
      expectEntry(MSXWalletTransferEntry.forWalletType(WALLET_STOCK),
          from: MSXTransferAccountTag.Stock, to: MSXTransferAccountTag.Spot);
    });

    test('链上账户默认划转 SOL', () {
      expectEntry(MSXWalletTransferEntry.forWalletType(WALLET_ONCHAIN),
          from: MSXTransferAccountTag.CeDefi,
          to: MSXTransferAccountTag.Spot,
          currency: 'sol');
    });

    test('理财、RWA、Pre-IPO 和现货账单没有划转入口', () {
      for (final type in [
        WALLET_FINANCIA,
        WALLET_SPOT_BILL,
        WALLET_RWA_SPOT,
        WALLET_RWA_CONTRACT,
        WALLET_PRE_IPO,
        -1,
      ]) {
        expect(MSXWalletTransferEntry.forWalletType(type), isNull,
            reason: 'wallet type $type');
      }
    });

    test('JuPay 资产详情与 RWA 合约类型值相同，按详情标记走 JuPay 划转', () {
      expect(MSXWalletTransferEntry.forWalletType(WALLET_RWA_CONTRACT), isNull);
      expectEntry(
          MSXWalletTransferEntry.forWalletType(WALLET_RWA_CONTRACT,
              msxPayDetail: true),
          from: MSXTransferAccountTag.MSXPay,
          to: MSXTransferAccountTag.Spot);
      expect(MSXWalletTransferEntry.msxPayDetail,
          same(MSXWalletTransferEntry.forWalletType(WALLET_FOUNDS)));
    });
  });
}
