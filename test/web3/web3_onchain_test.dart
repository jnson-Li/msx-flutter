// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

@Tags(['integration'])
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const walletAddress = "0x6d5d3dc2b87372bce4530f0c8fdfe0bb756c8e30";
  var chain = gMSXChainInfo.chain;

  test('getNonce', () async {
    final res = await MSXOnChainEvm.ins.getNonce(chain, walletAddress);
    expect(res, 3);
  });

  test('getGasPrice', () async {
    await MSXOnChainEvm.ins.getGasPrice(chain);
  });

  test('estimateGas', () async {
    final res = await MSXOnChainEvm.ins.estimateGas(chain, {
      "to": walletAddress,
      "value": '0x${BigInt.from(10000000000000).toRadixString(16)}'
    });
    expect(res, BigInt.from(21000));
  });

  test('getBalance', () async {
    final res = await MSXOnChainEvm.ins.getBalance(chain, walletAddress);
    expect(res, BigInt.from(504000000168000));
  });

  test('getTokenBalance', () async {
    final res = await MSXOnChainEvm.ins.getTokenBalance(
        chain, walletAddress, "0xc8e19c19479a866142b42fb390f2ea1ff082e0d2");
    expect(res, BigInt.from(100000000000000000));
  });

  test('getERC20Info', () async {
    final res = await MSXOnChainEvm.ins
        .getERC20Info(chain, "0xc8e19c19479a866142b42fb390f2ea1ff082e0d2");
    expect(res["name"], "USDT");
    expect(res["symbol"], "USDT");
    expect(res["decimals"], "18");
  });

  test('getGetTransactionReceipt', () async {
    final res = await MSXOnChainEvm.ins.getGetTransactionReceipt(chain,
        "0x06a09dc68ec90baa45c42b0bec9e7529adc56abaccd722a9f30d9f1a150b3596");
    expect(res?.blockNumber, 17007525);
    expect(res?.from, "0x6d5d3dc2b87372bce4530f0c8fdfe0bb756c8e30");
    expect(res?.to, "0x2f309166c24eec3deadab439288e74c1944f0423");
    expect(res?.transactionHash,
        "0x06a09dc68ec90baa45c42b0bec9e7529adc56abaccd722a9f30d9f1a150b3596");
  });

  test('callRPC', () async {
    final res =
        await MSXOnChainEvm.ins.callRPC(chain, method: "eth_call", params: [
      {
        'to': "0xc8e19c19479a866142b42fb390f2ea1ff082e0d2",
        'data': "0x95d89b41",
      },
      "latest"
    ]);
    expect(res,
        '"0x000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000000045553445400000000000000000000000000000000000000000000000000000000"');
  });
}
