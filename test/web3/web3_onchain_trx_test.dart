// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

@Tags(['integration'])
import 'package:msx/msx_web3_wallet/msx_onchain/msx_tron/msx_onchain_tron.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const walletAddress = "TEGLno9fZmD3f7Trgo7a5Z24aDKL6XcibM";
  MSXOnChainTron.ins.setTronConfig(
      "https://api.chainup.net/tron/mainnet/2105f8e368c34b56af99d264c43545f8");

  test('getBalance', () async {
    final res = await MSXOnChainTron.ins.getBalance(walletAddress);
    expect(res, BigInt.from(900003));
  });

  test('getTokenBalance', () async {
    final res = await MSXOnChainTron.ins
        .getTokenBalanceV2(walletAddress, "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t");
    expect(res, BigInt.from(0));
  });

  test('getContractInfo', () async {
    final res = await MSXOnChainTron.ins
        .getContractInfoV2(walletAddress, "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t");
    expect(res["name"], "Tether USD");
    expect(res["symbol"], "USDT");
    expect(res["decimals"], "6");
  });

  test('buildTokenTransaction', () async {
    final res = await MSXOnChainTron.ins.buildTokenTransaction(
        from: 'TEGLno9fZmD3f7Trgo7a5Z24aDKL6XcibM',
        to: 'TUH9gSWp1GSnLoBBp6cU7HZPYVg8Hcm64F',
        amount: BigInt.one,
        contract: 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t');
    print(res.toString());
    final feelimit = await MSXOnChainTron.ins.getFeeLimit(
        rawTr: res.item1,
        from: "TEGLno9fZmD3f7Trgo7a5Z24aDKL6XcibM",
        to: "TUH9gSWp1GSnLoBBp6cU7HZPYVg8Hcm64F",
        energyUsed: res.item2);
    print(feelimit.toString());
  });

  test('buildTransaction', () async {
    final res = await MSXOnChainTron.ins.buildTransaction(
        from: 'TEGLno9fZmD3f7Trgo7a5Z24aDKL6XcibM',
        to: 'TUH9gSWp1GSnLoBBp6cU7HZPYVg8Hcm64F',
        amount: BigInt.one);
    print(res.toString());
    final feelimit = await MSXOnChainTron.ins.getFeeLimit(
        rawTr: res,
        from: "TEGLno9fZmD3f7Trgo7a5Z24aDKL6XcibM",
        to: "TUH9gSWp1GSnLoBBp6cU7HZPYVg8Hcm64F");
    print(feelimit.toString());
  });
}
