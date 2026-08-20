import 'dart:typed_data';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:tuple/tuple.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_gas_fee.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_accelerate_cancel_widget.dart';
import 'package:blockchain_utils/blockchain_utils.dart' as rpc;


class MSXAccelerateCancelController extends MSXBaseController {
  RxBool showCusSet = false.obs;
  RxString errorMsg = "".obs;
  RxBool enabled = false.obs;
  RxString peddingTokenAddress = "".obs;
  RxString chain = "".obs;
  Rx<TxEntity?> txEntity = Rx(null);

  final RxString tokenAddress = "".obs;
  bool get isMainCoin => tokenAddress.value == mainToken;

  RxString errorMessage = "".obs;

  late ChainInfo chainInfo;

  ///加速的
  Rx<MSXEvmFeeConfig?> customFee = Rx(null);
  //正常的
  Rx<MSXEvmFeeConfig?> customFeeNormal = Rx(null);

  @override
  void onInit() {
    super.onInit();
  }


  Uint8List? getSendValue(MSXOperateType type,TxEntity? entity){
    if(type == MSXOperateType.Accelerate){
      return  entity == null ? null : entity.data.isEmpty ? null :hexToBytes(entity.data);
    }else {
      return null;
    }

  }

  String? getSendValueStr(MSXOperateType type,TxEntity? entity){
    if(type == MSXOperateType.Accelerate){
      return  entity == null ? null : entity.data.isEmpty ? null : entity.data;
    }else {
      return null;
    }

  }


  ChainInfo getChainInfo(){
    try{
      chainInfo = MSXWeb3AccountService.ins.getCurrentChain();
    }catch(e){
      XCMToast.error("${e.toString()}");
    }
    return chainInfo;
  }


  Future<Tuple2<BigInt, BigInt>> getEstimateGas({
    required BuildContext context,
    required String sender,
    required String toAddress,
    BigInt? value,
    String? data,
    String factor = '1.2',
    String factorL2 = '2.0',
  }) async {
    MSXLoading.show();
    try{
      var resp = await MSXOnChainEvm().estimateGas(chainInfo.chain, {
        'from': sender,
        'to': toAddress,
        if (value != null) 'value': '0x${value.toRadixString(16)}',
        if (data != null) 'data': data,
      });

      if (chainInfo.isL2Chain == true) {
        /// 二层网络gas变化很快，依赖主网的gas波动，
        /// 确保功能稳定行，gasLimit✖️2倍(通过区块浏览器查看交易得出的一个经验值)
        factor = factorL2;
      }
      return Tuple2(resp, (resp.toDecimal() * Decimal.parse(factor)).toBigInt());
    }catch(e){
      if(e is rpc.RPCError){
        XCMToast.error(context.l10n().network_error_and_retry);
      }else{
        XCMToast.error("${e.toString()}");
      }
      return Tuple2(BigInt.zero, BigInt.zero);
    }finally{
      MSXLoading.dismiss();
    }
  }


  @override
  void onClose() {
    super.onClose();
  }
}
