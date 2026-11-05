import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_overview_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_cexpay_qr_parse_tool.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_model/msx_swap_token_pair_model.dart';

void main() {
  // 内部改名不能改变网络、账户、二维码和 JSON 契约；这些值仍由外部系统识别。
  test('MSX 内部标识仍保留旧协议的链、账户和二维码值', () {
    expect(gMSXChainInfo.chainId, 210000);
    expect(gMSXChainInfo.symbol, 'JU');
    expect(gMSXTestNetChainInfo.chain, 'JUTEST');
    expect(MSXTransferAccountTag.MSXPay.value, 'JU_PAY');
    expect(MSXUserBehavior.msxCard.value, 'JUCARD');
    expect(MSXListChainType.msxChain.chainName, 'juchain');
    expect(MSXPayQRParseTool.MSX_PAY_QR_FLAG, 'jupay');
    expect(MSX_CARD_STATUS_PLATFORM_REJECTED, 'jcoinRejected');
  });

  test('改名后的交易对 Model 保留完整 JSON 字段与字符串精度', () {
    final input = <String, dynamic>{
      'address': 'fixture-contract',
      'token0': 'fixture-token-a',
      'token0Name': 'Token A',
      'token0Symbol': 'A',
      'token0Decimal': '18',
      'token1': 'fixture-token-b',
      'token1Name': 'Token B',
      'token1Symbol': 'B',
      'token1Decimal': '6',
    };
    expect(MSXSwapTokenPairModel.fromJson(input).toJson(), input);
    expect(MSXSwapTokenPairModel.fromJson({}).toJson().values,
        everyElement(isNull));
  });

  // 内部属性改名后仍从服务端 JU_PAY 读取，完整保留原始资产字符串。
  test('MSX 支付资产继续解析旧协议 JU_PAY 字段', () {
    final input = _assetPayload();
    input['JU_PAY'] = {
      'totalUsdtAmount': '9007199254740993.000000000000000001',
      'totalBtcAmount': '0.000000000000000001',
      'netBtcAmount': '0.58',
    };
    final assets = MSXAssets.fromJson(input);
    expect(assets.msxPay, isNotNull);
    expect(assets.msxPay!.totalUsdtAmount,
        '9007199254740993.000000000000000001');
    expect(assets.msxPay!.totalBtcAmount, '0.000000000000000001');
    expect(assets.msxPay!.netBtcAmount, '0.58');
  });

  // 缺失账户保持 null，内部新属性名不能意外替代服务端的字段契约。
  test('支付账户缺失时不使用改名后的键作为隐式回退', () {
    expect(MSXAssets.fromJson(_assetPayload()).msxPay, isNull);
    final input = _assetPayload();
    input['msxPay'] = {'netBtcAmount': '1'};
    input['MSX_PAY'] = {'netBtcAmount': '2'};
    expect(MSXAssets.fromJson(input).msxPay, isNull);
  });

}


Map<String, dynamic> _assetPayload() => {
      'FUTURES_U': <String, dynamic>{},
      'FINANCE': <String, dynamic>{},
      'FUTURES_C': <String, dynamic>{},
      'CE_DEFI': <String, dynamic>{},
      'SPOT': <String, dynamic>{},
      'LEVER': <String, dynamic>{},
    };
