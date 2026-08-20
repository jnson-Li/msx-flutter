// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_core_example/onchain/onchain_solana.dart';

void main() {
  const walletAddress = "5c6HsKQTh3EkDEn3nASwVpeVKL5hMFibYskKA2AuMXHT";
  OnChainSolana.ins.setSolConfig("https://solana-rpc.publicnode.com");

  test('getBalance', () async {
    final res = await OnChainSolana.ins.getBalance(walletAddress);
    expect(res, BigInt.from(10000000));
  });

  test('getTokenBalance', () async {
    final res = await OnChainSolana.ins.getTokenBalance(walletAddress,
        "Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB");
    expect(res, BigInt.from(100000));
  });

  test('getTokenMetadata', () async {
    final res = await OnChainSolana.ins
        .getTokenMetadata("Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB");
    expect(res["name"], "");
    expect(res["symbol"], " ");
    expect(res["decimals"], "6");
  });

  test('getTokenAccountByOwner', () async {
    final res = await OnChainSolana.ins
        .getTokenAccountByOwner(walletAddress,"Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB");
    expect(res, "6LZ2v8oknUu8EWW1EYtthWTQM85R5ujh7Lwv7pLZuyNZ");
  });

  test('getTokenDecimals', () async {
    final res = await OnChainSolana.ins
        .getTokenDecimals("Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB");
    expect(res, "6");
  });

  test('getBlockHash', () async {
    final res = await OnChainSolana.ins
        .getBlockHash();
    print(res);
  });

  test('getRentExemptionForToken', () async {
    final res = await OnChainSolana.ins
        .getRentExemptionForToken();
    expect(res, BigInt.from(2039280));
  });
}
