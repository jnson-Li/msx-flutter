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
  var chain = gEthChainInfo.chain;
  MSXOnChainEvm.ins.setEvmConfig(chain,
      "https://api.chainup.net/ethereum/mainnet/2105f8e368c34b56af99d264c43545f8");

  test('getNonce', () async {
    final res = await MSXOnChainEvm.ins.getNonce(chain, walletAddress);
    expect(res, 0);
  });

  test('getGasPrice', () async {
    final res = await MSXOnChainEvm.ins.getGasPrice(chain);
    print(res);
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
    expect(res, BigInt.from(1450000000000));
  });

  test('getTokenBalance', () async {
    final res = await MSXOnChainEvm.ins.getTokenBalance(
        chain, walletAddress, "0xdac17f958d2ee523a2206206994597c13d831ec7");
    expect(res, BigInt.from(0));
  });

  test('getERC20Info', () async {
    final res = await MSXOnChainEvm.ins
        .getERC20Info(chain, "0xdac17f958d2ee523a2206206994597c13d831ec7");
    expect(res["name"], "Tether USD");
    expect(res["symbol"], "USDT");
    expect(res["decimals"], "6");
  });

  test('getGetTransactionReceipt', () async {
    final res = await MSXOnChainEvm.ins.getGetTransactionReceipt(chain,
        "0x2e3d9a6dbf68758fdc10bb767a1817ea14b81b641354e565090384ebd71207e7");
    expect(res?.blockNumber, 23444547);
    expect(res?.from, "0xd7a153e4276669d18e988b86f999bc6878aee244");
    expect(res?.to, "0x6d5d3dc2b87372bce4530f0c8fdfe0bb756c8e30");
    expect(res?.transactionHash,
        "0x2e3d9a6dbf68758fdc10bb767a1817ea14b81b641354e565090384ebd71207e7");
  });

  test('callRPC', () async {
    final res =
        await MSXOnChainEvm.ins.callRPC(chain, method: "eth_call", params: [
      {
        'to': "0xdac17f958d2ee523a2206206994597c13d831ec7",
        'data': "0x95d89b41",
      },
      "latest"
    ]);
    expect(res,
        '"0x000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000000045553445400000000000000000000000000000000000000000000000000000000"');
  });
}
