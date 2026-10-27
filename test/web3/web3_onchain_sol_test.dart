// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

@Tags(['integration'])
import 'package:msx/msx_web3_wallet/msx_onchain/msx_solana/msx_onchain_solana.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const walletAddress = "5c6HsKQTh3EkDEn3nASwVpeVKL5hMFibYskKA2AuMXHT";
  MSXOnChainSolana.ins.setSolConfig(
      "https://api.chainup.net/solana/mainnet/2105f8e368c34b56af99d264c43545f8");

  test('getBalance', () async {
    final res = await MSXOnChainSolana.ins.getBalance(walletAddress);
    expect(res, BigInt.from(10000000));
  });

  test('getTokenBalance', () async {
    final res = await MSXOnChainSolana.ins.getTokenBalance(
        walletAddress, "Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB");
    expect(res, BigInt.from(100000));
  });

  test('getTokenMetadata', () async {
    final res = await MSXOnChainSolana.ins
        .getTokenMetadata("Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB");
    expect(res["name"], "");
    expect(res["symbol"], " ");
    expect(res["decimals"], "6");
  });

  test('getTokenAccountByOwner', () async {
    final res = await MSXOnChainSolana.ins.getTokenAccountByOwner(
        walletAddress, "Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB");
    expect(res, "6LZ2v8oknUu8EWW1EYtthWTQM85R5ujh7Lwv7pLZuyNZ");
  });

  test('getTokenDecimals', () async {
    final res = await MSXOnChainSolana.ins
        .getTokenDecimals("Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB");
    expect(res, "6");
  });

  test('getBlockHash', () async {
    final res = await MSXOnChainSolana.ins.getBlockHash();
    print(res);
  });

  test('getRentExemptionForToken', () async {
    final res = await MSXOnChainSolana.ins.getRentExemptionForToken();
    expect(res, BigInt.from(2039280));
  });
}
